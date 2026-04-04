import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:app_settings/app_settings.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zero_net_final/Student/exam_screen.dart';
import 'package:zero_net_final/Student/student_dashboard.dart';
import 'package:zero_net_final/Student/lesson_library.dart';
import 'package:zero_net_final/Student/my_progress.dart';
import 'package:zero_net_final/Teacher/settings.dart'; // Settings Screen

class JoinQuizScreen extends StatefulWidget {
  const JoinQuizScreen({super.key});

  @override
  State<JoinQuizScreen> createState() =>
      _JoinQuizScreenState();
}

class _JoinQuizScreenState extends State<JoinQuizScreen> {
  // MATRIX THEME PALETTE
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);
  final Color textSecondary = Colors.white38;

  String? lastScannedIp;
  bool isRegistered = false;
  bool isSyncing = false;

  String savedName = "Loading...";
  String savedId = "---";

  @override
  void initState() {
    super.initState();
    _loadIdentity();
  }

  Future<void> _loadIdentity() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      savedName =
          prefs.getString('user_name') ?? "Unknown Student";
      savedId = prefs.getString('user_id') ?? "NO_ID";
    });
  }

  void _notify(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: error
            ? Colors.redAccent
            : emeraldGreen,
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

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('host_ip', lastScannedIp!);

        await _showConnectionDialog(parts[1], parts[2]);
        _registerStudent();
      } catch (e) {
        _notify("Invalid QR Data Node", error: true);
      }
    } else {
      _notify("Invalid ZeroNet Protocol", error: true);
    }
  }

  // --- 2. REGISTER LOGIC ---
  Future<void> _registerStudent() async {
    if (lastScannedIp == null) return;
    _notify("Establishing secure uplink...");

    try {
      final response = await http
          .post(
            Uri.parse(
              'http://$lastScannedIp:8080/register_student',
            ),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "name": savedName,
              "id": savedId,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        setState(() => isRegistered = true);
        _notify("Uplink Verified! Node added to lobby.");
      } else {
        _notify("Host rejected the uplink.", error: true);
      }
    } catch (e) {
      _notify(
        "Connection Breach. Check WiFi settings.",
        error: true,
      );
    }
  }

  // --- 3. SYNC & START LOGIC ---
  Future<void> _syncQuiz() async {
    setState(() => isSyncing = true);
    var connectivity = await Connectivity()
        .checkConnectivity();

    if (connectivity.contains(ConnectivityResult.mobile)) {
      _notify(
        "SECURITY ALERT: DISCONNECT MOBILE DATA!",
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
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (c) => StudentExamScreen(
              quizData: data,
              studentId: savedId,
              studentName: savedName,
            ),
          ),
        );
      } else {
        _notify(
          "Data node not yet available on host.",
          error: true,
        );
      }
    } catch (e) {
      _notify(
        "Protocol Error. Link disconnected.",
        error: true,
      );
    } finally {
      if (mounted) setState(() => isSyncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(30),
              child: Column(
                children: [
                  _buildIdentityNode(),
                  const SizedBox(height: 40),
                  if (!isRegistered) ...[
                    _buildStepInfo(
                      "01",
                      "ESTABLISH HANDSHAKE",
                    ),
                  ] else ...[
                    _buildStepInfo(
                      "✓",
                      "HANDSHAKE VERIFIED",
                    ),
                    const SizedBox(height: 40),
                    _buildStepInfo(
                      "02",
                      "TERMINAL SYNCHRONIZATION",
                    ),
                  ],
                  const SizedBox(height: 25),
                  _actionButton(
                    label: isRegistered
                        ? "LINK ESTABLISHED"
                        : "INITIALIZE SCAN",
                    icon: isRegistered
                        ? Icons.verified_user_rounded
                        : Icons.sensors_rounded,
                    onPressed: isRegistered
                        ? null
                        : _openScanner,
                    color: isRegistered
                        ? emeraldGreen
                        : const Color(0xFF3B82F6),
                  ),
                  if (isRegistered) ...[
                    const SizedBox(height: 20),
                    _actionButton(
                      label: isSyncing
                          ? "SYNCING..."
                          : "LAUNCH EXAMINATION",
                      icon: Icons.power_rounded,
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
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  // --- UI WIDGETS ---

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Colors.white.withOpacity(0.05),
            width: 1,
          ),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: 2, // Join Quiz (Bolt) is active
        onTap: (index) {
          if (index == 0)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (c) => const StudentDashboard(),
              ),
            );
          if (index == 1)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (c) => const LessonLibrary(),
              ),
            );
          // Index 2 is current
          if (index == 3)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (c) => const MyProgressScreen(),
              ),
            );
          if (index == 4)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (c) => const SettingsScreen(),
              ),
            );
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: bgDark,
        selectedItemColor: emeraldGreen,
        unselectedItemColor: Colors.white24,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedFontSize: 10,
        unselectedFontSize: 10,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Terminal',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.book_rounded),
            label: 'Library',
          ),
          BottomNavigationBarItem(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: emeraldGreen,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.bolt_rounded,
                color: bgDark,
                size: 20,
              ),
            ),
            label: '',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.analytics_rounded),
            label: 'Stats',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.account_circle_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(
        top: 70,
        bottom: 40,
        left: 30,
        right: 30,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFF1E293B), bgDark],
        ),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(40),
        ),
        border: Border(
          bottom: BorderSide(
            color: emeraldGreen.withOpacity(0.1),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "UPLINK MODULE",
            style: TextStyle(
              color: emeraldGreen,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Join Session",
            style: TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Secure link via host terminal QR.",
            style: TextStyle(
              color: Colors.white38,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIdentityNode() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.05),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: emeraldGreen.withOpacity(0.1),
            child: Icon(
              Icons.person_outline_rounded,
              color: emeraldGreen,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "ACTIVE NODE",
                  style: TextStyle(
                    color: emeraldGreen,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  savedName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  "ID: $savedId",
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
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
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: emeraldGreen.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: emeraldGreen.withOpacity(0.2),
            ),
          ),
          child: Text(
            step,
            style: TextStyle(
              color: emeraldGreen,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),
        ),
        const SizedBox(width: 15),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            color: Colors.white54,
            fontSize: 12,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
    required Color color,
  }) {
    bool isDisabled = onPressed == null;
    return SizedBox(
      width: double.infinity,
      height: 65,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(
          icon,
          color: isDisabled ? Colors.white24 : Colors.white,
          size: 22,
        ),
        label: Text(
          label,
          style: TextStyle(
            color: isDisabled
                ? Colors.white24
                : Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 16,
            letterSpacing: 1,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          disabledBackgroundColor: surfaceDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: isDisabled ? 0 : 8,
        ),
      ),
    );
  }

  Future<void> _showConnectionDialog(
    String ssid,
    String pass,
  ) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: surfaceDark,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: emeraldGreen.withOpacity(0.2),
          ),
          borderRadius: BorderRadius.circular(25),
        ),
        title: Row(
          children: [
            Icon(
              Icons.wifi_tethering_rounded,
              color: emeraldGreen,
            ),
            const SizedBox(width: 10),
            const Text(
              "UPLINK REQUIRED",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Host Network:",
              style: TextStyle(
                color: textSecondary,
                fontSize: 11,
                letterSpacing: 1,
              ),
            ),
            Text(
              ssid,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 15),
            Text(
              "Access Key:",
              style: TextStyle(
                color: textSecondary,
                fontSize: 11,
                letterSpacing: 1,
              ),
            ),
            Text(
              pass,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 20,
                color: emeraldGreen,
                letterSpacing: 2,
              ),
            ),
            const Divider(
              height: 40,
              color: Colors.white10,
            ),
            const Text(
              "Connect to this WiFi in settings, then return to synchronize.",
              style: TextStyle(
                fontSize: 12,
                color: Colors.white60,
                height: 1.5,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => AppSettings.openAppSettings(
              type: AppSettingsType.wifi,
            ),
            child: Text(
              "OPEN SETTINGS",
              style: TextStyle(color: textSecondary),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: emeraldGreen,
              foregroundColor: bgDark,
            ),
            child: const Text(
              "INITIALIZED",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class QRScannerOverlay extends StatelessWidget {
  const QRScannerOverlay({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "PROTOCOL SCANNER",
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            fontSize: 14,
          ),
        ),
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: const Color(0xFF10B981),
        elevation: 0,
        centerTitle: true,
      ),
      backgroundColor: Colors.black,
      body: MobileScanner(
        onDetect: (capture) {
          final barcodes = capture.barcodes;
          if (barcodes.isNotEmpty &&
              barcodes.first.rawValue != null)
            Navigator.pop(context, barcodes.first.rawValue);
        },
      ),
    );
  }
}
