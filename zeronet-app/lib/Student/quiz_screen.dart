import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:app_settings/app_settings.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:zero_net_final/Student/exam_screen.dart'; // Path sahi check kar lena

class JoinQuizScreen extends StatefulWidget {
  const JoinQuizScreen({super.key});

  @override
  State<JoinQuizScreen> createState() =>
      _JoinQuizScreenState();
}

class _JoinQuizScreenState extends State<JoinQuizScreen> {
  final Color primaryBlue = const Color(0xFF2D4990);
  final Color bgGrey = const Color(0xFFF8F9FD);

  String? lastScannedIp;
  bool isRegistered = false;
  bool isSyncing = false;

  final TextEditingController _nameController =
      TextEditingController();
  final TextEditingController _idController =
      TextEditingController();

  // --- NOTIFICATION HELPER ---
  void _notify(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error
            ? Colors.redAccent
            : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  // --- 1. SCAN LOGIC ---
  void _openScanner() async {
    if (_nameController.text.trim().isEmpty ||
        _idController.text.trim().isEmpty) {
      _notify(
        "Please enter your Identity first",
        error: true,
      );
      return;
    }

    final String? code = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (c) => const QRScannerOverlay(),
      ),
    );

    if (code == null) return;

    if (code.startsWith("ZN|")) {
      try {
        List<String> parts = code.split('|');
        lastScannedIp = parts[3].trim();

        await _showConnectionDialog(parts[1], parts[2]);
        _registerStudent();
      } catch (e) {
        _notify("Invalid QR Data", error: true);
      }
    } else {
      _notify("Invalid ZeroNet QR", error: true);
    }
  }

  // --- 2. REGISTER LOGIC ---
  Future<void> _registerStudent() async {
    if (lastScannedIp == null) return;
    _notify("Linking to teacher's server...");

    try {
      final response = await http
          .post(
            Uri.parse(
              'http://$lastScannedIp:8080/register_student',
            ),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "name": _nameController.text.trim(),
              "id": _idController.text.trim(),
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        setState(() => isRegistered = true);
        _notify("Verified! You are now in the lobby.");
      }
    } catch (e) {
      _notify(
        "Connection Failed. Check WiFi settings.",
        error: true,
      );
    }
  }

  // --- 3. SYNC & START LOGIC ---
  Future<void> _syncQuiz() async {
    setState(() => isSyncing = true);

    // Security: Check Mobile Data
    var connectivity = await Connectivity()
        .checkConnectivity();
    if (connectivity.contains(ConnectivityResult.mobile)) {
      _notify(
        "TURN OFF MOBILE DATA! Security protocol violation.",
        error: true,
      );
      setState(() => isSyncing = false);
      return;
    }

    try {
      final res = await http
          .get(
            Uri.parse(
              'http://$lastScannedIp:8080/fetch_quiz',
            ),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200) {
        var data = jsonDecode(res.body);
        if (!mounted) return;

        // Launch the Exam Screen
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (c) =>
                StudentExamScreen(quizData: data),
          ),
        );
      } else {
        _notify(
          "Quiz not yet hosted by teacher.",
          error: true,
        );
      }
    } catch (e) {
      _notify(
        "Sync Error. Teacher disconnected?",
        error: true,
      );
    } finally {
      if (mounted) setState(() => isSyncing = false);
    }
  }

  // --- UI DIALOGS ---
  Future<void> _showConnectionDialog(
    String ssid,
    String pass,
  ) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25),
        ),
        title: Row(
          children: [
            Icon(Icons.wifi_tethering, color: primaryBlue),
            const SizedBox(width: 10),
            const Text("Connect WiFi"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Teacher's Network:",
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
            Text(
              ssid,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "Password:",
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
              ),
            ),
            Text(
              pass,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                letterSpacing: 1.2,
              ),
            ),
            const Divider(height: 30),
            const Text(
              "1. Go to WiFi Settings.\n2. Connect to the network above.\n3. Return here and press I AM CONNECTED.",
              style: TextStyle(fontSize: 13, height: 1.5),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => AppSettings.openAppSettings(
              type: AppSettingsType.wifi,
            ),
            child: const Text("OPEN WIFI SETTINGS"),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              "I AM CONNECTED",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // --- UI BUILDING ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(30),
              child: Column(
                children: [
                  if (!isRegistered) ...[
                    _buildStepInfo("1", "Identity Check"),
                    const SizedBox(height: 15),
                    _modernField(
                      _nameController,
                      "Full Name",
                      Icons.person_outline,
                    ),
                    const SizedBox(height: 15),
                    _modernField(
                      _idController,
                      "Student ID / Roll No",
                      Icons.badge_outlined,
                    ),
                    const SizedBox(height: 30),
                    _buildStepInfo(
                      "2",
                      "Server Authentication",
                    ),
                  ] else ...[
                    _buildStepInfo(
                      "✓",
                      "Identity Verified",
                    ),
                    const SizedBox(height: 40),
                    _buildStepInfo(
                      "3",
                      "Synchronize & Launch",
                    ),
                  ],
                  const SizedBox(height: 20),
                  _actionButton(
                    label: isRegistered
                        ? "AUTHENTICATED"
                        : "SCAN TEACHER QR",
                    icon: isRegistered
                        ? Icons.verified
                        : Icons.qr_code_scanner,
                    onPressed: isRegistered
                        ? null
                        : _openScanner,
                    color: isRegistered
                        ? Colors.green.shade600
                        : primaryBlue,
                  ),
                  if (isRegistered) ...[
                    const SizedBox(height: 20),
                    _actionButton(
                      label: isSyncing
                          ? "FETCHING EXAM..."
                          : "START QUIZ NOW",
                      icon: Icons.play_circle_fill,
                      onPressed: isSyncing
                          ? null
                          : _syncQuiz,
                      color: Colors.orange.shade800,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(
        top: 60,
        bottom: 40,
        left: 30,
        right: 30,
      ),
      decoration: BoxDecoration(
        color: primaryBlue,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(40),
        ),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Join Examination",
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          Text(
            "Connect to the classroom server to start.",
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepInfo(String step, String title) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: primaryBlue.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Text(
            step,
            style: TextStyle(
              color: primaryBlue,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.blueGrey,
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _modernField(
    TextEditingController ctrl,
    String hint,
    IconData icon,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: ctrl,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(
            icon,
            color: primaryBlue,
            size: 20,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(15),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 18,
          ),
        ),
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    required Color color,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white, size: 22),
        label: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: Colors.grey.shade300,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          elevation: 4,
        ),
      ),
    );
  }
}

// --- SCANNER OVERLAY SCREEN ---
class QRScannerOverlay extends StatelessWidget {
  const QRScannerOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan Teacher's QR"),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.black,
      body: MobileScanner(
        onDetect: (capture) {
          final barcodes = capture.barcodes;
          if (barcodes.isNotEmpty &&
              barcodes.first.rawValue != null) {
            Navigator.pop(context, barcodes.first.rawValue);
          }
        },
      ),
    );
  }
}
