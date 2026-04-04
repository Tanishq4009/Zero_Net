import 'package:flutter/material.dart';
import 'package:zero_net_final/Student/lesson_library.dart';
import 'package:zero_net_final/Student/my_progress.dart';
import 'package:zero_net_final/Student/quiz_screen.dart';
import 'package:zero_net_final/Student/sync_status.dart';

class StudentDashboard extends StatelessWidget {
  const StudentDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Join Quiz Banner - Passing context here
            _buildJoinQuizBanner(context),
            const SizedBox(height: 25),

            // 2. Dashboard Grid
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.1,
              children: [
                _buildClickableCard(
                  context,
                  const LessonLibrary(),
                  Icons.menu_book_outlined,
                  'View Lessons',
                  '3 available',
                  Colors.deepPurpleAccent,
                ),
                _buildClickableCard(
                  context,
                  const MyProgressScreen(),
                  Icons.emoji_events_outlined,
                  'Progress',
                  '82% avg score',
                  Colors.orangeAccent,
                ),
                _buildClickableCard(
                  context,
                  const SyncStatusScreen(),
                  Icons.sync_rounded,
                  'Sync Status',
                  'All synced ✓',
                  Colors.tealAccent.shade700,
                ),
                _buildClickableCard(
                  context,
                  const LessonLibrary(), // Placeholder for Settings
                  Icons.settings_outlined,
                  'Settings',
                  'Profile & prefs',
                  Colors.blueGrey,
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // --- UI COMPONENTS ---

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "STUDENT",
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1.2,
              color: Colors.green.shade700,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Text(
            "My Classroom",
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1E293B),
            ),
          ),
        ],
      ),
      actions: [
        _buildCircleAction(
          Icons.wifi_rounded,
          Colors.green.shade50,
          Colors.green,
        ),
        const SizedBox(width: 10),
        _buildCircleAction(
          Icons.settings_outlined,
          Colors.grey.shade100,
          Colors.grey.shade600,
        ),
        const SizedBox(width: 20),
      ],
    );
  }

  Widget _buildCircleAction(
    IconData icon,
    Color bg,
    Color iconColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: iconColor, size: 22),
    );
  }

  // FIXED: Added BuildContext as parameter
  Widget _buildJoinQuizBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2D4990),
        borderRadius: BorderRadius.circular(24),
      ),
      child: InkWell(
        // Using InkWell for better feedback
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const JoinQuizScreen(),
            ),
          );
        },
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.bolt,
                color: Colors.white,
                size: 30,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Join Quiz",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    "Connect to teacher's session",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: Colors.white,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }

  // Optimized Helper for Grid Cards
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
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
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
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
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
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.white,
      selectedItemColor: Colors.green.shade600,
      unselectedItemColor: Colors.grey.shade400,
      showSelectedLabels: true,
      showUnselectedLabels: true,
      selectedFontSize: 11,
      unselectedFontSize: 11,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.grid_view_rounded),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.book_outlined),
          label: 'Lessons',
        ),
        BottomNavigationBarItem(
          icon: Padding(
            padding: EdgeInsets.only(top: 8),
            child: CircleAvatar(
              backgroundColor: Color(0xFF5BA463),
              child: Icon(Icons.bolt, color: Colors.white),
            ),
          ),
          label: '',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.bar_chart_rounded),
          label: 'Progress',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline_rounded),
          label: 'Profile',
        ),
      ],
    );
  }
}
