import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';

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
  bool isServerLive = false;
  List<Map<String, String>> connectedStudents = [];

  // Steps: 0=Disclaimer, 1=Hotspot Setup, 2=Live QR
  int currentStep = 0;

  final TextEditingController _ssidController =
      TextEditingController(text: "ZeroNet_Quiz");
  final TextEditingController _passController =
      TextEditingController(text: "12345678");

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
      // 1. Request Permissions
      if (Platform.isAndroid) {
        await [
          Permission.location,
          Permission.nearbyWifiDevices,
        ].request();
      }

      // FIX APPLIED: 2. Bind Server securely to IPv4 for Mobile Hotspot
      _server = await HttpServer.bind(
        InternetAddress.anyIPv4,
        8080,
        shared: true,
      );

      _server!.listen((HttpRequest request) async {
        String requesterIp =
            request.connectionInfo!.remoteAddress.address;

        // Route: Register Student
        if (request.uri.path == '/register_student') {
          try {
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

            _sendResponse(request, {
              "status": "registered",
              "teacher": "Online",
            });
          } catch (e) {
            request.response
              ..statusCode = HttpStatus.internalServerError
              ..close();
          }
        }
        // Route: Fetch Quiz
        else if (request.uri.path == '/fetch_quiz') {
          bool isAuthorized = connectedStudents.any(
            (s) => s['ip'] == requesterIp,
          );

          if (isAuthorized) {
            _sendResponse(request, {
              "quiz_id": widget.quizId,
              "title": widget.quizTitle,
              "questions": [],
            });
          } else {
            request.response
              ..statusCode = HttpStatus.forbidden
              ..close();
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
      ..headers.add(
        "Access-Control-Allow-Origin",
        "*",
      ) // For safety
      ..write(jsonEncode(data))
      ..close();
  }

  Future<void> _finalizeAndLive() async {
    _showLoading();
    await Future.delayed(const Duration(seconds: 2));

    try {
      List<NetworkInterface> interfaces =
          await NetworkInterface.list(
            includeLoopback: false,
            type: InternetAddressType
                .IPv4, // IPv4 ko priority dete hain
          );

      String? detectedIp;
      for (var interface in interfaces) {
        // Android Hotspot interfaces aksar 'ap0', 'wlan1' ya 'softap' hote hain
        for (var addr in interface.addresses) {
          if (!addr.isLoopback &&
              addr.type == InternetAddressType.IPv4) {
            detectedIp = addr.address;
            break;
          }
        }
      }

      if (!mounted) return;
      Navigator.pop(context);

      setState(() {
        // Agar detect nahi hui toh fallback, par koshish detected ki rahegi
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
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: Text(
          widget.quizTitle,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (currentStep == 0) return _buildStepStart();
    if (currentStep == 1) return _buildStepHotspot();
    return _buildStepQR();
  }

  Widget _buildStepStart() {
    return Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.security,
            size: 100,
            color: Color(0xFF2D4990),
          ),
          const SizedBox(height: 20),
          const Text(
            "Secure Offline Mode",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            "Server will run on your local IP.\nNo Internet Required.",
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          _fullWidthButton(
            "LAUNCH SERVER",
            const Color(0xFF2D4990),
            _startOfflineServer,
          ),
        ],
      ),
    );
  }

  Widget _buildStepHotspot() {
    return Padding(
      padding: const EdgeInsets.all(25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Setup Hotspot",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          _inputField("SSID (WiFi Name)", _ssidController),
          const SizedBox(height: 15),
          _inputField("Password", _passController),
          const Spacer(),
          const Text(
            "⚠️ Switch ON your Hotspot now before proceeding.",
            style: TextStyle(
              color: Colors.redAccent,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          _fullWidthButton(
            "GENERATE QR",
            Colors.green,
            _finalizeAndLive,
          ),
        ],
      ),
    );
  }

  Widget _buildStepQR() {
    String formattedIp = serverIp.contains(':')
        ? "[$serverIp]"
        : serverIp;

    // ZN | SSID | PASS | IP
    String qrData =
        "ZN|${_ssidController.text}|${_passController.text}|$formattedIp";

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _buildQRCard(qrData),
          const SizedBox(height: 25),
          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "STUDENTS JOINED",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey,
                ),
              ),
              Chip(
                label: Text(
                  "${connectedStudents.length}",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                backgroundColor: const Color(0xFF2D4990),
              ),
            ],
          ),
          const Divider(),
          _buildStudentList(),
          const SizedBox(height: 30),
          _fullWidthButton(
            "START EXAM",
            const Color(0xFF2D4990),
            connectedStudents.isEmpty
                ? null
                : () {
                    _showSnackBar("Exam Started!");
                  },
          ),
        ],
      ),
    );
  }

  Widget _buildQRCard(String data) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            "STUDENTS MUST SCAN THIS",
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: Color(0xFF2D4990),
            ),
          ),
          const SizedBox(height: 20),
          QrImageView(
            data: data,
            version: QrVersions.auto,
            size: 200.0,
            gapless: false,
          ),
          const SizedBox(height: 15),
          SelectableText(
            "IP: $serverIp",
            style: const TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentList() {
    if (connectedStudents.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Text(
          "No students connected yet...",
          style: TextStyle(color: Colors.grey),
        ),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: connectedStudents.length,
      itemBuilder: (context, index) {
        final student = connectedStudents[index];
        return ListTile(
          leading: const CircleAvatar(
            backgroundColor: Color(0xFFE0E7FF),
            child: Icon(
              Icons.person,
              color: Color(0xFF2D4990),
            ),
          ),
          title: Text(
            student['name']!,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Text(
            "ID: ${student['id']} | IP: ${student['ip']}",
          ),
          trailing: IconButton(
            icon: const Icon(
              Icons.remove_circle_outline,
              color: Colors.red,
            ),
            onPressed: () => setState(
              () => connectedStudents.removeAt(index),
            ),
          ),
        );
      },
    );
  }

  Widget _inputField(
    String label,
    TextEditingController controller,
  ) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Widget _fullWidthButton(
    String label,
    Color color,
    VoidCallback? action,
  ) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: action,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: Colors.grey.shade300,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  void _showLoading() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) =>
          const Center(child: CircularProgressIndicator()),
    );
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(msg)));
  }
}
