import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // MATRIX THEME PALETTE
    const Color bgDark = Color(0xFF0F172A);
    const Color surfaceDark = Color(0xFF1E293B);
    const Color emeraldGreen = Color(0xFF10B981);

    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: bgDark,
        elevation: 0,
        scrolledUnderElevation: 0,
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
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: emeraldGreen,
                size: 18,
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const Text(
          "Settings",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Profile Card (Modern Dark Look)
            _buildProfileCard(
              emeraldGreen,
              surfaceDark,
              bgDark,
            ),
            const SizedBox(height: 30),

            // Settings List Group
            Container(
              decoration: BoxDecoration(
                color: surfaceDark,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withOpacity(0.05),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 15,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildSettingsTile(
                    Icons.archive_outlined,
                    "Internal Storage",
                    "18.2 MB secure data",
                    const Color(
                      0xFF3B82F6,
                    ).withOpacity(0.1),
                    const Color(0xFF3B82F6),
                  ),
                  _buildDivider(),
                  _buildSettingsTile(
                    Icons.sync_lock_rounded,
                    "Sync Protocol",
                    "Encrypted Uplink",
                    emeraldGreen.withOpacity(0.1),
                    emeraldGreen,
                  ),
                  _buildDivider(),
                  _buildSettingsTile(
                    Icons.notifications_active_outlined,
                    "Security Alerts",
                    "System notifications ON",
                    const Color(
                      0xFFF59E0B,
                    ).withOpacity(0.1),
                    const Color(0xFFF59E0B),
                  ),
                  _buildDivider(),
                  _buildSettingsTile(
                    Icons.palette_rounded,
                    "Interface",
                    "Cyber-Dark Theme",
                    const Color(
                      0xFF8B5CF6,
                    ).withOpacity(0.1),
                    const Color(0xFF8B5CF6),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            // Bottom Info
            const Text(
              "ZeroNet Protocol v2.4.0",
              style: TextStyle(
                color: Colors.white10,
                fontSize: 12,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard(
    Color emerald,
    Color surface,
    Color bg,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.05),
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 65,
            width: 65,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [emerald, const Color(0xFF059669)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: emerald.withOpacity(0.3),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Center(
              child: Text(
                "EY",
                style: TextStyle(
                  color: bg,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Eren Yeager",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  "Student • Biotechnology",
                  style: TextStyle(
                    color: Colors.white38,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.verified_user_rounded,
            size: 20,
            color: Color(0xFF10B981),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile(
    IconData icon,
    String title,
    String sub,
    Color iconBg,
    Color iconColor,
  ) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 10,
      ),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: iconColor, size: 22),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 15,
          color: Colors.white,
        ),
      ),
      subtitle: Text(
        sub,
        style: const TextStyle(
          color: Colors.white30,
          fontSize: 12,
        ),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios_rounded,
        size: 14,
        color: Colors.white10,
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      indent: 75,
      endIndent: 20,
      color: Colors.white.withOpacity(0.03),
    );
  }
}
