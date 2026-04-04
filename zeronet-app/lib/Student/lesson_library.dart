import 'package:flutter/material.dart';

class LessonLibrary extends StatelessWidget {
  const LessonLibrary({super.key});

  @override
  Widget build(BuildContext context) {
    // Zero-Net Color Palette
    const Color primaryBlue = Color(0xFF2D4990);
    const Color background = Color(0xFFF8F9FD);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        centerTitle: false,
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
          "Lesson Library",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight
                .w800, // Plus Jakarta Sans Bold Look
            fontSize: 22,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 15),
            child: CircleAvatar(
              backgroundColor: const Color(0xFFEEF2FF),
              child: const Icon(
                Icons.add,
                color: primaryBlue,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Sub-header logic for Sync Info
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 10,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.cloud_done_outlined,
                  size: 16,
                  color: Colors.grey,
                ),
                const SizedBox(width: 8),
                Text(
                  "Offline storage: 120MB used",
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildLessonCard(
                  "Introduction to Photosynthesis",
                  "Science • PDF • 2.4 MB",
                  Icons.description_rounded,
                  const Color(0xFFFEE2E2), // Reddish bg
                  Colors.redAccent,
                  "Synced",
                  true,
                ),
                _buildLessonCard(
                  "Algebra Basics",
                  "Math • Video • 15 MB",
                  Icons.play_circle_fill_rounded,
                  const Color(0xFFDBEAFE), // Bluish bg
                  Colors.blueAccent,
                  "Pending",
                  false,
                ),
                _buildLessonCard(
                  "Cell Division Diagram",
                  "Science • Drawing • 0.8 MB",
                  Icons.edit_note_rounded,
                  const Color(0xFFF3E8FF), // Purplish bg
                  Colors.purpleAccent,
                  "Synced",
                  true,
                ),
                _buildLessonCard(
                  "National Hackathon Guide",
                  "General • DOC • 1.2 MB",
                  Icons.article_rounded,
                  const Color(0xFFDCFCE7), // Greenish bg
                  Colors.green,
                  "Synced",
                  true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLessonCard(
    String title,
    String subtitle,
    IconData icon,
    Color iconBg,
    Color iconColor,
    String status,
    bool isSynced,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          // File Icon Container
          Container(
            height: 55,
            width: 55,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: iconColor, size: 28),
          ),
          const SizedBox(width: 16),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight
                        .w700, // Plus Jakarta Sans Weight
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          // Status Chip
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: isSynced
                  ? const Color(0xFFDCFCE7)
                  : const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: isSynced
                    ? Colors.green.shade700
                    : Colors.orange.shade800,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
