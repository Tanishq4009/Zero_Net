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
  // Method to fetch all quizzes from DB
  Future<List<Map<String, dynamic>>> _getQuizzes() async {
    final db = await QuizDatabase.instance.database;
    // Hum Quizzes ke saath Questions ka count bhi nikal rahe hain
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
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 70,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back,
                color: Color(0xFF2D4990),
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const Text(
          'Quiz Library',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.add,
                  color: Color(0xFF2D4990),
                ),
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          const CreateQuizScreen(),
                    ), // ID empty rahega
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
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.quiz_outlined,
                    size: 80,
                    color: Colors.grey.withAlpha(100),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "No quizzes available yet.",
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            );
          }

          final quizzes = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(20),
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
                      '${quiz['subject'] ?? 'General'} · Hosted 0 times',
                  questions: '${quiz['q_count']} Qs',
                  badgeColor: const Color(0xFFE8EAF6),
                  textColor: const Color(0xFF3F51B5),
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
  final Color badgeColor, textColor;

  const _QuizListItem({
    required this.title,
    required this.subtitle,
    required this.questions,
    required this.badgeColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(
              10,
            ), // Increased alpha slightly for visibility
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Colors.grey,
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
              color: badgeColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              questions,
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
