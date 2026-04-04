import 'package:flutter/material.dart';
import 'package:zero_net_final/Teacher/question_class.dart';
import 'package:zero_net_final/quiz_database.dart';

class CreateQuizScreen extends StatefulWidget {
  final int? existingQuizId;
  const CreateQuizScreen({super.key, this.existingQuizId});

  @override
  State<CreateQuizScreen> createState() =>
      _CreateQuizScreenState();
}

class _CreateQuizScreenState
    extends State<CreateQuizScreen> {
  int? _currentQuizId;
  int _selectedTypeIndex =
      0; // 0: MCQ, 1: T/F, 2: Short Answer
  int _questionCount = 1;
  String _selectedCorrectOption = 'A';

  final TextEditingController _titleController =
      TextEditingController();
  final TextEditingController _qController =
      TextEditingController();
  final TextEditingController _aController =
      TextEditingController();
  final TextEditingController _bController =
      TextEditingController();
  final TextEditingController _cController =
      TextEditingController();
  final TextEditingController _dController =
      TextEditingController();

  // MATRIX THEME PALETTE
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);
  final Color textSecondary = Colors.white38;

  @override
  void initState() {
    super.initState();
    _currentQuizId = widget.existingQuizId;
  }

  // --- Logic Functions (UNCHANGED) ---

  Future<void> _onAddQuestionPressed() async {
    if (_currentQuizId == null &&
        _titleController.text.trim().isEmpty) {
      _showSnackBar("Please provide a Quiz Title first.");
      return;
    }
    if (_qController.text.trim().isEmpty) {
      _showSnackBar("Question text is required.");
      return;
    }

    final db = QuizDatabase.instance;
    _currentQuizId ??= await db.insertQuiz(
      _titleController.text,
      "General",
    );

    QuizQuestion newQuestion = QuizQuestion(
      quizId: _currentQuizId!,
      text: _qController.text,
      optA: _selectedTypeIndex == 2
          ? ""
          : _aController.text,
      optB: _selectedTypeIndex == 2
          ? ""
          : _bController.text,
      optC: _selectedTypeIndex == 0
          ? _cController.text
          : "",
      optD: _selectedTypeIndex == 0
          ? _dController.text
          : "",
      correct: _selectedTypeIndex == 2
          ? "TEXT"
          : _selectedCorrectOption,
    );

    await db.addQuestion(newQuestion);

    setState(() {
      _qController.clear();
      _aController.clear();
      _bController.clear();
      _cController.clear();
      _dController.clear();
      _questionCount++;
      _selectedCorrectOption = 'A';
    });

    _showSnackBar("Question added to terminal.");
  }

  void _onSaveQuizPressed() {
    if (_currentQuizId == null) {
      _showSnackBar(
        "Add at least one question before saving.",
      );
      return;
    }
    Navigator.pop(context);
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: emeraldGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isMCQ = _selectedTypeIndex == 0;
    bool isTF = _selectedTypeIndex == 1;

    return Scaffold(
      backgroundColor: bgDark,
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionLabel('QUIZ MODULE TITLE'),
            const SizedBox(height: 10),
            _buildInputField(
              'e.g. Science Revision v1.0',
              controller: _titleController,
              enabled: _currentQuizId == null,
            ),
            const SizedBox(height: 30),

            _buildSectionLabel('SELECT PROTOCOL TYPE'),
            const SizedBox(height: 15),
            _buildTypeSegmentedControl(),
            const SizedBox(height: 30),

            // Question Input Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: surfaceDark,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: Colors.white.withOpacity(0.05),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  _buildQuestionBadge(),
                  const SizedBox(height: 20),
                  _buildInputField(
                    'Define the system query...',
                    maxLines: 2,
                    controller: _qController,
                  ),
                  const SizedBox(height: 30),

                  if (_selectedTypeIndex != 2)
                    _buildSectionLabel(
                      isTF
                          ? 'SET TRUTH VALUE'
                          : 'OPTIONS (SELECT CORRECT)',
                    ),
                  const SizedBox(height: 15),

                  if (_selectedTypeIndex != 2) ...[
                    _buildOptionField(
                      'A',
                      isTF ? 'True' : 'Option A',
                      _aController,
                    ),
                    _buildOptionField(
                      'B',
                      isTF ? 'False' : 'Option B',
                      _bController,
                    ),
                    if (isMCQ) ...[
                      _buildOptionField(
                        'C',
                        'Option C',
                        _cController,
                      ),
                      _buildOptionField(
                        'D',
                        'Option D',
                        _dController,
                      ),
                    ],
                  ],
                  if (_selectedTypeIndex == 2)
                    Text(
                      "Note: Short answers require manual validation by the instructor.",
                      style: TextStyle(
                        color: emeraldGreen.withOpacity(
                          0.5,
                        ),
                        fontSize: 12,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            _buildAddButton(),
            const SizedBox(height: 40),
            _buildActionButtons(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // --- UI Component Helpers ---

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: bgDark,
      elevation: 0,
      leadingWidth: 70,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          decoration: BoxDecoration(
            color: surfaceDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: emeraldGreen.withOpacity(0.2),
            ),
          ),
          child: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: emeraldGreen,
              size: 18,
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      title: const Text(
        'Initialize Quiz',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 20,
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) => Text(
    label,
    style: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w900,
      color: emeraldGreen.withOpacity(0.7),
      letterSpacing: 1.5,
    ),
  );

  Widget _buildInputField(
    String hint, {
    int maxLines = 1,
    TextEditingController? controller,
    bool enabled = true,
  }) {
    return TextField(
      maxLines: maxLines,
      controller: controller,
      enabled: enabled,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white24),
        filled: true,
        fillColor: enabled
            ? Colors.black.withOpacity(0.2)
            : Colors.black12,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Colors.white.withOpacity(0.05),
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: emeraldGreen,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  Widget _buildOptionField(
    String letter,
    String hint,
    TextEditingController controller,
  ) {
    bool isCorrect = _selectedCorrectOption == letter;
    return Padding(
      padding: const EdgeInsets.only(bottom: 15.0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => setState(
              () => _selectedCorrectOption = letter,
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isCorrect
                    ? emeraldGreen
                    : Colors.black26,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isCorrect
                      ? emeraldGreen
                      : Colors.white10,
                ),
                boxShadow: isCorrect
                    ? [
                        BoxShadow(
                          color: emeraldGreen.withOpacity(
                            0.3,
                          ),
                          blurRadius: 10,
                        ),
                      ]
                    : null,
              ),
              child: Text(
                letter,
                style: TextStyle(
                  color: isCorrect
                      ? bgDark
                      : Colors.white60,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: _buildInputField(
              hint,
              controller: controller,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeSegmentedControl() {
    List<String> types = ['MCQ', 'TRUE/FALSE', 'SHORT'];
    return Row(
      children: List.generate(3, (i) {
        bool sel = _selectedTypeIndex == i;
        return Expanded(
          child: GestureDetector(
            onTap: () =>
                setState(() => _selectedTypeIndex = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(
                horizontal: 4,
              ),
              padding: const EdgeInsets.symmetric(
                vertical: 14,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: sel ? emeraldGreen : surfaceDark,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: sel
                      ? emeraldGreen
                      : Colors.white.withOpacity(0.05),
                ),
              ),
              child: Text(
                types[i],
                style: TextStyle(
                  color: sel ? bgDark : Colors.white60,
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildQuestionBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: emeraldGreen.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: emeraldGreen.withOpacity(0.2),
        ),
      ),
      child: Text(
        'ENTRY #$_questionCount',
        style: TextStyle(
          color: emeraldGreen,
          fontWeight: FontWeight.w900,
          fontSize: 11,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _buildAddButton() {
    return OutlinedButton(
      onPressed: _onAddQuestionPressed,
      style: OutlinedButton.styleFrom(
        side: BorderSide(
          color: emeraldGreen.withOpacity(0.3),
        ),
        minimumSize: const Size(double.infinity, 58),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_circle_outline_rounded,
            color: emeraldGreen,
          ),
          const SizedBox(width: 10),
          Text(
            'INSERT QUESTION',
            style: TextStyle(
              color: emeraldGreen,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: _buildBottomBtn(
            "SAVE MODULE",
            bgDark,
            _onSaveQuizPressed,
            isBorder: true,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildBottomBtn(
            "HOST NOW",
            emeraldGreen,
            () {},
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBtn(
    String title,
    Color color,
    VoidCallback onTap, {
    bool isBorder = false,
  }) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: color == emeraldGreen
            ? bgDark
            : Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 18),
        elevation: color == emeraldGreen ? 8 : 0,
        shadowColor: emeraldGreen.withOpacity(0.4),
        // FIX: Duplicate shape aur brackets error yahan the
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: isBorder
              ? BorderSide(
                  color: Colors.white.withOpacity(0.1),
                )
              : BorderSide.none,
        ),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w900,
          letterSpacing: 1,
          fontSize: 13,
        ),
      ),
    );
  }
}
