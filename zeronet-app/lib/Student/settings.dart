import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zero_net_final/home_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() =>
      _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // MATRIX THEME PALETTE
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);
  final Color criticalRed = const Color(0xFFEF4444);

  String userName = "Loading...";
  String userId = "---";
  String userRole = "---";

  bool _isSecureMode = true; // Dummy toggle state for UI

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  // --- LOGIC: LOAD PROFILE FROM PREFS ---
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

  // --- LOGIC: FACTORY RESET (LOGOUT) ---
  Future<void> _factoryReset() async {
    // Show confirmation dialog first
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
      // Clear all SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      if (!mounted) return;

      // Navigate to Welcome Screen and clear navigation stack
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
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. PROFILE SECTION
            Text(
              "ACTIVE IDENTITY",
              style: TextStyle(
                color: emeraldGreen.withOpacity(0.7),
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 15),
            Container(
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
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: emeraldGreen.withOpacity(0.1),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: emeraldGreen.withOpacity(
                          0.3,
                        ),
                      ),
                    ),
                    child: Icon(
                      userRole == 'teacher'
                          ? Icons
                                .admin_panel_settings_rounded
                          : Icons.person_rounded,
                      color: emeraldGreen,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding:
                              const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                          decoration: BoxDecoration(
                            color: emeraldGreen.withOpacity(
                              0.1,
                            ),
                            borderRadius:
                                BorderRadius.circular(8),
                          ),
                          child: Text(
                            userRole.toUpperCase() +
                                " NODE",
                            style: TextStyle(
                              color: emeraldGreen,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          userName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "ID: $userId",
                          style: const TextStyle(
                            color: Colors.white38,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // 2. SYSTEM TOGGLES (Visual only, to make it look like a real settings page)
            Text(
              "TERMINAL CONFIGURATION",
              style: TextStyle(
                color: emeraldGreen.withOpacity(0.7),
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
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

            // 3. DANGER ZONE (Factory Reset)
            Text(
              "DANGER ZONE",
              style: TextStyle(
                color: criticalRed.withOpacity(0.8),
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: criticalRed.withOpacity(0.05),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: criticalRed.withOpacity(0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Factory resetting the terminal will erase your local identity. You will need to re-authenticate on the next startup.",
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
                    child: ElevatedButton.icon(
                      onPressed: _factoryReset,
                      icon: const Icon(
                        Icons.power_settings_new_rounded,
                        size: 20,
                      ),
                      label: const Text(
                        "FACTORY RESET TERMINAL",
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: criticalRed,
                        foregroundColor: bgDark,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(16),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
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
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 8,
      ),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: emeraldGreen.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: emeraldGreen, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: Colors.white38,
          fontSize: 12,
        ),
      ),
      trailing: trailing,
    );
  }
}
