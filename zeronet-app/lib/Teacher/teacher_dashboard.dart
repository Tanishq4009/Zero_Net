import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zero_net_final/Teacher/create_quiz.dart';
import 'package:zero_net_final/Teacher/lesson_library.dart';
import 'package:zero_net_final/Teacher/quiz_library.dart';
import 'package:zero_net_final/Teacher/quiz_selection_screen.dart';
import 'package:zero_net_final/Teacher/settings.dart';
import 'package:zero_net_final/Teacher/sync_screen.dart';
import 'package:zero_net_final/Student/evaluation.dart';
import 'package:zero_net_final/content_database.dart';
import 'package:zero_net_final/result_database.dart';
import 'create_lesson.dart';

class TeacherDashboard extends StatelessWidget {
  const TeacherDashboard({super.key});

  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);

  // --- LOGIC: FETCH STATS, IDENTITY & PENDING RESULTS ---
  Future<Map<String, dynamic>> _getDashboardData() async {
    final db = ContentDatabase.instance;
    final resDb = ResultDatabase.instance;
    final prefs = await SharedPreferences.getInstance();

    String name =
        prefs.getString('user_name') ?? "Professor";

    // 1. Fetch Lesson Stats
    final allLessons = await db.getAllLessonsWithContent();
    int unsyncedCount = allLessons
        .where((item) => item['sync_status'] == 0)
        .length;

    // 2. Fetch Quiz Stats
    final database = await db.database;
    final quizData = await database.rawQuery(
      'SELECT COUNT(*) as count FROM Quizzes',
    );
    int quizCount = Sqflite.firstIntValue(quizData) ?? 0;

    // 3. Fetch Pending Evaluations
    final rDb = await resDb.database;
    final pendingData = await rDb.rawQuery(
      'SELECT COUNT(*) as count FROM student_results WHERE status = ?',
      ['Pending'],
    );
    int pendingCount =
        Sqflite.firstIntValue(pendingData) ?? 0;

    return {
      'name': name,
      'lessons': allLessons.length,
      'quizzes': quizCount,
      'unsynced': unsyncedCount,
      'pending_evals': pendingCount,
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _getDashboardData(),
      builder: (context, snapshot) {
        final data =
            snapshot.data ??
            {
              'name': "...",
              'lessons': 0,
              'quizzes': 0,
              'unsynced': 0,
              'pending_evals': 0,
            };

        final bool hasPendingSync =
            (data['unsynced'] ?? 0) > 0;
        final bool hasPendingEvals =
            (data['pending_evals'] ?? 0) > 0;
        final String teacherName = data['name'];

        return Scaffold(
          backgroundColor: bgDark,
          // FAB FOR QUICK HOSTING
          floatingActionButton: FloatingActionButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) => const QuizSelectionScreen(),
              ),
            ),
            backgroundColor: emeraldGreen,
            elevation: 8,
            shape: const CircleBorder(),
            child: Icon(
              Icons.sensors_rounded,
              color: bgDark,
              size: 30,
            ),
          ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerDocked,
          bottomNavigationBar: _buildBottomNav(context),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  _buildHeader(context, teacherName),

                  const SizedBox(height: 25),

                  // SYNC ALERT BANNER
                  if (hasPendingSync)
                    _buildActionBanner(
                      context,
                      data['unsynced']!,
                      "Sync Needed",
                      Colors.redAccent,
                      const SyncStatusScreen(),
                    ),

                  // UNGRADED ALERT BANNER
                  if (hasPendingEvals) ...[
                    const SizedBox(height: 12),
                    _buildActionBanner(
                      context,
                      data['pending_evals']!,
                      "Ungraded Submissions",
                      Colors.orangeAccent,
                      const EvaluationListScreen(
                        quizId: 0,
                        quizTitle: "All Submissions",
                      ),
                    ),
                  ],

                  const SizedBox(height: 25),

                  GridView.count(
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    childAspectRatio: 1.1,
                    children: [
                      _buildNavCard(
                        context,
                        Icons.edit_document,
                        'Create Lesson',
                        'PDF & Video',
                        Colors.blue,
                        const CreateLessonScreen(),
                      ),
                      _buildNavCard(
                        context,
                        Icons.quiz_outlined,
                        'Create Quiz',
                        'MCQ & TEXT',
                        emeraldGreen,
                        const CreateQuizScreen(),
                      ),

                      _buildNavCard(
                        context,
                        Icons.analytics_outlined,
                        'Evaluations',
                        '${data['pending_evals']} pending',
                        Colors.pinkAccent,
                        const EvaluationListScreen(
                          quizId: 0,
                          quizTitle: "All Submissions",
                        ),
                      ),

                      _buildNavCard(
                        context,
                        Icons.sensors,
                        'Host Quiz',
                        'Local Wi-Fi',
                        Colors.indigoAccent,
                        const QuizSelectionScreen(),
                      ),

                      _buildNavCard(
                        context,
                        Icons.library_books_outlined,
                        'Lessons',
                        '${data['lessons']} saved',
                        Colors.purpleAccent,
                        const LessonLibraryScreen(),
                      ),

                      _buildNavCard(
                        context,
                        Icons.assignment_turned_in_outlined,
                        'Quizzes',
                        '${data['quizzes']} saved',
                        Colors.orangeAccent,
                        const QuizLibraryScreen(),
                      ),
                    ],
                  ),

                  const SizedBox(
                    height: 50,
                  ), // Bottom padding for FAB clearance
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // --- UI WIDGETS ---

  Widget _buildHeader(BuildContext context, String name) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HOST TERMINAL ACTIVE',
                style: TextStyle(
                  color: emeraldGreen,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Welcome, $name',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (c) => const SettingsScreen(),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: surfaceDark,
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.settings_rounded,
              color: Colors.white60,
              size: 22,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionBanner(
    BuildContext context,
    int count,
    String label,
    Color color,
    Widget screen,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.notification_important_rounded,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '$count $label',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (c) => screen),
            ),
            child: Text(
              'RESOLVE',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavCard(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    Color accentColor,
    Widget screen,
  ) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (c) => screen),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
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
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: accentColor,
                size: 24,
              ),
            ),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                color: Colors.white38,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return BottomAppBar(
      height: 70,
      shape: const CircularNotchedRectangle(),
      notchMargin: 12,
      color: surfaceDark,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.grid_view_rounded, "Home", true),
          _navItemWithClick(
            context,
            Icons.sync_rounded,
            "Sync",
            const SyncStatusScreen(),
          ),
          const SizedBox(width: 40),
          _navItemWithClick(
            context,
            Icons.analytics_rounded,
            "Results",
            const EvaluationListScreen(
              quizId: 0,
              quizTitle: "All Submissions",
            ),
          ),
          _navItemWithClick(
            context,
            Icons.person_rounded,
            "Profile",
            const SettingsScreen(),
          ),
        ],
      ),
    );
  }

  Widget _navItemWithClick(
    BuildContext context,
    IconData icon,
    String label,
    Widget screen,
  ) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (c) => screen),
      ),
      child: _navItem(icon, label, false),
    );
  }

  Widget _navItem(
    IconData icon,
    String label,
    bool active,
  ) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        icon,
        color: active ? emeraldGreen : Colors.white24,
        size: 24,
      ),
      Text(
        label,
        style: TextStyle(
          fontSize: 10,
          color: active ? emeraldGreen : Colors.white24,
        ),
      ),
    ],
  );
}
