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

  final Map<int, String> _selectedAnswers =
      {}; // For MCQ/TF
  final Map<int, TextEditingController> _textControllers =
      {}; // For Subjective

  // MATRIX THEME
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

  // --- SECURITY PROTOCOLS ---
  Future<void> _setupSecurity() async {
    await ScreenProtector.preventScreenshotOn();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );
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

  // --- CHEAT DETECTION ---
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (!_isExamOver && !_isSubmitting) {
        setState(() => _warningCount++);
        if (_warningCount >= 3) {
          _terminateExam(
            "SECURITY BREACH: Multiple background switches detected.",
          );
        } else {
          _showWarningDialog();
        }
      }
    }
  }

  // --- UPLINK LOGIC (SEND TO TEACHER) ---
  Future<bool> _submitFinalPayload() async {
    String teacherIp = widget.quizData['server_ip'] ?? "";
    if (teacherIp.isEmpty) return false;

    setState(() => _isSubmitting = true);

    // Prepare combined response map
    Map<String, String> mcqResponses = {};
    _selectedAnswers.forEach((index, val) {
      mcqResponses[_questions[index]['id'].toString()] =
          val;
    });

    Map<String, String> shortResponses = {};
    _textControllers.forEach((index, controller) {
      shortResponses[_questions[index]['id'].toString()] =
          controller.text.trim();
    });

    Map<String, dynamic> studentPayload = {
      "student_id": widget.studentId,
      "student_name": widget.studentName,
      "quiz_id": widget.quizData['quiz_id'],
      "quiz_title":
          widget.quizData['title'] ?? "Offline Quiz",
      "subject": widget.quizData['subject'] ?? "General",
      "submission_time": DateTime.now().toIso8601String(),
      "responses": mcqResponses,
      "short_answers": shortResponses,
    };

    try {
      final response = await http
          .post(
            Uri.parse(
              'http://$teacherIp:8080/submit_results',
            ),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode(studentPayload),
          )
          .timeout(const Duration(seconds: 15));

      return response.statusCode == 200;
    } catch (e) {
      return false;
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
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

  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) return _buildEmptyState();

    final q = _questions[_currentIndex];
    // LOGIC: Check if it's MCQ, TF, or Short Answer
    bool isShort = q['optA'] == null || q['optA'] == "";
    bool isTF =
        (q['optC'] == null || q['optC'] == "") && !isShort;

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
              minHeight: 4,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      "PROCEDURE ${_currentIndex + 1}/${_questions.length}",
                      style: TextStyle(
                        color: emeraldGreen,
                        fontWeight: FontWeight.w900,
                        fontSize: 10,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      q['question_text'] ??
                          "Decrypting Question...",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 35),

                    if (isShort)
                      _buildShortAnswerUI(_currentIndex)
                    else if (isTF)
                      _buildTFUI(q)
                    else
                      _buildMCQUI(q),
                  ],
                ),
              ),
            ),
            _buildNavigationTray(),
          ],
        ),
      ),
    );
  }

  // --- DYNAMIC UI BUILDERS ---

  Widget _buildMCQUI(dynamic q) {
    return Column(
      children: ['A', 'B', 'C', 'D']
          .map(
            (label) => _buildOptionTile(
              label,
              q['opt$label'] ?? "",
            ),
          )
          .toList(),
    );
  }

  Widget _buildTFUI(dynamic q) {
    return Column(
      children: [
        _buildOptionTile('A', 'TRUE'),
        _buildOptionTile('B', 'FALSE'),
      ],
    );
  }

  Widget _buildShortAnswerUI(int index) {
    _textControllers.putIfAbsent(
      index,
      () => TextEditingController(),
    );
    return TextField(
      controller: _textControllers[index],
      maxLines: 8,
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

  Widget _buildOptionTile(String label, String text) {
    if (text.isEmpty) return const SizedBox();
    bool isSelected =
        _selectedAnswers[_currentIndex] == label;
    return GestureDetector(
      onTap: () => setState(
        () => _selectedAnswers[_currentIndex] = label,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? emeraldGreen : surfaceDark,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? emeraldGreen
                : Colors.white.withOpacity(0.05),
          ),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected ? bgDark : emeraldGreen,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: isSelected ? bgDark : Colors.white,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigationTray() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 15, 24, 40),
      color: bgDark,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_currentIndex > 0)
            _circleNavBtn(
              Icons.arrow_back_ios_new_rounded,
              () => setState(() => _currentIndex--),
            )
          else
            const SizedBox(width: 50),

          SizedBox(
            width: 160,
            height: 55,
            child: ElevatedButton(
              onPressed: () =>
                  _currentIndex < _questions.length - 1
                  ? setState(() => _currentIndex++)
                  : _showFinalizeDialog(),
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
  }

  // --- HELPER WIDGETS ---

  Widget _circleNavBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50,
        width: 50,
        decoration: BoxDecoration(
          color: surfaceDark,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white10),
        ),
        child: Icon(icon, color: emeraldGreen, size: 18),
      ),
    );
  }

  PreferredSizeWidget _buildExamAppBar() {
    bool isLow = _secondsRemaining < 60;
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: bgDark,
      elevation: 0,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: isLow
                  ? criticalRed.withOpacity(0.1)
                  : emeraldGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isLow
                    ? criticalRed.withOpacity(0.3)
                    : emeraldGreen.withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 14,
                  color: isLow ? criticalRed : emeraldGreen,
                ),
                const SizedBox(width: 8),
                Text(
                  _formatTime(_secondsRemaining),
                  style: TextStyle(
                    color: isLow
                        ? criticalRed
                        : emeraldGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Text(
            "ERRORS: $_warningCount/2",
            style: TextStyle(
              color: _warningCount > 0
                  ? criticalRed
                  : Colors.white24,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(int s) =>
      "${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}";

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

  // --- DIALOGS ---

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
        "Protocol violation: Background switch detected. Remaining warnings: ${2 - _warningCount}",
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text("RESUME"),
        ),
      ],
    ),
  );

  void _showFinalizeDialog() => showDialog(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: surfaceDark,
      title: const Text("FINALIZE DATA?"),
      content: const Text(
        "Uplink responses to host node. This action is permanent.",
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text("REVISE"),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(c);
            _terminateExam("Manual Submission.");
          },
          child: const Text("CONFIRM"),
        ),
      ],
    ),
  );

  void _showSubmissionOverlay() {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      pageBuilder: (c, a1, a2) => Material(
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
                "ENCRYPTING & SYNCING...",
                style: TextStyle(
                  color: emeraldGreen,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFinalStatusDialog(bool success, String msg) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        backgroundColor: surfaceDark,
        title: Text(
          success ? "UPLINK SUCCESSFUL" : "UPLINK FAILURE",
          style: TextStyle(
            color: success ? emeraldGreen : criticalRed,
          ),
        ),
        content: Text(
          success
              ? "Data archived on host node."
              : "Link lost. Notify the teacher immediately.",
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(
              context,
            ).popUntil((r) => r.isFirst),
            child: const Text("EXIT TERMINAL"),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() => Scaffold(
    backgroundColor: bgDark,
    body: const Center(
      child: Text(
        "DATA NODE EMPTY",
        style: TextStyle(color: Colors.white24),
      ),
    ),
  );
}
