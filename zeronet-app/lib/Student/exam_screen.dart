import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:screen_protector/screen_protector.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

class StudentExamScreen extends StatefulWidget {
  final Map<String, dynamic> quizData;
  final String studentId;
  final String studentName;

  const StudentExamScreen({
    super.key,
    required this.quizData,
    required this.studentId,
    required this.studentName,
  });

  @override
  State<StudentExamScreen> createState() =>
      _StudentExamScreenState();
}

class _StudentExamScreenState
    extends State<StudentExamScreen>
    with WidgetsBindingObserver {
  int _currentIndex = 0;
  int _warningCount = 0;
  bool _isExamOver = false;
  bool _isSubmitting = false;
  late Timer _timer;
  late int _secondsRemaining;
  late List<dynamic> _questions;

  final Map<int, String> _selectedAnswers = {};
  final Map<int, TextEditingController> _textControllers =
      {};

  // MATRIX THEME PALETTE
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);
  final Color criticalRed = const Color(0xFFEF4444);

  @override
  void initState() {
    super.initState();
    _questions = widget.quizData['questions'] ?? [];
    _secondsRemaining =
        (widget.quizData['duration_minutes'] ?? 10) * 60;
    WidgetsBinding.instance.addObserver(this);
    _setupSecurity();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (
      t,
    ) {
      if (_secondsRemaining > 0) {
        if (mounted) setState(() => _secondsRemaining--);
      } else {
        _timer.cancel();
        _terminateExam(
          "TIME EXPIRED: Protocol Auto-submission active.",
        );
      }
    });
  }

  Future<void> _setupSecurity() async {
    await ScreenProtector.preventScreenshotOn();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );
  }

  // --- LOGIC: UPLINK TO TEACHER ---
  Future<bool> _submitFinalPayload() async {
    String teacherIp = widget.quizData['server_ip'] ?? "";
    if (teacherIp.isEmpty) {
      debugPrint("ERROR: Teacher IP node is missing.");
      return false;
    }

    setState(() => _isSubmitting = true);

    // 1. JSON Payload Taiyar Karo
    Map<String, dynamic> studentPayload = {
      "student_id": widget.studentId,
      "student_name": widget.studentName,
      "quiz_id": widget.quizData['quiz_id'],
      "quiz_title":
          widget.quizData['title'] ?? "Offline Quiz",
      "submission_time": DateTime.now().toIso8601String(),
      "responses": _selectedAnswers.map((index, value) {
        return MapEntry(
          _questions[index]['id'].toString(),
          value,
        );
      }),
      "short_answers": _textControllers.map((
        index,
        controller,
      ) {
        return MapEntry(
          _questions[index]['id'].toString(),
          controller.text.trim(),
        );
      }),
    };

    try {
      // 2. POST Request (Ensure URL is correct)
      final response = await http
          .post(
            Uri.parse(
              'http://$teacherIp:8080/submit_results',
            ),
            headers: {
              "Content-Type": "application/json",
              "Accept": "application/json",
            },
            body: jsonEncode(studentPayload),
          )
          .timeout(const Duration(seconds: 15));

      // 3. Response Validation
      if (response.statusCode == 200) {
        debugPrint("[TERMINAL]: Uplink confirmed by host.");
        return true;
      } else {
        debugPrint(
          "[ERROR]: Host rejected data. Code: ${response.statusCode}",
        );
        return false;
      }
    } catch (e) {
      debugPrint("[CRITICAL]: Uplink protocol failed: $e");
      return false;
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    ScreenProtector.preventScreenshotOff();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
    );
    for (var c in _textControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _terminateExam(String msg) async {
    if (_isExamOver) return;
    setState(() => _isExamOver = true);
    _timer.cancel();

    _showSubmissionOverlay();

    bool success = await _submitFinalPayload();

    if (!mounted) return;
    Navigator.of(
      context,
      rootNavigator: true,
    ).pop(); // Close overlay

    _showFinalStatusDialog(success, msg);
  }

  // --- UI: STATUS DIALOG ---
  void _showFinalStatusDialog(bool success, String msg) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        backgroundColor: surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: success ? emeraldGreen : criticalRed,
            width: 2,
          ),
        ),
        title: Text(
          success ? "UPLINK SUCCESSFUL" : "UPLINK FAILURE",
          style: TextStyle(
            color: success ? emeraldGreen : criticalRed,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        content: Text(
          success
              ? "Your responses have been encrypted and archived on the host node."
              : "Connection to host lost. Please do not close the app and inform the teacher.",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: success
                  ? emeraldGreen
                  : criticalRed,
              foregroundColor: bgDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.of(
              context,
            ).popUntil((r) => r.isFirst),
            child: const Text(
              "EXIT TERMINAL",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showSubmissionOverlay() {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      pageBuilder: (c, a1, a2) => PopScope(
        canPop: false,
        child: Material(
          color: Colors.black.withOpacity(0.8),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(
                  color: emeraldGreen,
                  strokeWidth: 6,
                ),
                const SizedBox(height: 30),
                Text(
                  "ENCRYPTING & SYNCING DATA...",
                  style: TextStyle(
                    color: emeraldGreen,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  "Uplink in progress. Do not disconnect.",
                  style: TextStyle(
                    color: Colors.white38,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (!_isExamOver && !_isSubmitting) {
        setState(() => _warningCount++);
        if (_warningCount >= 3) {
          _terminateExam(
            "SECURITY BREACH: Unauthorized background switch.",
          );
        } else {
          _showWarningDialog();
        }
      }
    }
  }

  // --- UI BUILDING ---
  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty)
      return Scaffold(
        backgroundColor: bgDark,
        body: const Center(
          child: Text(
            "DATA NODE EMPTY",
            style: TextStyle(color: Colors.white),
          ),
        ),
      );

    final q = _questions[_currentIndex];
    bool isShort = q['optA'] == "" || q['optA'] == null;
    bool isTF =
        (q['optC'] == "" || q['optC'] == null) && !isShort;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: bgDark,
        appBar: _buildExamAppBar(),
        body: Column(
          children: [
            LinearProgressIndicator(
              value:
                  (_currentIndex + 1) / _questions.length,
              backgroundColor: Colors.white10,
              color: emeraldGreen,
              minHeight: 6,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      "PROCEDURE ${_currentIndex + 1} OF ${_questions.length}",
                      style: TextStyle(
                        color: emeraldGreen,
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      q['question_text'] ?? "Decrypting...",
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 40),
                    if (isShort)
                      _shortUI(_currentIndex)
                    else if (isTF)
                      _tfUI(q)
                    else
                      _mcqUI(q),
                  ],
                ),
              ),
            ),
            _navBar(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildExamAppBar() {
    bool lowTime = _secondsRemaining < 60;
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: bgDark,
      elevation: 0,
      title: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: lowTime
              ? criticalRed.withOpacity(0.1)
              : emeraldGreen.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: lowTime
                ? criticalRed.withOpacity(0.3)
                : emeraldGreen.withOpacity(0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.timer_outlined,
              size: 16,
              color: lowTime ? criticalRed : emeraldGreen,
            ),
            const SizedBox(width: 8),
            Text(
              _formatTime(_secondsRemaining),
              style: TextStyle(
                color: lowTime ? criticalRed : emeraldGreen,
                fontSize: 16,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
      actions: [
        Center(
          child: Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Text(
              "ERRORS: $_warningCount/2",
              style: TextStyle(
                color: _warningCount > 0
                    ? criticalRed
                    : Colors.white60,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _mcqUI(dynamic q) => Column(
    children: [
      'A',
      'B',
      'C',
      'D',
    ].map((l) => _opt(l, q['opt$l'] ?? "")).toList(),
  );
  Widget _tfUI(dynamic q) => Column(
    children: [_opt('A', 'TRUE'), _opt('B', 'FALSE')],
  );

  Widget _shortUI(int i) {
    _textControllers.putIfAbsent(
      i,
      () => TextEditingController(),
    );
    return TextField(
      controller: _textControllers[i],
      maxLines: 6,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        filled: true,
        fillColor: surfaceDark,
        hintText: "Initialize input buffer...",
        hintStyle: const TextStyle(color: Colors.white24),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(
            color: Colors.white10,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: emeraldGreen),
        ),
      ),
    );
  }

  Widget _opt(String l, String t) {
    if (t.isEmpty) return const SizedBox();
    bool sel = _selectedAnswers[_currentIndex] == l;
    return GestureDetector(
      onTap: _isExamOver
          ? null
          : () => setState(
              () => _selectedAnswers[_currentIndex] = l,
            ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: sel ? emeraldGreen : surfaceDark,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: sel
                ? emeraldGreen
                : Colors.white.withOpacity(0.05),
          ),
          boxShadow: sel
              ? [
                  BoxShadow(
                    color: emeraldGreen.withOpacity(0.3),
                    blurRadius: 15,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Text(
              l,
              style: TextStyle(
                color: sel ? bgDark : emeraldGreen,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                t,
                style: TextStyle(
                  color: sel ? bgDark : Colors.white,
                  fontWeight: sel
                      ? FontWeight.bold
                      : FontWeight.normal,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navBar() => Container(
    padding: const EdgeInsets.fromLTRB(24, 10, 24, 40),
    decoration: BoxDecoration(
      color: bgDark,
      border: Border(
        top: BorderSide(
          color: Colors.white.withOpacity(0.05),
        ),
      ),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (_currentIndex > 0)
          IconButton.filledTonal(
            onPressed: () =>
                setState(() => _currentIndex--),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
            ),
            style: IconButton.styleFrom(
              backgroundColor: surfaceDark,
              foregroundColor: emeraldGreen,
            ),
          )
        else
          const SizedBox(width: 48),

        SizedBox(
          height: 55,
          width: 160,
          child: ElevatedButton(
            onPressed: () =>
                _currentIndex < _questions.length - 1
                ? setState(() => _currentIndex++)
                : _showSubmit(),
            style: ElevatedButton.styleFrom(
              backgroundColor: emeraldGreen,
              foregroundColor: bgDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              _currentIndex == _questions.length - 1
                  ? "FINALIZE"
                  : "NEXT",
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  String _formatTime(int s) =>
      "${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}";

  void _showWarningDialog() => showDialog(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: surfaceDark,
      title: const Text(
        "⚠️ SECURITY ALERT",
        style: TextStyle(
          color: Colors.redAccent,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: Text(
        "Tab switch detected. System stability compromised. Warning: $_warningCount/2",
        style: const TextStyle(color: Colors.white70),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text(
            "RESUME MODULE",
            style: TextStyle(color: Colors.blueAccent),
          ),
        ),
      ],
    ),
  );

  void _showSubmit() => showDialog(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: surfaceDark,
      title: const Text(
        "FINALIZE DATA?",
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: const Text(
        "All responses will be encrypted and sent to the host.",
        style: TextStyle(color: Colors.white60),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text(
            "REVISE",
            style: TextStyle(color: Colors.white38),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: emeraldGreen,
            foregroundColor: bgDark,
          ),
          onPressed: () {
            Navigator.pop(c);
            _terminateExam("Manual Submission Successful.");
          },
          child: const Text("CONFIRM"),
        ),
      ],
    ),
  );
}
