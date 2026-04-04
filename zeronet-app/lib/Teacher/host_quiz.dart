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
  bool isExamStarted = false; // 👈 Exam Status Control
  int currentStep = 0; // 0: Start, 1: Hotspot, 2: Lobby

  final TextEditingController _ssidController =
      TextEditingController(text: "ZeroNet_Quiz");
  final TextEditingController _passController =
      TextEditingController(text: "12345678");

  final Color primaryBlue = const Color(0xFF2D4990);
  final Color bgGrey = const Color(0xFFF8F9FD);

  @override
  void dispose() {
    _server?.close(force: true);
    _ssidController.dispose();
    _passController.dispose();
    super.dispose();
  }

  // --- SERVER LOGIC ---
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

        // 1. Student Registration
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
        }
        // 2. Quiz Data Fetch (Control Logic here)
        else if (request.uri.path == '/fetch_quiz') {
          // Check if Student is Kicked or not in list
          bool isAuthorized = connectedStudents.any(
            (s) => s['ip'] == requesterIp,
          );

          if (!isAuthorized) {
            _sendError(
              request,
              HttpStatus.forbidden,
              "You have been disconnected by the teacher.",
            );
            return;
          }

          // Check if Exam is actually started
          if (!isExamStarted) {
            _sendError(
              request,
              HttpStatus.locked,
              "Exam has not started yet.",
            );
            return;
          }

          try {
            final List<Map<String, dynamic>> rawQuestions =
                await QuizDatabase.instance
                    .getQuestionsForQuiz(widget.quizId);

            List<Map<String, dynamic>> filteredQuestions =
                rawQuestions.map((q) {
                  var map = Map<String, dynamic>.from(q);
                  map.remove('correct');
                  return map;
                }).toList();

            _sendResponse(request, {
              "quiz_id": widget.quizId,
              "title": widget.quizTitle,
              "questions": filteredQuestions,
              "duration_minutes": 10, // Optional timer
            });
          } catch (e) {
            _sendError(
              request,
              HttpStatus.internalServerError,
              "Database Error",
            );
          }
        }
      });
      setState(() => currentStep = 1);
    } catch (e) {
      _showSnackBar("Server Error: $e");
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

  // --- UI BUILDERS ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        title: Text(
          widget.quizTitle,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back,
            color: Colors.black,
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _buildCurrentStep(),
    );
  }

  Widget _buildCurrentStep() {
    switch (currentStep) {
      case 0:
        return _buildStartScreen();
      case 1:
        return _buildHotspotSetup();
      case 2:
        return _buildLobby();
      default:
        return Container();
    }
  }

  Widget _buildStartScreen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.security_rounded,
              size: 100,
              color: primaryBlue,
            ),
            const SizedBox(height: 20),
            const Text(
              "Offline Exam Hosting",
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Teacher's device will act as a local server.\nNo internet needed.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const Spacer(),
            _primaryBtn(
              "INITIALIZE SERVER",
              Icons.lan,
              _startOfflineServer,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHotspotSetup() {
    return Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Network Details",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 25),
          _inputField(
            _ssidController,
            "SSID (WiFi Name)",
            Icons.wifi,
          ),
          const SizedBox(height: 15),
          _inputField(
            _passController,
            "Hotspot Password",
            Icons.lock_outline,
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Switch ON your Mobile Hotspot manually before proceeding.",
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _primaryBtn(
            "ACTIVATE LOBBY",
            Icons.qr_code,
            _finalizeAndLive,
          ),
        ],
      ),
    );
  }

  Widget _buildLobby() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // QR CARD
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 20,
                ),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  "SCAN TO JOIN",
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2D4990),
                  ),
                ),
                const SizedBox(height: 15),
                QrImageView(
                  data:
                      "ZN|${_ssidController.text.trim()}|${_passController.text.trim()}|$serverIp",
                  size: 200,
                ),
                const SizedBox(height: 10),
                Text(
                  "Server IP: $serverIp",
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),

          // CONTROL BUTTONS
          Row(
            children: [
              Expanded(
                child: _actionBtn(
                  isExamStarted
                      ? "STOP EXAM"
                      : "START EXAM",
                  isExamStarted ? Colors.red : Colors.green,
                  () => setState(
                    () => isExamStarted = !isExamStarted,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 30),

          // STUDENT LIST
          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "STUDENTS JOINED (${connectedStudents.length})",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey,
                ),
              ),
              const Icon(
                Icons.people_outline,
                color: Colors.blueGrey,
              ),
            ],
          ),
          const Divider(),
          connectedStudents.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    "Waiting for students...",
                    style: TextStyle(color: Colors.grey),
                  ),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  physics:
                      const NeverScrollableScrollPhysics(),
                  itemCount: connectedStudents.length,
                  itemBuilder: (c, i) => _studentTile(i),
                ),
        ],
      ),
    );
  }

  // --- HELPER WIDGETS ---
  Widget _studentTile(int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFF0F4FF),
          child: Icon(
            Icons.person,
            color: Color(0xFF2D4990),
          ),
        ),
        title: Text(
          connectedStudents[index]['name']!,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          "ID: ${connectedStudents[index]['id']}",
        ),
        trailing: IconButton(
          icon: const Icon(
            Icons.person_remove_outlined,
            color: Colors.red,
          ),
          onPressed: () {
            setState(() {
              connectedStudents.removeAt(
                index,
              ); // 👈 KICK LOGIC
            });
          },
        ),
      ),
    );
  }

  Widget _inputField(
    TextEditingController ctrl,
    String hint,
    IconData icon,
  ) {
    return TextField(
      controller: ctrl,
      decoration: InputDecoration(
        labelText: hint,
        prefixIcon: Icon(icon, color: primaryBlue),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }

  Widget _primaryBtn(String t, IconData i, VoidCallback a) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton.icon(
        onPressed: a,
        icon: Icon(i, color: Colors.white),
        label: Text(
          t,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryBlue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }

  Widget _actionBtn(String t, Color c, VoidCallback a) {
    return SizedBox(
      height: 55,
      child: ElevatedButton(
        onPressed: a,
        style: ElevatedButton.styleFrom(
          backgroundColor: c,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: Text(
          t,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _showLoading() => showDialog(
    context: context,
    builder: (c) =>
        const Center(child: CircularProgressIndicator()),
  );
  void _showSnackBar(String m) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(m)));
}
