import 'package:flutter/material.dart';
import 'package:zero_net_final/Teacher/create_quiz.dart';
import 'package:zero_net_final/Teacher/quiz_detail_page.dart';
import 'package:zero_net_final/quiz_database.dart';

class QuizLibraryScreen extends StatefulWidget {
  const QuizLibraryScreen({super.key});

  @override
  State<QuizLibraryScreen> createState() =>
      _QuizLibraryScreenState();
}

class _QuizLibraryScreenState
    extends State<QuizLibraryScreen> {
  // Theme Colors
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);

  Future<List<Map<String, dynamic>>> _getQuizzes() async {
    final db = await QuizDatabase.instance.database;
    return await db.rawQuery('''
      SELECT Quizzes.*, COUNT(Questions.id) as q_count 
      FROM Quizzes 
      LEFT JOIN Questions ON Quizzes.id = Questions.quiz_id 
      GROUP BY Quizzes.id
    ''');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: bgDark,
        elevation: 0,
        scrolledUnderElevation: 0,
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
          'Quiz Library',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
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
                  Icons.add_rounded,
                  color: emeraldGreen,
                  size: 24,
                ),
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          const CreateQuizScreen(),
                    ),
                  );
                  setState(() {});
                },
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _getQuizzes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(
                color: emeraldGreen,
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 80,
                    color: Colors.white.withOpacity(0.1),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "Database Empty\nNo quizzes available yet.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white38,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }

          final quizzes = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
            itemCount: quizzes.length,
            itemBuilder: (context, index) {
              final quiz = quizzes[index];
              return GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          QuizDetailScreen(
                            quizId: quiz['id'],
                            title: quiz['title'],
                          ),
                    ),
                  );
                },
                child: _QuizListItem(
                  title: quiz['title'] ?? 'Untitled Quiz',
                  subtitle:
                      '${quiz['subject'] ?? 'General'} · Secure Module',
                  questions: '${quiz['q_count']} Qs',
                  surfaceColor: surfaceDark,
                  accentColor: emeraldGreen,
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _QuizListItem extends StatelessWidget {
  final String title, subtitle, questions;
  final Color surfaceColor, accentColor;

  const _QuizListItem({
    required this.title,
    required this.subtitle,
    required this.questions,
    required this.surfaceColor,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Icon/Badge Style
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.assignment_outlined,
              color: accentColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.white38,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: accentColor.withOpacity(0.2),
              ),
            ),
            child: Text(
              questions,
              style: TextStyle(
                color: accentColor,
                fontWeight: FontWeight.w900,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
