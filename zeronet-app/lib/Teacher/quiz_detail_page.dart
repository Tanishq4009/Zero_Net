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
  // MATRIX THEME PALETTE
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);
  final Color textSecondary = Colors.white60;

  // Database se questions fetch karne ka function (Logic Unchanged)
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

  Future<void> _deleteQuestion(int questionId) async {
    final db = await QuizDatabase.instance.database;
    await db.delete(
      'Questions',
      where: 'id = ?',
      whereArgs: [questionId],
    );

    final List<Map<String, dynamic>> remaining = await db
        .query(
          'Questions',
          where: 'quiz_id = ?',
          whereArgs: [widget.quizId],
        );

    if (remaining.isEmpty) {
      await db.delete(
        'Quizzes',
        where: 'id = ?',
        whereArgs: [widget.quizId],
      );
      if (!mounted) return;
      _showSnackBar("Quiz removed (Empty Archive).");
      Navigator.pop(context);
    } else {
      setState(() {});
      _showSnackBar("Question purged from database.");
    }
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
    return Scaffold(
      backgroundColor: bgDark,
      appBar: _buildAppBar(),
      body: FutureBuilder<List<QuizQuestion>>(
        future: _fetchQuestions(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(
                color: emeraldGreen,
              ),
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
                        "SYSTEM MODULE · ENCRYPTED",
                        style: TextStyle(
                          color: emeraldGreen.withOpacity(
                            0.7,
                          ),
                          fontSize: 11,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),

                      _buildStatsRow(questions.length),

                      const SizedBox(height: 35),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Question List",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            "${questions.length} entries",
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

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
                      const SizedBox(height: 120),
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
      title: Text(
        widget.title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 20,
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
          "Total Score",
        ),
        _buildStatItem("Active", "Status"),
      ],
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.28,
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.05),
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: emeraldGreen,
              shadows: [
                Shadow(
                  color: emeraldGreen.withOpacity(0.5),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: textSecondary,
              fontSize: 10,
              letterSpacing: 1,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(QuizQuestion q, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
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
                  "#$index",
                  style: TextStyle(
                    color: emeraldGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  q.text,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                    height: 1.4,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _deleteQuestion(q.id!),
                icon: const Icon(
                  Icons.delete_sweep_outlined,
                  color: Colors.redAccent,
                  size: 22,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _buildTypeTag("MCQ"),
              const SizedBox(width: 12),
              Text(
                "Standard Module · 10 points",
                style: TextStyle(
                  color: textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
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
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        type,
        style: TextStyle(
          color: emeraldGreen,
          fontSize: 10,
          fontWeight: FontWeight.w900,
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
        setState(() {});
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: Colors.transparent,
          border: Border.all(
            color: emeraldGreen.withOpacity(0.3),
            style: BorderStyle.solid,
          ),
          borderRadius: BorderRadius.circular(24),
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
              "INSERT NEW DATA",
              style: TextStyle(
                color: emeraldGreen,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActionButtons() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
      color: bgDark,
      child: Row(
        children: [
          _buildActionButton(
            Icons.remove_red_eye_outlined,
            "PREVIEW",
            surfaceDark,
            Colors.white,
            true,
          ),
          const SizedBox(width: 12),
          _buildActionButton(
            Icons.edit_note_rounded,
            "EDIT",
            emeraldGreen.withOpacity(0.1),
            emeraldGreen,
            false,
          ),
          const SizedBox(width: 12),
          _buildActionButton(
            Icons.sensors_rounded,
            "HOST",
            emeraldGreen,
            bgDark,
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
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: hasBorder
              ? Border.all(
                  color: Colors.white.withOpacity(0.1),
                )
              : null,
          boxShadow: bg == emeraldGreen
              ? [
                  BoxShadow(
                    color: emeraldGreen.withOpacity(0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: text, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: text,
                fontWeight: FontWeight.w900,
                fontSize: 12,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
