import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:zero_net_final/quiz_database.dart';

class HostQuizScreen extends StatefulWidget {
  final int quizId;
  final String quizTitle;

  const HostQuizScreen({
    super.key,
    required this.quizId,
    required this.quizTitle,
  });

  @override
  State<HostQuizScreen> createState() =>
      _HostQuizScreenState();
}

class _HostQuizScreenState extends State<HostQuizScreen> {
  HttpServer? _server;
  String serverIp = "Detecting...";
  List<Map<String, String>> connectedStudents = [];
  bool isExamStarted = false;
  int currentStep = 0; // 0: Start, 1: Hotspot, 2: Lobby

  // THEME COLORS
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);

  final TextEditingController _ssidController =
      TextEditingController(text: "ZeroNet_Quiz");
  final TextEditingController _passController =
      TextEditingController(text: "12345678");

  @override
  void dispose() {
    _stopServer();
    _ssidController.dispose();
    _passController.dispose();
    super.dispose();
  }

  // --- SERVER CONTROL (LOGIC UNCHANGED) ---
  Future<void> _startOfflineServer() async {
    try {
      if (Platform.isAndroid) {
        await [
          Permission.location,
          Permission.nearbyWifiDevices,
        ].request();
      }

      _server = await HttpServer.bind(
        InternetAddress.anyIPv4,
        8080,
        shared: true,
      );

      _server!.listen((HttpRequest request) async {
        String requesterIp =
            request.connectionInfo!.remoteAddress.address;

        if (request.uri.path == '/register_student') {
          final body = await utf8.decodeStream(request);
          final data = jsonDecode(body);
          setState(() {
            if (!connectedStudents.any(
              (s) => s['id'] == data['id'],
            )) {
              connectedStudents.add({
                "name": data['name'] ?? "Unknown",
                "id": data['id'] ?? "No ID",
                "ip": requesterIp,
              });
            }
          });
          _sendResponse(request, {"status": "registered"});
        } else if (request.uri.path == '/complete_exam') {
          final body = await utf8.decodeStream(request);
          final data = jsonDecode(body);
          setState(() {
            connectedStudents.removeWhere(
              (s) => s['id'] == data['id'],
            );
          });
          _sendResponse(request, {"status": "removed"});
        } else if (request.uri.path == '/fetch_quiz') {
          bool isAuth = connectedStudents.any(
            (s) => s['ip'] == requesterIp,
          );
          if (!isAuth) {
            _sendError(
              request,
              HttpStatus.forbidden,
              "Unauthorized Access",
            );
          } else if (!isExamStarted) {
            _sendError(
              request,
              HttpStatus.locked,
              "Exam not started",
            );
          } else {
            final questions = await QuizDatabase.instance
                .getQuestionsForQuiz(widget.quizId);
            final filtered = questions.map((q) {
              var map = Map<String, dynamic>.from(q);
              map.remove('correct');
              return map;
            }).toList();

            _sendResponse(request, {
              "quiz_id": widget.quizId,
              "title": widget.quizTitle,
              "questions": filtered,
              "server_ip": serverIp,
            });
          }
        }
      });
      setState(() => currentStep = 1);
    } catch (e) {
      _showSnackBar("Server Error: $e");
    }
  }

  void _stopServer() async {
    if (_server != null) {
      await _server!.close(force: true);
      _server = null;
      setState(() {
        isExamStarted = false;
        connectedStudents.clear();
        currentStep = 0;
      });
      _showSnackBar("Server Terminated Safely.");
    }
  }

  void _sendResponse(
    HttpRequest request,
    Map<String, dynamic> data,
  ) {
    request.response
      ..statusCode = HttpStatus.ok
      ..headers.contentType = ContentType.json
      ..headers.add("Access-Control-Allow-Origin", "*")
      ..write(jsonEncode(data))
      ..close();
  }

  void _sendError(
    HttpRequest request,
    int code,
    String msg,
  ) {
    request.response
      ..statusCode = code
      ..write(msg)
      ..close();
  }

  Future<void> _finalizeAndLive() async {
    _showLoading();
    await Future.delayed(const Duration(seconds: 2));
    try {
      List<NetworkInterface> interfaces =
          await NetworkInterface.list(
            includeLoopback: false,
            type: InternetAddressType.IPv4,
          );
      String? detectedIp;
      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          if (!addr.isLoopback &&
              addr.type == InternetAddressType.IPv4) {
            detectedIp = addr.address;
            break;
          }
        }
      }
      Navigator.pop(context);
      setState(() {
        serverIp = detectedIp ?? "192.168.43.1";
        currentStep = 2;
      });
    } catch (e) {
      Navigator.pop(context);
      _showSnackBar("IP Detection Error");
    }
  }

  // --- UI BUILDING ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: bgDark,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          widget.quizTitle,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        actions: [
          if (currentStep == 2)
            IconButton(
              onPressed: _stopServer,
              icon: const Icon(
                Icons.power_settings_new_rounded,
                color: Colors.redAccent,
              ),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (currentStep == 0) return _startUI();
    if (currentStep == 1) return _hotspotUI();
    return _lobbyUI();
  }

  Widget _startUI() => Center(
    child: Padding(
      padding: const EdgeInsets.all(30.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.terminal_rounded,
            size: 100,
            color: emeraldGreen,
          ),
          const SizedBox(height: 20),
          const Text(
            "Secure Host Node",
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            "Establish an offline local network for the examination.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white38),
          ),
          const SizedBox(height: 60),
          _btn(
            "INITIALIZE SERVER",
            emeraldGreen,
            _startOfflineServer,
          ),
        ],
      ),
    ),
  );

  Widget _hotspotUI() => Padding(
    padding: const EdgeInsets.all(30),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "NETWORK PROTOCOL",
          style: TextStyle(
            color: Colors.white38,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 20),
        _darkField(
          _ssidController,
          "SSID (WiFi Name)",
          Icons.wifi_tethering,
        ),
        const SizedBox(height: 20),
        _darkField(
          _passController,
          "Security Key",
          Icons.lock_outline,
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.orange.withOpacity(0.1),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: Colors.orange.withOpacity(0.2),
            ),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Colors.orangeAccent,
              ),
              SizedBox(width: 15),
              Expanded(
                child: Text(
                  "Ensure Hotspot is ON before generating QR.",
                  style: TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _btn(
          "GENERATE LOBBY QR",
          Colors.green,
          _finalizeAndLive,
        ),
      ],
    ),
  );

  Widget _lobbyUI() => SingleChildScrollView(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: surfaceDark,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: emeraldGreen.withOpacity(0.2),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              const Text(
                "ENTRY SCANNER",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1.5,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 20),
              // QR Styling
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: QrImageView(
                  data:
                      "ZN|${_ssidController.text.trim()}|${_passController.text.trim()}|$serverIp",
                  size: 180,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                "NODE IP: $serverIp",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: emeraldGreen,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 30),
        _btn(
          isExamStarted
              ? "STOP EXAM BROADCAST"
              : "ACTIVATE EXAM",
          isExamStarted ? Colors.redAccent : Colors.green,
          () => setState(
            () => isExamStarted = !isExamStarted,
          ),
        ),
        const SizedBox(height: 40),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "AUTHORIZED CLIENTS (${connectedStudents.length})",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white54,
                fontSize: 12,
              ),
            ),
            const Icon(
              Icons.supervised_user_circle_outlined,
              color: Colors.white54,
              size: 20,
            ),
          ],
        ),
        const Divider(color: Colors.white10, height: 30),
        if (connectedStudents.isEmpty)
          const Padding(
            padding: EdgeInsets.all(30),
            child: Text(
              "Listening for connections...",
              style: TextStyle(
                color: Colors.white24,
                fontSize: 13,
              ),
            ),
          ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: connectedStudents.length,
          itemBuilder: (c, i) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: surfaceDark,
              borderRadius: BorderRadius.circular(15),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: emeraldGreen.withOpacity(
                  0.1,
                ),
                child: Text(
                  "${i + 1}",
                  style: TextStyle(
                    color: emeraldGreen,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(
                connectedStudents[i]['name']!,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                "ID: ${connectedStudents[i]['id']}",
                style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 12,
                ),
              ),
              trailing: IconButton(
                icon: const Icon(
                  Icons.person_remove_rounded,
                  color: Colors.redAccent,
                  size: 20,
                ),
                onPressed: () => setState(
                  () => connectedStudents.removeAt(i),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  // --- HELPER WIDGETS ---
  Widget _darkField(
    TextEditingController ctrl,
    String label,
    IconData icon,
  ) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white38),
        prefixIcon: Icon(icon, color: emeraldGreen),
        filled: true,
        fillColor: surfaceDark,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: emeraldGreen),
        ),
      ),
    );
  }

  Widget _btn(String t, Color c, VoidCallback a) =>
      SizedBox(
        width: double.infinity,
        height: 60,
        child: ElevatedButton(
          onPressed: a,
          style: ElevatedButton.styleFrom(
            backgroundColor: c,
            foregroundColor: bgDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            elevation: 8,
            shadowColor: c.withOpacity(0.3),
          ),
          child: Text(
            t,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ),
      );

  void _showLoading() => showDialog(
    context: context,
    builder: (c) => Center(
      child: CircularProgressIndicator(color: emeraldGreen),
    ),
  );
  void _showSnackBar(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(m),
          backgroundColor: surfaceDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
}
