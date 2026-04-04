import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:app_settings/app_settings.dart';

class JoinQuizScreen extends StatefulWidget {
  const JoinQuizScreen({super.key});

  @override
  State<JoinQuizScreen> createState() =>
      _JoinQuizScreenState();
}

class _JoinQuizScreenState extends State<JoinQuizScreen> {
  final Color primaryBlue = const Color(0xFF2D4990);
  String? lastScannedIp;
  bool isRegistered = false;

  void _notify(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error
            ? Colors.redAccent
            : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  // --- GATEWAY DETECTION LOGIC ---
  // Agar QR scan fail ho ya IP mismatch ho, toh ye hamesha .1 par hit karega
  Future<String?> _getGatewayIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );

      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          // Hotspot ka IP hamesha current subnet ka .1 hota hai
          List<String> parts = addr.address.split('.');
          if (parts.length == 4) {
            parts[3] = '1';
            return parts.join('.');
          }
        }
      }
    } catch (e) {
      print("Gateway detection error: $e");
    }
    return null;
  }

  void _openScanner() async {
    final String? qrData = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const QRScannerOverlay(),
      ),
    );

    await Future.delayed(const Duration(milliseconds: 300));

    if (qrData != null && qrData.startsWith("ZN|")) {
      final parts = qrData.split('|');
      // parts[3] scan ki gayi IP hai
      lastScannedIp = parts[3];

      if (mounted) {
        await _showConnectionDialog(
          parts[1],
          parts[2],
          parts[3],
        );

        _notify("Wait... Stabilizing secure tunnel...");
        await Future.delayed(const Duration(seconds: 3));

        _registerWithTeacher();
      }
    } else if (qrData != null) {
      _notify("Invalid QR Code Format", error: true);
    }
  }

  Future<void> _registerWithTeacher() async {
    // FIX APPLIED: Priority 1: Scanned IP (100% accurate), Priority 2: Detected Gateway (Fallback)
    String? detectedGateway = await _getGatewayIp();
    String finalIp = lastScannedIp ?? detectedGateway ?? "";

    if (finalIp.isEmpty) {
      _notify("No IP found. Scan again.", error: true);
      return;
    }

    final String url =
        'http://$finalIp:8080/register_student';
    print("DEBUG: Final Target URL -> $url");

    try {
      final response = await http
          .post(
            Uri.parse(url),
            headers: {
              "Content-Type": "application/json",
              "Accept": "application/json",
            },
            body: jsonEncode({
              "name": "Student_Alpha",
              "id": "STU_${DateTime.now().millisecond}",
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        setState(() => isRegistered = true);
        _notify("Success! Registered with Teacher.");
      } else {
        _notify(
          "Server Error: ${response.statusCode}",
          error: true,
        );
      }
    } catch (e) {
      print("CONNECTION ERROR: $e");
      String userError = "Cannot reach Teacher.";
      if (e is SocketException) {
        userError =
            "Network Unreachable. Turn OFF Mobile Data!";
      }
      _notify(userError, error: true);
    }
  }

  Future<void> _showConnectionDialog(
    String ssid,
    String pass,
    String ip,
  ) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text("Teacher Found!"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text("Copy Password"),
              subtitle: Text(pass),
              onTap: () {
                Clipboard.setData(
                  ClipboardData(text: pass),
                );
                _notify("Password Copied!");
              },
            ),
            ListTile(
              leading: const Icon(Icons.wifi),
              title: const Text("Connect to WiFi"),
              subtitle: Text(ssid),
              onTap: () => AppSettings.openAppSettings(
                type: AppSettingsType.wifi,
              ),
            ),
            const Divider(),
            const Text(
              "Important: Once connected, come back here and press 'I AM CONNECTED'",
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
            ),
            onPressed: () => Navigator.pop(context),
            child: const Text(
              "I AM CONNECTED",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Join Exam"),
        centerTitle: true,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isRegistered
                  ? Icons.check_circle
                  : Icons.wifi_find,
              size: 100,
              color: isRegistered
                  ? Colors.green
                  : primaryBlue,
            ),
            const SizedBox(height: 20),
            Text(
              isRegistered
                  ? "You are in the room!"
                  : "Scanning for Teacher...",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: 250,
              height: 50,
              child: ElevatedButton(
                onPressed: !isRegistered
                    ? _openScanner
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  "1. SCAN & CONNECT",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
            if (isRegistered) ...[
              const SizedBox(height: 15),
              SizedBox(
                width: 250,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    /* Future Quiz Sync Logic */
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                  ),
                  child: const Text(
                    "2. SYNC QUIZ",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class QRScannerOverlay extends StatefulWidget {
  const QRScannerOverlay({super.key});

  @override
  State<QRScannerOverlay> createState() =>
      _QRScannerOverlayState();
}

class _QRScannerOverlayState
    extends State<QRScannerOverlay> {
  final MobileScannerController controller =
      MobileScannerController();
  bool isScanned = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Scan Teacher QR"),
        backgroundColor: Colors.black,
      ),
      backgroundColor: Colors.black,
      body: MobileScanner(
        controller: controller,
        onDetect: (capture) async {
          if (isScanned) return;
          final barcodes = capture.barcodes;
          if (barcodes.isNotEmpty &&
              barcodes.first.rawValue != null) {
            isScanned = true;
            final String code = barcodes.first.rawValue!;
            await controller.stop();
            if (mounted) Navigator.pop(context, code);
          }
        },
      ),
    );
  }
}
