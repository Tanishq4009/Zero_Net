import 'package:flutter/material.dart';

class LessonLibrary extends StatelessWidget {
  const LessonLibrary({super.key});

  @override
  Widget build(BuildContext context) {
    // MATRIX THEME PALETTE
    const Color bgDark = Color(0xFF0F172A);
    const Color surfaceDark = Color(0xFF1E293B);
    const Color emeraldGreen = Color(0xFF10B981);
    const Color textSecondary = Colors.white38;

    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: bgDark,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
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
          "Lesson Archive",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 15),
            child: Container(
              height: 40,
              width: 40,
              decoration: BoxDecoration(
                color: surfaceDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: emeraldGreen.withOpacity(0.2),
                ),
              ),
              child: const Icon(
                Icons.search_rounded,
                color: emeraldGreen,
                size: 20,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Sub-header logic for Cache Status
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 15,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withOpacity(0.05),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.storage_rounded,
                    size: 16,
                    color: emeraldGreen,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "LOCAL CACHE: 120MB ALLOCATED",
                    style: TextStyle(
                      color: emeraldGreen.withOpacity(0.7),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 10,
              ),
              children: [
                _buildLessonCard(
                  "Introduction to Photosynthesis",
                  "Science • PDF • 2.4 MB",
                  Icons.picture_as_pdf_rounded,
                  Colors.redAccent,
                  "SECURED",
                  true,
                  surfaceDark,
                  emeraldGreen,
                ),
                _buildLessonCard(
                  "Algebra Basics",
                  "Math • Video • 15 MB",
                  Icons.play_circle_filled_rounded,
                  Colors.blueAccent,
                  "QUEUED",
                  false,
                  surfaceDark,
                  emeraldGreen,
                ),
                _buildLessonCard(
                  "Cell Division Diagram",
                  "Science • Drawing • 0.8 MB",
                  Icons.draw_rounded,
                  Colors.purpleAccent,
                  "SECURED",
                  true,
                  surfaceDark,
                  emeraldGreen,
                ),
                _buildLessonCard(
                  "National Hackathon Guide",
                  "General • DOC • 1.2 MB",
                  Icons.article_rounded,
                  const Color(0xFF10B981),
                  "SECURED",
                  true,
                  surfaceDark,
                  emeraldGreen,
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
    Color accentColor,
    String status,
    bool isSynced,
    Color surface,
    Color emerald,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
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
      child: Row(
        children: [
          // Technical Icon Node
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: accentColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: accentColor.withOpacity(0.2),
              ),
            ),
            child: Icon(icon, color: accentColor, size: 24),
          ),
          const SizedBox(width: 16),
          // Content Data
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.white30,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          // Status Indicator
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: isSynced
                  ? emerald.withOpacity(0.1)
                  : Colors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSynced
                    ? emerald.withOpacity(0.2)
                    : Colors.orange.withOpacity(0.2),
              ),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: isSynced
                    ? emerald
                    : Colors.orangeAccent,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
