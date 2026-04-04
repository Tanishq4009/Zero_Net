import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zero_net_final/home_screen.dart'; // Welcome Screen
import 'package:zero_net_final/Student/student_dashboard.dart';
import 'package:zero_net_final/Student/lesson_library.dart';
import 'package:zero_net_final/Student/quiz_screen.dart'; // JoinQuizScreen
import 'package:zero_net_final/Student/my_progress.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() =>
      _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);
  final Color criticalRed = const Color(0xFFEF4444);

  String userName = "Loading...";
  String userId = "---";
  String userRole = "---";
  bool _isSecureMode = true;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      userName =
          prefs.getString('user_name') ??
          "Unknown Identity";
      userId = prefs.getString('user_id') ?? "NO_ID";
      userRole = prefs.getString('user_role') ?? "UNKNOWN";
    });
  }

  Future<void> _factoryReset() async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: criticalRed.withOpacity(0.5),
          ),
        ),
        title: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: criticalRed,
            ),
            const SizedBox(width: 10),
            const Text(
              "CONFIRM PURGE",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        content: const Text(
          "This will erase your local identity and disconnect you from the current node. Are you sure?",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text(
              "CANCEL",
              style: TextStyle(color: Colors.white38),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: criticalRed,
              foregroundColor: bgDark,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: const Text(
              "PURGE DATA",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => const WelcomeScreen(),
        ),
        (Route<dynamic> route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: bgDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          "System Preferences",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. PROFILE SECTION
            _buildSectionLabel("ACTIVE IDENTITY"),
            const SizedBox(height: 15),
            _buildProfileCard(),

            const SizedBox(height: 40),

            // 2. SYSTEM TOGGLES
            _buildSectionLabel("TERMINAL CONFIGURATION"),
            const SizedBox(height: 15),
            Container(
              decoration: BoxDecoration(
                color: surfaceDark,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withOpacity(0.05),
                ),
              ),
              child: Column(
                children: [
                  _buildSettingTile(
                    Icons.security_rounded,
                    "Secure Uplink Mode",
                    "Enforces encryption on local network",
                    trailing: Switch(
                      value: _isSecureMode,
                      activeColor: emeraldGreen,
                      onChanged: (val) => setState(
                        () => _isSecureMode = val,
                      ),
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: Colors.white.withOpacity(0.05),
                  ),
                  _buildSettingTile(
                    Icons.dark_mode_rounded,
                    "Matrix Theme Lock",
                    "Terminal UI locked to dark mode",
                    trailing: const Icon(
                      Icons.lock_rounded,
                      color: Colors.white24,
                      size: 18,
                    ),
                  ),
                  Divider(
                    height: 1,
                    color: Colors.white.withOpacity(0.05),
                  ),
                  _buildSettingTile(
                    Icons.info_outline_rounded,
                    "System Version",
                    "ZeroNet OS v1.0.0 Alpha",
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // 3. DANGER ZONE
            _buildSectionLabel(
              "DANGER ZONE",
              color: criticalRed,
            ),
            const SizedBox(height: 15),
            _buildDangerZone(),

            const SizedBox(height: 40),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  // --- UI WIDGETS ---

  Widget _buildSectionLabel(String label, {Color? color}) {
    return Text(
      label,
      style: TextStyle(
        color: color ?? emeraldGreen.withOpacity(0.7),
        fontSize: 10,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildProfileCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: emeraldGreen.withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: emeraldGreen.withOpacity(0.1),
            child: Icon(
              userRole == 'teacher'
                  ? Icons.admin_panel_settings_rounded
                  : Icons.person_rounded,
              color: emeraldGreen,
              size: 30,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  userName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                Text(
                  "ID: $userId",
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  userRole.toUpperCase() + " NODE",
                  style: TextStyle(
                    color: emeraldGreen,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDangerZone() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: criticalRed.withOpacity(0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: criticalRed.withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          const Text(
            "Purging terminal data will erase all local configurations and identity records.",
            style: TextStyle(
              color: Colors.white60,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 55,
            child: ElevatedButton.icon(
              onPressed: _factoryReset,
              icon: const Icon(
                Icons.power_settings_new_rounded,
                size: 20,
              ),
              label: const Text("FACTORY RESET"),
              style: ElevatedButton.styleFrom(
                backgroundColor: criticalRed,
                foregroundColor: bgDark,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile(
    IconData icon,
    String title,
    String subtitle, {
    Widget? trailing,
  }) {
    return ListTile(
      leading: Icon(icon, color: emeraldGreen, size: 20),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: Colors.white38,
          fontSize: 11,
        ),
      ),
      trailing: trailing,
    );
  }

  Widget _buildBottomNav(BuildContext context) {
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
        currentIndex: 4, // Profile is active
        onTap: (index) {
          if (index == 0)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (c) => const StudentDashboard(),
              ),
            );
          if (index == 1)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (c) => const LessonLibrary(),
              ),
            );
          if (index == 2)
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) => const JoinQuizScreen(),
              ),
            );
          if (index == 3)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (c) => const MyProgressScreen(),
              ),
            );
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: bgDark,
        selectedItemColor: emeraldGreen,
        unselectedItemColor: Colors.white24,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedFontSize: 10,
        unselectedFontSize: 10,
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
