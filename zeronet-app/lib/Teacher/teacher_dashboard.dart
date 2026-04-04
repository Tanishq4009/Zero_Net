import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Add this
import 'package:zero_net_final/Teacher/create_quiz.dart';
import 'package:zero_net_final/Teacher/lesson_library.dart';
import 'package:zero_net_final/Teacher/quiz_library.dart';
import 'package:zero_net_final/Teacher/quiz_selection_screen.dart';
import 'package:zero_net_final/Teacher/settings.dart';
import 'package:zero_net_final/Teacher/sync_screen.dart';
import 'package:zero_net_final/content_database.dart';
import 'create_lesson.dart';
import 'package:zero_net_final/Teacher/host_quiz.dart';

class TeacherDashboard extends StatelessWidget {
  const TeacherDashboard({super.key});

  // Theme Colors
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);

  // --- LOGIC: FETCH STATS & IDENTITY ---
  Future<Map<String, dynamic>> _getDashboardData() async {
    final db = ContentDatabase.instance;
    final prefs = await SharedPreferences.getInstance();

    // Fetch Name from Prefs
    String name =
        prefs.getString('user_name') ?? "Professor";

    // Fetch Lesson Stats
    final allLessons = await db.getAllLessonsWithContent();
    int unsyncedCount = allLessons
        .where((item) => item['sync_status'] == 0)
        .length;

    // Fetch Quiz Stats
    final database = await db.database;
    final quizData = await database.rawQuery(
      'SELECT COUNT(*) as count FROM Quizzes',
    );
    int quizCount = Sqflite.firstIntValue(quizData) ?? 0;

    return {
      'name': name,
      'lessons': allLessons.length,
      'quizzes': quizCount,
      'unsynced': unsyncedCount,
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
            };
        final bool hasPendingSync =
            (data['unsynced'] ?? 0) > 0;
        final String teacherName = data['name'];

        return Scaffold(
          backgroundColor: bgDark,
          floatingActionButton: FloatingActionButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) => const QuizLibraryScreen(),
              ),
            ),
            backgroundColor: emeraldGreen,
            elevation: 8,
            shape: const CircleBorder(),
            child: Icon(
              Icons.play_arrow_rounded,
              color: bgDark,
              size: 35,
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
                  // HEADER WITH WELCOME NAME
                  _buildHeader(
                    context,
                    hasPendingSync,
                    teacherName,
                  ),

                  const SizedBox(height: 25),
                  if (hasPendingSync)
                    _buildActionBanner(
                      context,
                      data['unsynced']!,
                    ),
                  const SizedBox(height: 25),

                  GridView.count(
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 15,
                    mainAxisSpacing: 15,
                    childAspectRatio: 1.2,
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
                        'MCQ & T/F',
                        emeraldGreen,
                        const CreateQuizScreen(),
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
                      _buildNavCard(
                        context,
                        Icons.sync_problem,
                        'Sync',
                        '${data['unsynced']} items',
                        hasPendingSync
                            ? Colors.redAccent
                            : Colors.teal,
                        const SyncStatusScreen(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  _QuickHostBanner(
                    emeraldGreen: emeraldGreen,
                    surfaceDark: surfaceDark,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // --- UI WIDGETS UPDATED ---

  Widget _buildHeader(
    BuildContext context,
    bool hasPendingSync,
    String name,
  ) {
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
                'Welcome, $name', // DYNAMIC NAME HERE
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
        Row(
          children: [
            _iconBadge(
              context,
              Icons.wifi_tethering,
              hasPendingSync ? Colors.orange : emeraldGreen,
              const SyncStatusScreen(),
              hasPendingSync,
            ),
            const SizedBox(width: 12),
            _iconBadge(
              context,
              Icons.settings_rounded,
              Colors.white60,
              const SettingsScreen(),
              false,
            ),
          ],
        ),
      ],
    );
  }

  // ... rest of the helper methods (ActionBanner, NavCard, BottomNav) remain same as your original ...
  // [Maixe snippet short rakhne ke liye unhe yahan repat nahi kar raha, par logic integrated hai]

  Widget _buildActionBanner(
    BuildContext context,
    int count,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.redAccent.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.redAccent.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.redAccent,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '$count items need syncing',
              style: const TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) => const SyncStatusScreen(),
              ),
            ),
            child: const Text(
              'SYNC',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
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
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: accentColor, size: 28),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                color: Colors.white38,
                fontSize: 11,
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
            Icons.book_rounded,
            "Library",
            const LessonLibraryScreen(),
          ),
          const SizedBox(width: 40),
          _navItemWithClick(
            context,
            Icons.assignment_rounded,
            "Quiz",
            const QuizLibraryScreen(),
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

  Widget _iconBadge(
    BuildContext context,
    IconData icon,
    Color color,
    Widget screen,
    bool showDot,
  ) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (c) => screen),
      ),
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: surfaceDark,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          if (showDot)
            Positioned(
              right: 2,
              top: 2,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                  border: Border.all(
                    width: 2,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickHostBanner extends StatelessWidget {
  final Color emeraldGreen;
  final Color surfaceDark;
  const _QuickHostBanner({
    required this.emeraldGreen,
    required this.surfaceDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            surfaceDark,
            const Color(0xFF1E293B).withOpacity(0.5),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: emeraldGreen.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: emeraldGreen.withOpacity(0.1),
            child: Icon(Icons.bolt, color: emeraldGreen),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Quick Host',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'Instant Wi-Fi quiz session',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) => const HostQuizScreen(
                  quizId: 0,
                  quizTitle: "Quick Session",
                ),
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: emeraldGreen,
              foregroundColor: const Color(0xFF0F172A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'GO',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
