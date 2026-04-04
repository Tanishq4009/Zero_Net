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
  String _selectedCorrectOption =
      'A'; // 👈 Dynamic Correct Answer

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

  final Color primaryBlue = const Color(0xFF2D4990);
  final Color lightBlueBg = const Color(0xFFF0F4FF);

  @override
  void initState() {
    super.initState();
    _currentQuizId = widget.existingQuizId;
  }

  // --- Logic Functions ---

  Future<void> _onAddQuestionPressed() async {
    // Title check only for new quiz sessions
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

    // Create session if it doesn't exist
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
          : _selectedCorrectOption, // 👈 Uses Selection
    );

    await db.addQuestion(newQuestion);

    setState(() {
      _qController.clear();
      _aController.clear();
      _bController.clear();
      _cController.clear();
      _dController.clear();
      _questionCount++;
      _selectedCorrectOption =
          'A'; // Reset selection for next question
    });

    _showSnackBar("Question added successfully.");
  }

  void _onSaveQuizPressed() {
    if (_currentQuizId == null) {
      _showSnackBar(
        "Add at least one question before saving.",
      );
      return;
    }
    Navigator.pop(context); // Go back to Library/Details
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: primaryBlue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isMCQ = _selectedTypeIndex == 0;
    bool isTF = _selectedTypeIndex == 1;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionLabel('QUIZ TITLE'),
            const SizedBox(height: 8),
            _buildInputField(
              'e.g. Science Revision',
              controller: _titleController,
              enabled:
                  _currentQuizId ==
                  null, // Disable if editing/adding to existing
            ),
            const SizedBox(height: 24),

            _buildSectionLabel('QUESTION TYPE'),
            const SizedBox(height: 12),
            _buildTypeSegmentedControl(),
            const SizedBox(height: 24),

            // Question Input Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(10),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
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
                    'Enter question details...',
                    maxLines: 2,
                    controller: _qController,
                  ),
                  const SizedBox(height: 24),

                  if (!isTF && _selectedTypeIndex != 2)
                    _buildSectionLabel(
                      'OPTIONS (TAP LETTER TO SET CORRECT)',
                    ),
                  if (isTF)
                    _buildSectionLabel(
                      'SELECT CORRECT TRUTH VALUE',
                    ),
                  const SizedBox(height: 12),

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
                    const Text(
                      "Teachers can manually grade short answers.",
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _buildAddButton(),
            const SizedBox(height: 32),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  // --- UI Component Helpers ---

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leadingWidth: 70,
      leading: _buildNavButton(
        Icons.arrow_back,
        () => Navigator.pop(context),
      ),
      title: const Text(
        'Create Quiz',
        style: TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
    );
  }

  Widget _buildNavButton(
    IconData icon,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        decoration: BoxDecoration(
          color: lightBlueBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: IconButton(
          icon: Icon(icon, color: primaryBlue),
          onPressed: onTap,
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) => Text(
    label,
    style: const TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.bold,
      color: Colors.blueGrey,
      letterSpacing: 1.2,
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
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: enabled
            ? Colors.white
            : Colors.grey[100],
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Colors.grey.withAlpha(50),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: primaryBlue),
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
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => setState(
              () => _selectedCorrectOption = letter,
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isCorrect
                    ? const Color(0xFF4CAF50)
                    : const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                letter,
                style: TextStyle(
                  color: isCorrect
                      ? Colors.white
                      : const Color(0xFF4CAF50),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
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
    List<String> types = ['MCQ', 'True/False', 'Short'];
    return Row(
      children: List.generate(3, (i) {
        bool sel = _selectedTypeIndex == i;
        return Expanded(
          child: GestureDetector(
            onTap: () =>
                setState(() => _selectedTypeIndex = i),
            child: Container(
              margin: const EdgeInsets.symmetric(
                horizontal: 4,
              ),
              padding: const EdgeInsets.symmetric(
                vertical: 14,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: sel ? primaryBlue : lightBlueBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                types[i],
                style: TextStyle(
                  color: sel ? Colors.white : primaryBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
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
        horizontal: 12,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: lightBlueBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Question $_questionCount',
        style: TextStyle(
          color: primaryBlue,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildAddButton() {
    return OutlinedButton(
      onPressed: _onAddQuestionPressed,
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: primaryBlue.withAlpha(50)),
        minimumSize: const Size(double.infinity, 54),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add, color: primaryBlue),
          const SizedBox(width: 8),
          Text(
            'Add Question',
            style: TextStyle(
              color: primaryBlue,
              fontWeight: FontWeight.bold,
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
            "Save Quiz",
            primaryBlue,
            _onSaveQuizPressed,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildBottomBtn(
            "Host Now",
            const Color(0xFF4CAF50),
            () {},
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBtn(
    String title,
    Color color,
    VoidCallback onTap,
  ) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
