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
  void _refreshLessons() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leadingWidth: 70,
        leading: _buildAppBarButton(
          Icons.arrow_back,
          () => Navigator.pop(context),
        ),
        title: const Text(
          'Lesson Library',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          _buildAppBarButton(Icons.add, () async {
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
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                "No lessons found. Create one!",
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          final lessons = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: lessons.length,
            itemBuilder: (context, index) {
              final lesson = lessons[index];

              IconData displayIcon =
                  Icons.description_outlined;
              Color displayColor = Colors.redAccent;

              if (lesson['content_type'] == 'Video') {
                displayIcon = Icons.videocam_outlined;
                displayColor = Colors.blueAccent;
              } else if (lesson['content_type'] == 'Draw') {
                displayIcon = Icons.brush_outlined;
                displayColor = Colors.purpleAccent;
              }

              return _LessonListItem(
                title: lesson['title'] ?? 'Untitled',
                subtitle:
                    "${lesson['subject']} · ${lesson['content_type']}",
                status: lesson['sync_status'] == 1
                    ? 'Synced'
                    : 'Pending',
                icon: displayIcon,
                iconColor: displayColor,
                statusColor: lesson['sync_status'] == 1
                    ? const Color(0xFFE8F5E9)
                    : const Color(0xFFFFF3E0),
                statusTextColor: lesson['sync_status'] == 1
                    ? const Color(0xFF4CAF50)
                    : Colors.orange,
                onDelete: () async {
                  await ContentDatabase.instance
                      .deleteLesson(lesson['id']);
                  _refreshLessons();
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(
                    const SnackBar(
                      content: Text(
                        "Lesson deleted successfully",
                      ),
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
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF0F4FF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: IconButton(
          icon: Icon(icon, color: const Color(0xFF2D4990)),
          onPressed: onTap,
        ),
      ),
    );
  }
}

class _LessonListItem extends StatelessWidget {
  final String title, subtitle, status;
  final IconData icon;
  final Color iconColor, statusColor, statusTextColor;
  final VoidCallback onDelete;

  const _LessonListItem({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.icon,
    required this.iconColor,
    required this.statusColor,
    required this.statusTextColor,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconColor.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E293B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                  size: 20,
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
