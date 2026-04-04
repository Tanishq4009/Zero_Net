import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:screen_protector/screen_protector.dart';
import 'dart:async';

class StudentExamScreen extends StatefulWidget {
  final Map<String, dynamic> quizData;
  const StudentExamScreen({
    super.key,
    required this.quizData,
  });

  @override
  State<StudentExamScreen> createState() =>
      _StudentExamScreenState();
}

class _StudentExamScreenState
    extends State<StudentExamScreen>
    with WidgetsBindingObserver {
  // Logic & State Variables
  int _currentIndex = 0;
  int _warningCount = 0;
  bool _isExamOver = false;
  late List<dynamic> _questions;

  // Timer State
  late Timer _timer;
  late int _secondsRemaining;

  // Answer Storage
  final Map<int, String> _selectedAnswers =
      {}; // For MCQ and TF
  final Map<int, TextEditingController> _textControllers =
      {}; // For Short Answer

  // Theme Colors
  final Color primaryBlue = const Color(0xFF2D4990);
  final Color scaffoldBg = const Color(0xFFF8F9FD);

  @override
  void initState() {
    super.initState();
    _questions = widget.quizData['questions'] ?? [];

    // Set duration from JSON or default to 10 mins
    int durationMinutes =
        widget.quizData['duration_minutes'] ?? 10;
    _secondsRemaining = durationMinutes * 60;

    WidgetsBinding.instance.addObserver(this);
    _setupSecurity();
    _startTimer();
  }

  // --- SECURITY SETUP ---
  Future<void> _setupSecurity() async {
    await ScreenProtector.preventScreenshotOn();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );
  }

  // --- TIMER LOGIC ---
  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (
      timer,
    ) {
      if (_secondsRemaining > 0) {
        if (mounted) setState(() => _secondsRemaining--);
      } else {
        _timer.cancel();
        _onTimeUp();
      }
    });
  }

  void _onTimeUp() {
    if (_isExamOver) return;
    _terminateExam(
      "TIME'S UP! Your responses have been submitted.",
    );
  }

  String _formatTime(int seconds) {
    int mins = seconds ~/ 60;
    int secs = seconds % 60;
    return "${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}";
  }

  @override
  void dispose() {
    _timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    ScreenProtector.preventScreenshotOff();
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
    );
    _textControllers.values.forEach((c) => c.dispose());
    super.dispose();
  }

  // --- ANTI-CHEAT DETECTOR ---
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _handleWarning();
    }
  }

  void _handleWarning() {
    if (_isExamOver) return;
    setState(() => _warningCount++);
    if (_warningCount >= 3) {
      _terminateExam(
        "EXAM FAILED: Multiple tab switches detected.",
      );
    } else {
      _showWarningDialog();
    }
  }

  // --- MAIN UI BUILDER ---
  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) {
      return const Scaffold(
        body: Center(child: Text("Empty Quiz Data")),
      );
    }

    final currentQ = _questions[_currentIndex];

    // Type Detection Logic
    bool isShortAnswer =
        currentQ['optA'] == "" || currentQ['optA'] == null;
    bool isTF =
        (currentQ['optC'] == "" ||
            currentQ['optC'] == null) &&
        !isShortAnswer;

    return WillPopScope(
      onWillPop: () async => false, // Disable back button
      child: Scaffold(
        backgroundColor: scaffoldBg,
        appBar: _buildAppBar(),
        body: Column(
          children: [
            LinearProgressIndicator(
              value:
                  (_currentIndex + 1) / _questions.length,
              backgroundColor: Colors.grey.shade200,
              color: primaryBlue,
              minHeight: 6,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    _buildQuestionHeader(),
                    const SizedBox(height: 12),
                    Text(
                      currentQ['question_text'],
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1C1E),
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 35),

                    // Render Options based on Type
                    if (isShortAnswer)
                      _buildShortAnswerUI(_currentIndex)
                    else if (isTF)
                      _buildTFUI(currentQ)
                    else
                      _buildMCQUI(currentQ),
                  ],
                ),
              ),
            ),
            _buildBottomBar(),
          ],
        ),
      ),
    );
  }

  // --- SUB-WIDGETS ---

  PreferredSizeWidget _buildAppBar() {
    bool isLowTime = _secondsRemaining < 60;
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.quizData['title'],
            style: const TextStyle(
              color: Colors.black,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Row(
            children: [
              Icon(
                Icons.timer_outlined,
                size: 14,
                color: isLowTime ? Colors.red : Colors.grey,
              ),
              const SizedBox(width: 4),
              Text(
                "Time: ${_formatTime(_secondsRemaining)}",
                style: TextStyle(
                  color: isLowTime
                      ? Colors.red
                      : primaryBlue,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.symmetric(
            vertical: 10,
            horizontal: 15,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
          ),
          decoration: BoxDecoration(
            color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              "W: $_warningCount/2",
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          "QUESTION ${_currentIndex + 1} OF ${_questions.length}",
          style: TextStyle(
            color: primaryBlue,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
            fontSize: 12,
          ),
        ),
        const Icon(
          Icons.info_outline,
          size: 18,
          color: Colors.grey,
        ),
      ],
    );
  }

  // MCQ UI
  Widget _buildMCQUI(dynamic q) {
    return Column(
      children: ['A', 'B', 'C', 'D'].map((l) {
        String? text = q['opt$l'];
        if (text == null || text.isEmpty)
          return const SizedBox();
        return _optionCard(l, text);
      }).toList(),
    );
  }

  // True/False UI
  Widget _buildTFUI(dynamic q) {
    return Column(
      children: [
        _optionCard('A', 'True'),
        const SizedBox(height: 10),
        _optionCard('B', 'False'),
      ],
    );
  }

  // Short Answer UI
  Widget _buildShortAnswerUI(int index) {
    _textControllers.putIfAbsent(
      index,
      () => TextEditingController(),
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: TextField(
        controller: _textControllers[index],
        maxLines: 6,
        decoration: const InputDecoration(
          hintText: "Enter your answer here...",
          border: InputBorder.none,
        ),
      ),
    );
  }

  // Generic Option Card
  Widget _optionCard(String letter, String text) {
    bool isSelected =
        _selectedAnswers[_currentIndex] == letter;
    return GestureDetector(
      onTap: () => setState(
        () => _selectedAnswers[_currentIndex] = letter,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSelected ? primaryBlue : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? primaryBlue
                : Colors.transparent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withOpacity(0.2)
                    : const Color(0xFFF0F4FF),
                shape: BoxShape.circle,
              ),
              child: Text(
                letter,
                style: TextStyle(
                  color: isSelected
                      ? Colors.white
                      : primaryBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: isSelected
                      ? Colors.white
                      : Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_currentIndex > 0)
            TextButton.icon(
              onPressed: () =>
                  setState(() => _currentIndex--),
              icon: Icon(
                Icons.arrow_back_ios,
                size: 16,
                color: primaryBlue,
              ),
              label: Text(
                "PREVIOUS",
                style: TextStyle(
                  color: primaryBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          else
            const SizedBox(width: 100),

          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              padding: const EdgeInsets.symmetric(
                horizontal: 40,
                vertical: 15,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              elevation: 4,
            ),
            onPressed: () {
              if (_currentIndex < _questions.length - 1) {
                setState(() => _currentIndex++);
              } else {
                _showSubmitConfirm();
              }
            },
            child: Text(
              _currentIndex == _questions.length - 1
                  ? "FINISH EXAM"
                  : "NEXT",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- DIALOGS ---

  void _showWarningDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text("⚠️ SECURITY WARNING"),
        content: Text(
          "You attempted to leave the exam screen. \nWarning: $_warningCount/2. \nFinal attempt will auto-fail the exam.",
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(c),
            child: const Text("BACK TO EXAM"),
          ),
        ],
      ),
    );
  }

  void _terminateExam(String msg) {
    setState(() => _isExamOver = true);
    _timer.cancel();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text("EXAM OVER"),
        content: Text(msg),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(
              context,
            ).popUntil((route) => route.isFirst),
            child: const Text("EXIT TO HOME"),
          ),
        ],
      ),
    );
  }

  void _showSubmitConfirm() {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text("Submit Exam?"),
        content: const Text(
          "Once submitted, you cannot change your answers. Do you want to finish?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text("REVIEW"),
          ),
          ElevatedButton(
            onPressed: () => _terminateExam(
              "Success! Your exam has been submitted.",
            ),
            child: const Text("SUBMIT"),
          ),
        ],
      ),
    );
  }
}
