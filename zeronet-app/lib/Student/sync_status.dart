import 'package:flutter/material.dart';

class SyncStatusScreen extends StatelessWidget {
  const SyncStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // MATRIX THEME PALETTE
    const Color bgDark = Color(0xFF0F172A);
    const Color surfaceDark = Color(0xFF1E293B);
    const Color emeraldGreen = Color(0xFF10B981);
    const Color pendingOrange = Color(0xFFF59E0B);
    const Color criticalRed = Color(0xFFEF4444);

    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: bgDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 70,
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
          "Sync Protocol",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                // Top Status Card (Offline Alert)
                _buildOfflineHeader(
                  surfaceDark,
                  criticalRed,
                ),
                const SizedBox(height: 35),

                // Pending Section
                _buildSectionTitle("PENDING DATA NODES"),
                _buildSyncCard(
                  "Algebra Basics (Video)",
                  "15 MB · Queued 2h ago",
                  Icons.cloud_upload_rounded,
                  pendingOrange,
                  surfaceDark: surfaceDark,
                  isPending: true,
                ),
                _buildSyncCard(
                  "Quiz Results: Chapter 5",
                  "0.2 MB · Queued 1h ago",
                  Icons.cloud_upload_rounded,
                  pendingOrange,
                  surfaceDark: surfaceDark,
                  isPending: true,
                ),

                const SizedBox(height: 30),

                // Synced Section
                _buildSectionTitle("VERIFIED ARCHIVE"),
                _buildSyncCard(
                  "Photosynthesis Lesson",
                  "Verified yesterday",
                  Icons.verified_user_rounded,
                  emeraldGreen,
                  surfaceDark: surfaceDark,
                  isPending: false,
                ),
                _buildSyncCard(
                  "Cell Division Diagram",
                  "Verified 2 days ago",
                  Icons.verified_user_rounded,
                  emeraldGreen,
                  surfaceDark: surfaceDark,
                  isPending: false,
                ),
              ],
            ),
          ),

          // Bottom Sync Button
          _buildSyncButton(emeraldGreen, bgDark),
        ],
      ),
    );
  }

  Widget _buildOfflineHeader(Color surface, Color red) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: red.withOpacity(0.2)),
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
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.wifi_off_rounded,
              color: red,
              size: 28,
            ),
          ),
          const SizedBox(width: 18),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Link Disconnected",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
              Text(
                "2 nodes awaiting uplink",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.38),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, left: 4),
      child: Text(
        title,
        style: const TextStyle(
          color: Colors.white24,
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildSyncCard(
    String title,
    String sub,
    IconData icon,
    Color color, {
    required Color surfaceDark,
    required bool isPending,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPending
              ? color.withOpacity(0.2)
              : Colors.white.withOpacity(0.05),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.4),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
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
                const SizedBox(height: 2),
                Text(
                  sub,
                  style: TextStyle(
                    color: Colors.white30,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            icon,
            color: color.withOpacity(0.8),
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildSyncButton(Color emerald, Color bg) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bg.withOpacity(0.0), bg],
        ),
      ),
      child: ElevatedButton.icon(
        onPressed: () {},
        icon: const Icon(Icons.sync_rounded, size: 22),
        label: const Text(
          "INITIALIZE SYNC",
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 16,
            letterSpacing: 1,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: emerald,
          foregroundColor: bg,
          minimumSize: const Size(double.infinity, 64),
          elevation: 8,
          shadowColor: emerald.withOpacity(0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }
}
