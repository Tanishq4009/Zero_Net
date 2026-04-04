import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:zero_net_final/Teacher/create_quiz.dart';
import 'package:zero_net_final/Teacher/host_quiz.dart';
import 'package:zero_net_final/Teacher/lesson_library.dart';
import 'package:zero_net_final/Teacher/quiz_library.dart';
import 'package:zero_net_final/Teacher/quiz_selection_screen.dart';
import 'package:zero_net_final/Teacher/settings.dart';
import 'package:zero_net_final/Teacher/sync_screen.dart';
import 'package:zero_net_final/content_database.dart';
import 'create_lesson.dart';

class TeacherDashboard extends StatelessWidget {
  const TeacherDashboard({super.key});

  Future<Map<String, int>> _getStats() async {
    final db = ContentDatabase.instance;
    final allLessons = await db.getAllLessonsWithContent();
    int unsyncedCount = allLessons
        .where((item) => item['sync_status'] == 0)
        .length;

    final database = await db.database;
    final quizData = await database.rawQuery(
      'SELECT COUNT(*) as count FROM Quizzes',
    );
    int quizCount = Sqflite.firstIntValue(quizData) ?? 0;

    return {
      'lessons': allLessons.length,
      'quizzes': quizCount,
      'unsynced': unsyncedCount,
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, int>>(
      future: _getStats(),
      builder: (context, snapshot) {
        final stats =
            snapshot.data ??
            {'lessons': 0, 'quizzes': 0, 'unsynced': 0};
        final bool hasPendingSync = stats['unsynced']! > 0;

        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FD),
          floatingActionButton: FloatingActionButton(
            // Yahan se Quiz Library bhejna better hai, taaki user quiz select kare
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) => const QuizLibraryScreen(),
              ),
            ),
            backgroundColor: const Color(0xFF2D4990),
            elevation: 4,
            shape: const CircleBorder(),
            child: const Icon(
              Icons.play_arrow,
              color: Colors.white,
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
                  _buildHeader(context, hasPendingSync),
                  const SizedBox(height: 20),
                  if (hasPendingSync)
                    _buildActionBanner(
                      context,
                      stats['unsynced']!,
                    ),
                  const SizedBox(height: 25),
                  GridView.count(
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.3,
                    children: [
                      _buildNavCard(
                        context,
                        Icons.insert_drive_file_outlined,
                        'Create Lesson',
                        'PDF, video & notes',
                        Colors.blue,
                        const CreateLessonScreen(),
                      ),
                      _buildNavCard(
                        context,
                        Icons.help_outline,
                        'Create Quiz',
                        'MCQ, T/F & more',
                        Colors.green,
                        const CreateQuizScreen(),
                      ),
                      _buildNavCard(
                        context,
                        Icons.sensors,
                        'Host Quiz',
                        'Local Wi-Fi',
                        Colors.indigo,
                        // Quick Host ke liye 0/Default Quiz pass kar raha hoon
                        const QuizSelectionScreen()
                      ),
                      _buildNavCard(
                        context,
                        Icons.format_list_bulleted_rounded,
                        'Lessons',
                        '${stats['lessons']} saved',
                        Colors.purple,
                        const LessonLibraryScreen(),
                      ),
                      _buildNavCard(
                        context,
                        Icons.assignment_outlined,
                        'Quizzes',
                        '${stats['quizzes']} saved',
                        Colors.orange,
                        const QuizLibraryScreen(),
                      ),
                      _buildNavCard(
                        context,
                        Icons.sync,
                        'Sync',
                        '${stats['unsynced']} items',
                        hasPendingSync
                            ? Colors.redAccent
                            : Colors.teal,
                        const SyncStatusScreen(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  _QuickHostBanner(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // --- UI WIDGETS ---

  Widget _buildHeader(
    BuildContext context,
    bool hasPendingSync,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TEACHER',
              style: TextStyle(
                color: Color(0xFF2D4990),
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'Dashboard',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Row(
          children: [
            _iconBadge(
              context,
              Icons.wifi,
              hasPendingSync ? Colors.orange : Colors.green,
              const SyncStatusScreen(),
              hasPendingSync,
            ),
            const SizedBox(width: 12),
            _iconBadge(
              context,
              Icons.settings_outlined,
              Colors.grey,
              const SettingsScreen(),
              false,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionBanner(
    BuildContext context,
    int count,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: Colors.redAccent.withAlpha(20),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.redAccent.withAlpha(60),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.redAccent,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Action Required: $count items unsynced',
              style: const TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w600,
                fontSize: 13,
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
              'SYNC NOW',
              style: TextStyle(
                color: Colors.redAccent,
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
    Color color,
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
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(15),
              blurRadius: 10,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withAlpha(20),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const Spacer(),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            Text(
              subtitle,
              style: const TextStyle(
                color: Colors.grey,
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
      shape: const CircularNotchedRectangle(),
      notchMargin: 10,
      color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(Icons.grid_view_rounded, "Home", true),
          _navItemWithClick(
            context,
            Icons.book_outlined,
            "Lessons",
            const LessonLibraryScreen(),
          ),
          const SizedBox(width: 40),
          _navItemWithClick(
            context,
            Icons.assignment_outlined,
            "Quizzes",
            const QuizLibraryScreen(),
          ),
          _navItemWithClick(
            context,
            Icons.person_outline,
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
        color: active
            ? const Color(0xFF2D4990)
            : Colors.grey.shade400,
        size: 22,
      ),
      const SizedBox(height: 4),
      Text(
        label,
        style: TextStyle(
          fontSize: 10,
          color: active
              ? const Color(0xFF2D4990)
              : Colors.grey.shade400,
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
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                ),
              ],
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          if (showDot)
            Positioned(
              right: 2,
              top: 2,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickHostBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Colors.white10,
            child: Icon(Icons.bolt, color: Colors.blue),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quick Host',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Start a quiz session now',
                  style: TextStyle(
                    color: Colors.white70,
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
                  quizTitle: "Quick Host",
                ),
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Go',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
