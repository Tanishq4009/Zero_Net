import 'package:flutter/material.dart';

class SyncStatusScreen extends StatelessWidget {
  const SyncStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const Color primaryBlue = Color(0xFF2D4990);
    const Color background = Color(0xFFF8F9FD);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: CircleAvatar(
            backgroundColor: Colors.white,
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back,
                color: Colors.black,
                size: 20,
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const Text(
          "Sync Status",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Top Status Card
                _buildOfflineHeader(),
                const SizedBox(height: 30),

                // Pending Section
                _buildSectionTitle("PENDING UPLOADS"),
                _buildSyncCard(
                  "Algebra Basics (Video)",
                  "15 MB · Added 2h ago",
                  Icons.cloud_upload_outlined,
                  Colors.orangeAccent,
                  isPending: true,
                ),
                _buildSyncCard(
                  "Quiz Results: Chapter 5",
                  "0.2 MB · Added 1h ago",
                  Icons.cloud_upload_outlined,
                  Colors.orangeAccent,
                  isPending: true,
                ),

                const SizedBox(height: 25),

                // Synced Section
                _buildSectionTitle("RECENTLY SYNCED"),
                _buildSyncCard(
                  "Photosynthesis Lesson",
                  "Synced yesterday",
                  Icons.check_circle_outline,
                  Colors.green,
                  isPending: false,
                ),
                _buildSyncCard(
                  "Cell Division Diagram",
                  "Synced 2 days ago",
                  Icons.check_circle_outline,
                  Colors.green,
                  isPending: false,
                ),
              ],
            ),
          ),

          // Bottom Sync Button
          _buildSyncButton(primaryBlue),
        ],
      ),
    );
  }

  Widget _buildOfflineHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.wifi_off_rounded,
              color: Colors.red.shade400,
              size: 28,
            ),
          ),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                "Currently Offline",
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              Text(
                "2 items pending sync",
                style: TextStyle(
                  color: Colors.grey,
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
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF64748B),
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildSyncCard(
    String title,
    String sub,
    IconData icon,
    Color color, {
    required bool isPending,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isPending
              ? Colors.orange.shade50
              : Colors.transparent,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.circle, color: color, size: 10),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Color(0xFF1E293B),
                  ),
                ),
                Text(
                  sub,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            icon,
            color: color.withOpacity(0.7),
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildSyncButton(Color color) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
      decoration: const BoxDecoration(color: Colors.white),
      child: ElevatedButton.icon(
        onPressed: () {},
        icon: const Icon(
          Icons.sync,
          color: Colors.white,
          size: 20,
        ),
        label: const Text(
          "Sync Now",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          minimumSize: const Size(double.infinity, 58),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      ),
    );
  }
}
