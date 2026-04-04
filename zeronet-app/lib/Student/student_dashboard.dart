import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zero_net_final/Student/lesson_library.dart';
import 'package:zero_net_final/Student/my_progress.dart';
import 'package:zero_net_final/Student/quiz_screen.dart';
import 'package:zero_net_final/Student/sync_status.dart';
import 'package:zero_net_final/content_database.dart';
import 'package:zero_net_final/result_database.dart';

class StudentDashboard extends StatelessWidget {
  const StudentDashboard({super.key});

  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);
  final Color cyberBlue = const Color(0xFF38BDF8);

  // --- LOGIC: FETCH DATA ---
  Future<Map<String, dynamic>> _getDashboardData() async {
    final prefs = await SharedPreferences.getInstance();
    final contentDb = ContentDatabase.instance;
    final resultDb = ResultDatabase.instance;

    String name = prefs.getString('user_name') ?? "Recruit";
    String id = prefs.getString('user_id') ?? "";

    final lessons = await contentDb
        .getAllLessonsWithContent();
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
      'lessonCount': lessons.length,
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
          appBar: _buildAppBar(context, data['name']),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Performance HUD (Relevant Stats at a glance)
                _buildPerformanceHUD(data),

                const SizedBox(height: 25),

                // 2. Primary Mission (Join Quiz)
                _buildJoinQuizBanner(context),

                const SizedBox(height: 30),
                _buildSectionLabel("CORE OPERATIONS"),
                const SizedBox(height: 15),

                // 3. Grid with relevant labels
                GridView.count(
                  shrinkWrap: true,
                  physics:
                      const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.1,
                  children: [
                    _buildActionCard(
                      context,
                      const LessonLibrary(),
                      Icons.cloud_download_outlined,
                      'Knowledge Vault',
                      'Fetch Cloud Lessons',
                      cyberBlue,
                    ),
                    _buildActionCard(
                      context,
                      const MyProgressScreen(),
                      Icons.military_tech_outlined,
                      'Performance Log',
                      'View Graded Results',
                      emeraldGreen,
                    ),
                    _buildActionCard(
                      context,
                      const SyncStatusScreen(),
                      Icons.hub_outlined,
                      'Network Uplink',
                      'Check Connectivity',
                      Colors.orangeAccent,
                    ),
                    _buildActionCard(
                      context,
                      const MyProgressScreen(),
                      Icons.folder_zip_outlined,
                      'Offline Archive',
                      'Saved Study Nodes',
                      Colors.purpleAccent,
                    ),
                  ],
                ),

                const SizedBox(height: 25),
                _buildSystemStatus(),
              ],
            ),
          ),
          bottomNavigationBar: _buildBottomNav(context),
        );
      },
    );
  }

  // --- UI COMPONENTS ---

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    String name,
  ) {
    return AppBar(
      backgroundColor: bgDark,
      elevation: 0,
      title: Row(
        children: [
          CircleAvatar(
            backgroundColor: emeraldGreen.withOpacity(0.1),
            child: Icon(
              Icons.person_outline,
              color: emeraldGreen,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "NODE ID: ${name.toUpperCase()}",
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 1.5,
                  color: emeraldGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                "System Online",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          onPressed: () {},
          icon: const Icon(
            Icons.qr_code_scanner,
            color: Colors.white54,
          ),
        ),
        const SizedBox(width: 10),
      ],
    );
  }

  Widget _buildPerformanceHUD(Map<String, dynamic> data) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.05),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatColumn(
            "EFFICIENCY",
            "${data['efficiency']}%",
            emeraldGreen,
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.white10,
          ),
          _buildStatColumn(
            "NODES",
            "${data['lessonCount']}",
            cyberBlue,
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.white10,
          ),
          _buildStatColumn(
            "SESSIONS",
            "${data['quizCount']}",
            Colors.orangeAccent,
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(
    String label,
    String value,
    Color color,
  ) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: Colors.white38,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildJoinQuizBanner(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const JoinQuizScreen(),
        ),
      ),
      borderRadius: BorderRadius.circular(28),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2D4990), Color(0xFF1E293B)],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: Colors.white.withOpacity(0.1),
          ),
        ),
        child: Row(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 50,
                  height: 50,
                  child: CircularProgressIndicator(
                    value: 0.7,
                    color: emeraldGreen,
                    strokeWidth: 2,
                  ),
                ),
                const Icon(
                  Icons.wifi_tethering_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ],
            ),
            const SizedBox(width: 20),
            const Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    "ESTABLISH UPLINK",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    "Join teacher's active quiz session",
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white38,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCard(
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
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 28),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
        fontSize: 10,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildSystemStatus() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.02),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: emeraldGreen,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            "LOCAL ENCRYPTION: ACTIVE",
            style: TextStyle(
              color: Colors.white24,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          const Text(
            "v2.0.4",
            style: TextStyle(
              color: Colors.white10,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return BottomAppBar(
      color: surfaceDark,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navIcon(Icons.grid_view_rounded, true),
          _navIcon(
            Icons.book_outlined,
            false,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) => const LessonLibrary(),
              ),
            ),
          ),
          _navIcon(
            Icons.analytics_outlined,
            false,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) => const MyProgressScreen(),
              ),
            ),
          ),
          _navIcon(
            Icons.hub_outlined,
            false,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) => const SyncStatusScreen(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navIcon(
    IconData icon,
    bool active, {
    VoidCallback? onTap,
  }) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(
        icon,
        color: active ? emeraldGreen : Colors.white24,
        size: 26,
      ),
    );
  }
}
