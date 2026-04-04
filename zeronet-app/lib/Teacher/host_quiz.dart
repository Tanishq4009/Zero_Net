import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart'; // NAYA IMPORT
import 'package:zero_net_final/Student/evaluation.dart';
import 'package:zero_net_final/quiz_database.dart';
import 'package:zero_net_final/result_database.dart';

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

  // MATRIX THEME COLORS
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

  // --- LOGIC: SCORE CALCULATION ---
  Future<int> _calculateScore(
    int quizId,
    Map<String, dynamic> studentResponses,
  ) async {
    int score = 0;
    final correctQuestions = await QuizDatabase.instance
        .getQuestionsForQuiz(quizId);

    for (var q in correctQuestions) {
      String qId = q['id'].toString();
      String correctAnswer = q['correct'].toString();

      if (studentResponses.containsKey(qId)) {
        if (studentResponses[qId]
                .toString()
                .trim()
                .toUpperCase() ==
            correctAnswer.trim().toUpperCase()) {
          score++;
        }
      }
    }
    return score;
  }

  // --- SERVER CONTROL ---
  Future<void> _startOfflineServer() async {
    try {
      if (Platform.isAndroid) {
        await [
          Permission.location,
          Permission.nearbyWifiDevices,
        ].request();
      }

      // Bind to any IPv4, standard for hotspot hosting
      _server = await HttpServer.bind(
        InternetAddress.anyIPv4,
        8080,
        shared: true,
      );

      _server!.listen((HttpRequest request) async {
        String requesterIp =
            request.connectionInfo!.remoteAddress.address;

        // 1. ROUTE: Student Registration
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
        // 2. ROUTE: Fetch Quiz Data
        else if (request.uri.path == '/fetch_quiz') {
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
        // 3. ROUTE: RECEIVE RESULTS (POST REQUEST)
        else if (request.uri.path == '/submit_results' &&
            request.method == 'POST') {
          try {
            final body = await utf8.decodeStream(request);
            final Map<String, dynamic> data = jsonDecode(
              body,
            );

            int qId = data['quiz_id'];
            Map<String, dynamic> responses =
                data['responses'] ?? {};

            int mcqMarks = await _calculateScore(
              qId,
              responses,
            );
            final allQs = await QuizDatabase.instance
                .getQuestionsForQuiz(qId);
            int totalQs = allQs.length;

            await ResultDatabase.instance.insertResult({
              'quiz_id': qId,
              'quiz_title':
                  data['quiz_title'] ?? widget.quizTitle,
              'subject': data['subject'] ?? 'General',
              'student_id': data['student_id'],
              'student_name': data['student_name'],
              'mcq_score': mcqMarks,
              'short_score': 0,
              'total_marks': mcqMarks,
              'max_marks': totalQs,
              'status': 'Pending',
              'is_published': 0,
              'responses_json': body,
              'submission_time':
                  data['submission_time'] ??
                  DateTime.now().toIso8601String(),
            });

            print(
              "[SERVER] Data archived for student: ${data['student_name']}",
            );
            _sendResponse(request, {
              "status": "SUCCESS",
              "message": "Archived",
            });
          } catch (e) {
            print(
              "[SERVER ERROR] Result processing failed: $e",
            );
            _sendError(
              request,
              HttpStatus.internalServerError,
              "Server Error",
            );
          }
        }
        // 4. ROUTE: Complete Exam (Disconnect)
        else if (request.uri.path == '/complete_exam') {
          _sendResponse(request, {"status": "removed"});
        }
        // 5. ROUTE: Fetch Results for Sync
        else if (request.uri.path == '/get_my_results') {
          final studentId =
              request.uri.queryParameters['student_id'];
          final results = await ResultDatabase
              .instance
              .database
              .then((db) {
                return db.query(
                  'student_results',
                  where:
                      'student_id = ? AND is_published = 1',
                  whereArgs: [studentId],
                );
              });
          _sendResponse(request, results);
        } else {
          _sendError(
            request,
            HttpStatus.notFound,
            "Not Found",
          );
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
    }
  }

  void _sendResponse(HttpRequest request, dynamic data) {
    try {
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.json
        ..headers.add("Access-Control-Allow-Origin", "*")
        ..write(jsonEncode(data))
        ..close();
    } catch (e) {
      print("Error sending response: $e");
    }
  }

  void _sendError(
    HttpRequest request,
    int code,
    String msg,
  ) {
    try {
      request.response
        ..statusCode = code
        ..write(msg)
        ..close();
    } catch (e) {
      print("Error sending error: $e");
    }
  }

  // --- 🔥 SMART IP DETECTION & NETWORK CHECK 🔥 ---
  Future<void> _finalizeAndLive() async {
    // 1. Check for Mobile Data
    var connectivityResults = await Connectivity()
        .checkConnectivity();
    if (connectivityResults.contains(
      ConnectivityResult.mobile,
    )) {
      _showSnackBar(
        "CRITICAL: Turn off Mobile Data to prevent connection drops!",
      );
    }

    _showLoading();
    await Future.delayed(
      const Duration(seconds: 1),
    ); // Buffer for hardware

    try {
      List<NetworkInterface> interfaces =
          await NetworkInterface.list(
            includeLoopback: false,
            type: InternetAddressType.IPv4,
          );

      String? detectedIp;

      // 2. Smart filtering: Prioritize Hotspot IP format (192.168.x.x)
      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          if (!addr.isLoopback) {
            if (addr.address.startsWith("192.168.")) {
              detectedIp = addr.address;
              break;
            }
            // Fallback
            detectedIp ??= addr.address;
          }
        }
        if (detectedIp != null &&
            detectedIp.startsWith("192.168."))
          break;
      }

      Navigator.pop(context);
      setState(() {
        // Fallback to standard android hotspot IP if none detected
        serverIp = detectedIp ?? "192.168.43.1";
        currentStep = 2;
      });
    } catch (e) {
      Navigator.pop(context);
      _showSnackBar(
        "IP Detection Alert. Defaulting to standard Hotspot IP.",
      );
      setState(() {
        serverIp = "192.168.43.1"; // Ultimate fallback
        currentStep = 2;
      });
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
        actions: [
          if (currentStep == 2)
            IconButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (c) => EvaluationListScreen(
                      quizId: widget.quizId,
                      quizTitle: widget.quizTitle,
                    ),
                  ),
                );
              },
              icon: Icon(
                Icons.assignment_turned_in_rounded,
                color: emeraldGreen,
              ),
            ),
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
        const SizedBox(height: 60),
        _btn(
          "INITIALIZE SERVER",
          emeraldGreen,
          _startOfflineServer,
        ),
      ],
    ),
  );

  Widget _hotspotUI() => Padding(
    padding: const EdgeInsets.all(30),
    child: Column(
      children: [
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
          ),
          child: Column(
            children: [
              const Text(
                "ENTRY SCANNER",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 20),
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
                  fontSize: 16,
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
                "ID: ${connectedStudents[i]['id']}\nIP: ${connectedStudents[i]['ip']}",
                style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 11,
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
    barrierDismissible: false,
    builder: (c) => Center(
      child: CircularProgressIndicator(color: emeraldGreen),
    ),
  );
  void _showSnackBar(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(m),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
}
