import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Add this
import 'package:zero_net_final/Student/lesson_library.dart';
import 'package:zero_net_final/Student/my_progress.dart';
import 'package:zero_net_final/Student/quiz_screen.dart';
import 'package:zero_net_final/Student/sync_status.dart';
import 'package:zero_net_final/content_database.dart';
import 'package:zero_net_final/result_database.dart';

class StudentDashboard extends StatelessWidget {
  const StudentDashboard({super.key});

  // MATRIX THEME PALETTE
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);

  // --- LOGIC: FETCH STUDENT STATS & IDENTITY ---
  Future<Map<String, dynamic>> _getDashboardData() async {
    final prefs = await SharedPreferences.getInstance();
    final contentDb = ContentDatabase.instance;
    final resultDb = ResultDatabase.instance;

    // 1. Fetch Identity
    String name = prefs.getString('user_name') ?? "Student";
    String id = prefs.getString('user_id') ?? "";

    // 2. Fetch Lesson Count
    final lessons = await contentDb
        .getAllLessonsWithContent();
    int lessonCount = lessons.length;

    // 3. Fetch Quiz Stats (Efficiency)
    final results = await resultDb.getPublishedResults(id);
    double efficiency = 0;
    if (results.isNotEmpty) {
      int totalScored = results.fold(
        0,
        (sum, item) => sum + (item['total_marks'] as int),
      );
      int totalPossible = results.fold(
        0,
        (sum, item) => sum + (item['max_marks'] as int),
      );
      efficiency = totalPossible == 0
          ? 0
          : (totalScored / totalPossible) * 100;
    }

    return {
      'name': name,
      'lessonCount': lessonCount,
      'efficiency': efficiency.toStringAsFixed(0),
      'quizCount': results.length,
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
              'name': '...',
              'lessonCount': 0,
              'efficiency': '0',
              'quizCount': 0,
            };

        return Scaffold(
          backgroundColor: bgDark,
          appBar: _buildAppBar(data['name']),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Join Quiz Banner
                _buildJoinQuizBanner(context),
                const SizedBox(height: 30),

                _buildSectionLabel("SYSTEM MODULES"),
                const SizedBox(height: 15),

                // 2. Dashboard Grid (Terminal Nodes)
                GridView.count(
                  shrinkWrap: true,
                  physics:
                      const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.1,
                  children: [
                    _buildClickableCard(
                      context,
                      const LessonLibrary(),
                      Icons.terminal_rounded,
                      'View Lessons',
                      '${data['lessonCount']} nodes available',
                      Colors.blueAccent,
                    ),
                    _buildClickableCard(
                      context,
                      const MyProgressScreen(),
                      Icons.analytics_outlined,
                      'My Progress',
                      '${data['efficiency']}% efficiency',
                      emeraldGreen,
                    ),
                    _buildClickableCard(
                      context,
                      const SyncStatusScreen(),
                      Icons.sync_alt_rounded,
                      'Sync Status',
                      'Link secure ✓',
                      const Color(0xFFF59E0B),
                    ),
                    _buildClickableCard(
                      context,
                      const LessonLibrary(), // Placeholder for Settings
                      Icons.settings_suggest_rounded,
                      'Settings',
                      'System prefs',
                      Colors.blueGrey,
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                _buildSecurityNotice(),
              ],
            ),
          ),
          bottomNavigationBar: _buildBottomNav(),
        );
      },
    );
  }

  // --- UI COMPONENTS ---

  PreferredSizeWidget _buildAppBar(String name) {
    return AppBar(
      backgroundColor: bgDark,
      elevation: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "STUDENT TERMINAL ACTIVE",
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 2,
              color: emeraldGreen,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            "Welcome, $name", // DYNAMIC NAME
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
      actions: [
        _buildCircleAction(
          Icons.wifi_tethering_rounded,
          emeraldGreen,
        ),
        const SizedBox(width: 12),
        _buildCircleAction(
          Icons.notifications_none_rounded,
          Colors.white38,
        ),
        const SizedBox(width: 20),
      ],
    );
  }

  Widget _buildCircleAction(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.1)),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  Widget _buildJoinQuizBanner(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2D4990), Color(0xFF1E293B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2D4990).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    const JoinQuizScreen(),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.1),
                    ),
                  ),
                  child: const Icon(
                    Icons.bolt_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 20),
                const Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        "JOIN LIVE QUIZ",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      Text(
                        "Establish uplink to teacher's node",
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white38,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClickableCard(
    BuildContext context,
    Widget screen,
    IconData icon,
    String title,
    String subtitle,
    Color color,
  ) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => screen),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: surfaceDark,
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        color: emeraldGreen.withOpacity(0.7),
        fontSize: 11,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildSecurityNotice() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.05),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.security_rounded,
            color: emeraldGreen.withOpacity(0.5),
            size: 18,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              "ZeroNet Encryption Active. Local node is secure.",
              style: TextStyle(
                color: Colors.white24,
                fontSize: 11,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Colors.white.withOpacity(0.05),
            width: 1,
          ),
        ),
      ),
      child: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: bgDark,
        selectedItemColor: emeraldGreen,
        unselectedItemColor: Colors.white24,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        elevation: 0,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Terminal',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.book_rounded),
            label: 'Library',
          ),
          BottomNavigationBarItem(
            icon: Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: emeraldGreen,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.bolt_rounded,
                color: bgDark,
                size: 20,
              ),
            ),
            label: '',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.analytics_rounded),
            label: 'Stats',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.account_circle_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
