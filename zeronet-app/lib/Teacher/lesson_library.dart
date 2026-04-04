import 'package:flutter/material.dart';
import 'package:zero_net_final/Teacher/create_lesson.dart';
import 'package:zero_net_final/content_database.dart';

class LessonLibraryScreen extends StatefulWidget {
  const LessonLibraryScreen({super.key});

  @override
  State<LessonLibraryScreen> createState() =>
      _LessonLibraryScreenState();
}

class _LessonLibraryScreenState
    extends State<LessonLibraryScreen> {
  // MATRIX THEME PALETTE
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);
  final Color accentBlue = const Color(0xFF3B82F6);
  final Color accentPurple = const Color(0xFF8B5CF6);

  void _refreshLessons() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: bgDark,
        elevation: 0,
        leadingWidth: 70,
        leading: _buildAppBarButton(
          Icons.arrow_back_ios_new_rounded,
          () => Navigator.pop(context),
          isBack: true,
        ),
        title: const Text(
          'Lesson Archive',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          _buildAppBarButton(Icons.add_rounded, () async {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) =>
                    const CreateLessonScreen(),
              ),
            );
            _refreshLessons();
          }),
          const SizedBox(width: 16),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: ContentDatabase.instance
            .getAllLessonsWithContent(),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(
                color: emeraldGreen,
              ),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.folder_open_rounded,
                    size: 80,
                    color: Colors.white10,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "No lessons found in archive.\nInitialize new content to begin.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white38,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            );
          }

          final lessons = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
            itemCount: lessons.length,
            itemBuilder: (context, index) {
              final lesson = lessons[index];

              IconData displayIcon =
                  Icons.description_outlined;
              Color displayColor = Colors.redAccent;

              if (lesson['content_type'] == 'Video') {
                displayIcon = Icons.videocam_outlined;
                displayColor = accentBlue;
              } else if (lesson['content_type'] == 'Draw') {
                displayIcon = Icons.brush_outlined;
                displayColor = accentPurple;
              }

              return _LessonListItem(
                title: lesson['title'] ?? 'Untitled Node',
                subtitle:
                    "${lesson['subject']} · ${lesson['content_type']}",
                status: lesson['sync_status'] == 1
                    ? 'SECURED'
                    : 'LOCAL',
                icon: displayIcon,
                iconColor: displayColor,
                surfaceColor: surfaceDark,
                statusColor: lesson['sync_status'] == 1
                    ? emeraldGreen.withOpacity(0.1)
                    : Colors.orange.withOpacity(0.1),
                statusTextColor: lesson['sync_status'] == 1
                    ? emeraldGreen
                    : Colors.orangeAccent,
                onDelete: () async {
                  await ContentDatabase.instance
                      .deleteLesson(lesson['id']);
                  _refreshLessons();
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(
                    SnackBar(
                      content: const Text(
                        "Node purged from database",
                      ),
                      backgroundColor: emeraldGreen,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildAppBarButton(
    IconData icon,
    VoidCallback onTap, {
    bool isBack = false,
  }) {
    return Padding(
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
          icon: Icon(
            icon,
            color: emeraldGreen,
            size: isBack ? 18 : 22,
          ),
          onPressed: onTap,
        ),
      ),
    );
  }
}

class _LessonListItem extends StatelessWidget {
  final String title, subtitle, status;
  final IconData icon;
  final Color iconColor,
      statusColor,
      statusTextColor,
      surfaceColor;
  final VoidCallback onDelete;

  const _LessonListItem({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.icon,
    required this.iconColor,
    required this.statusColor,
    required this.statusTextColor,
    required this.surfaceColor,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surfaceColor,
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
          // Content Type Icon
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 16),
          // Text Data
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.white38,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          // Action Buttons / Status
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: statusTextColor.withOpacity(0.2),
                  ),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusTextColor,
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(
                  Icons.delete_sweep_rounded,
                  color: Colors.redAccent,
                  size: 22,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
