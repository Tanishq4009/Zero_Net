import 'package:flutter/material.dart';
import 'package:zero_net_final/Teacher/create_quiz.dart';
import 'package:zero_net_final/Teacher/question_class.dart';
import 'package:zero_net_final/quiz_database.dart';

class QuizDetailScreen extends StatefulWidget {
  final int quizId;
  final String title;

  const QuizDetailScreen({
    super.key,
    required this.quizId,
    required this.title,
  });

  @override
  State<QuizDetailScreen> createState() =>
      _QuizDetailScreenState();
}

class _QuizDetailScreenState
    extends State<QuizDetailScreen> {
  final Color primaryBlue = const Color(0xFF2D4990);
  final Color lightBlueBg = const Color(0xFFF0F4FF);

  // Database se questions fetch karne ka function
  Future<List<QuizQuestion>> _fetchQuestions() async {
    final db = await QuizDatabase.instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'Questions',
      where: 'quiz_id = ?',
      whereArgs: [widget.quizId],
    );
    return List.generate(
      maps.length,
      (i) => QuizQuestion.fromMap(maps[i]),
    );
  }

  // QuizDetailScreen ke andar is function ko replace karein
  Future<void> _deleteQuestion(int questionId) async {
    final db = await QuizDatabase.instance.database;

    // 1. Database se question delete karo
    await db.delete(
      'Questions',
      where: 'id = ?',
      whereArgs: [questionId],
    );

    print('--- DB: Question ID $questionId deleted ---');

    // 2. Check karo ki ab is Quiz mein kitne questions bache hain
    final List<Map<String, dynamic>> remaining = await db
        .query(
          'Questions',
          where: 'quiz_id = ?',
          whereArgs: [widget.quizId],
        );

    if (remaining.isEmpty) {
      // 3. Agar 0 questions hain, toh poora Quiz uda do
      await db.delete(
        'Quizzes',
        where: 'id = ?',
        whereArgs: [widget.quizId],
      );

      print(
        '--- DB: Quiz ID ${widget.quizId} removed (Empty Quiz) ---',
      );

      if (!mounted) return;

      // Professional feedback aur wapas Library par bhejna
      _showSnackBar(
        "The quiz was empty and has been removed from your library.",
      );
      Navigator.pop(context); // Library screen par wapas
    } else {
      // Agar abhi bhi questions hain, toh bas UI refresh karo
      setState(() {});
      _showSnackBar("Question removed successfully.");
    }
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
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: _buildAppBar(),
      body: FutureBuilder<List<QuizQuestion>>(
        future: _fetchQuestions(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }
          final questions = snapshot.data ?? [];

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 10),
                      Text(
                        "Science · MCQ",
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Stats Row (Questions Count, Marks, Hosted)
                      _buildStatsRow(questions.length),

                      const SizedBox(height: 30),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Questions",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            "${questions.length} questions",
                            style: const TextStyle(
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Questions List
                      ListView.builder(
                        shrinkWrap: true,
                        physics:
                            const NeverScrollableScrollPhysics(),
                        itemCount: questions.length,
                        itemBuilder: (context, index) {
                          return _buildQuestionCard(
                            questions[index],
                            index + 1,
                          );
                        },
                      ),

                      const SizedBox(height: 16),
                      _buildAddQuestionButton(),
                      const SizedBox(
                        height: 100,
                      ), // Space for bottom buttons
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottomSheet: _buildBottomActionButtons(),
    );
  }

  // --- UI Components ---

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leadingWidth: 70,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Container(
          decoration: BoxDecoration(
            color: lightBlueBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            icon: Icon(
              Icons.arrow_back,
              color: primaryBlue,
            ),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      title: Text(
        widget.title,
        style: const TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
    );
  }

  Widget _buildStatsRow(int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildStatItem(count.toString(), "Questions"),
        _buildStatItem(
          (count * 10).toString(),
          "Total Marks",
        ),
        _buildStatItem("3x", "Hosted"),
      ],
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.28,
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFFD4A056),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(QuizQuestion q, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: lightBlueBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "$index",
                  style: TextStyle(
                    color: primaryBlue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  q.text,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _deleteQuestion(q.id!),
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildTypeTag("MCQ"),
              const SizedBox(width: 12),
              Text(
                "4 options · 10 marks",
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTypeTag(String type) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: lightBlueBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        type,
        style: TextStyle(
          color: primaryBlue,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildAddQuestionButton() {
    return GestureDetector(
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => CreateQuizScreen(
              existingQuizId: widget.quizId,
            ),
          ),
        );
        setState(
          () {},
        ); // Wapas aane par list update ho jayegi
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Colors.white, // Thoda clean look ke liye
          border: Border.all(
            color: Colors.grey.withAlpha(50),
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.add_circle_outline,
              color: Colors.grey,
            ),
            SizedBox(width: 8),
            Text(
              "Add Question",
              style: TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActionButtons() {
    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: Row(
        children: [
          _buildActionButton(
            Icons.visibility_outlined,
            "Preview",
            Colors.white,
            Colors.black,
            true,
          ),
          const SizedBox(width: 12),
          _buildActionButton(
            Icons.edit_outlined,
            "Edit",
            const Color(0xFFD1E3F4),
            primaryBlue,
            false,
          ),
          const SizedBox(width: 12),
          _buildActionButton(
            Icons.sensors,
            "Host",
            const Color(0xFF1E293B),
            Colors.white,
            false,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    IconData icon,
    String label,
    Color bg,
    Color text,
    bool hasBorder,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: hasBorder
              ? Border.all(color: Colors.grey.withAlpha(50))
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: text, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: text,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
