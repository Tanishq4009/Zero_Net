import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:zero_net_final/content_database.dart';

class LessonLibrary extends StatefulWidget {
  const LessonLibrary({super.key});

  @override
  State<LessonLibrary> createState() =>
      _LessonLibraryState();
}

class _LessonLibraryState extends State<LessonLibrary> {
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);

  // --- LOGIC: SECURE OPEN ---
  Future<void> _launchURL(dynamic rawUrl) async {
    if (rawUrl == null || rawUrl.toString().isEmpty) {
      _showSnack(
        "Error: Link node is empty.",
        Colors.redAccent,
      );
      return;
    }

    final String urlString = rawUrl.toString().trim();
    final Uri url = Uri.parse(urlString);

    try {
      // PlatformDefault use karne se ye native app ya browser mein safe khulega
      if (await canLaunchUrl(url)) {
        await launchUrl(
          url,
          mode: LaunchMode.externalApplication,
        );
      } else {
        // Fallback for modern Android
        await launchUrl(
          url,
          mode: LaunchMode.platformDefault,
        );
      }
    } catch (e) {
      _showSnack(
        "Terminal Error: Incompatible link protocol.",
        Colors.redAccent,
      );
    }
  }

  // --- LOGIC: SAFE DOWNLOAD ---
  Future<void> _downloadToLocal(
    Map<String, dynamic> lesson,
  ) async {
    try {
      // Map data explicitly to match SQLite column names exactly
      final Map<String, dynamic> dbCompatibleData = {
        'title': lesson['title'] ?? 'Untitled Node',
        'content_type': lesson['content_type'] ?? 'TEXT',
        'content_data': lesson['content_data'] ?? '',
        'sync_status': 1, // Already synced
      };

      await ContentDatabase.instance.insertLesson(
        dbCompatibleData,
      );
      _showSnack(
        "ARCHIVED: ${dbCompatibleData['title']} secured offline.",
        emeraldGreen,
      );
    } catch (e) {
      debugPrint("SQL Error: $e");
      _showSnack(
        "Archive Fault: Failed to write to local node.",
        Colors.redAccent,
      );
    }
  }

  void _showSnack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: bgDark,
        elevation: 0,
        leadingWidth: 70,
        leading: _buildBackButton(),
        title: const Text(
          "Cloud Archive",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
          _buildCacheHeader(),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              // Null-safe stream fetching
              stream: FirebaseFirestore.instance
                  .collection('lessons')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError)
                  return _buildErrorState();

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: emeraldGreen,
                    ),
                  );
                }

                if (!snapshot.hasData ||
                    snapshot.data!.docs.isEmpty) {
                  return _buildEmptyState();
                }

                final lessons = snapshot.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  itemCount: lessons.length,
                  itemBuilder: (context, index) {
                    var lesson =
                        lessons[index].data()
                            as Map<String, dynamic>;
                    return _buildLessonCard(lesson);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildLessonCard(Map<String, dynamic> lesson) {
    String type = (lesson['content_type'] ?? "TEXT")
        .toString()
        .toUpperCase();
    IconData typeIcon = Icons.article_rounded;
    Color accent = emeraldGreen;

    if (type == "PDF") {
      typeIcon = Icons.picture_as_pdf_rounded;
      accent = Colors.redAccent;
    } else if (type == "VIDEO") {
      typeIcon = Icons.play_circle_filled_rounded;
      accent = Colors.blueAccent;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withOpacity(0.05),
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: accent.withOpacity(0.2),
              ),
            ),
            child: Icon(typeIcon, color: accent, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lesson['title'] ?? "Untitled Node",
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "$type • CLOUD SOURCE",
                  style: const TextStyle(
                    fontSize: 9,
                    color: Colors.white30,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          // ACTIONS
          Row(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.remove_red_eye_rounded,
                  color: Colors.white54,
                  size: 20,
                ),
                onPressed: () =>
                    _launchURL(lesson['content_data']),
              ),
              IconButton(
                icon: Icon(
                  Icons.download_for_offline_rounded,
                  color: emeraldGreen,
                  size: 20,
                ),
                onPressed: () => _downloadToLocal(lesson),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBackButton() => Padding(
    padding: const EdgeInsets.all(8.0),
    child: GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Container(
        decoration: BoxDecoration(
          color: surfaceDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: emeraldGreen.withOpacity(0.2),
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.arrow_back_ios_new_rounded,
          color: emeraldGreen,
          size: 18,
        ),
      ),
    ),
  );

  Widget _buildCacheHeader() => Padding(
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
          Icon(
            Icons.cloud_queue_rounded,
            size: 16,
            color: emeraldGreen,
          ),
          const SizedBox(width: 10),
          Text(
            "UPLINK ACTIVE: CLOUD PROTOCOL",
            style: TextStyle(
              color: emeraldGreen.withOpacity(0.7),
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildEmptyState() => const Center(
    child: Text(
      "ARCHIVE EMPTY",
      style: TextStyle(
        color: Colors.white24,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.5,
      ),
    ),
  );

  Widget _buildErrorState() => const Center(
    child: Text(
      "UPLINK FAULT: DATABASE UNREACHABLE",
      style: TextStyle(
        color: Colors.redAccent,
        fontWeight: FontWeight.bold,
        fontSize: 10,
      ),
    ),
  );
}
