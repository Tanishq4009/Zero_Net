import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zero_net_final/Student/lesson_library.dart';
import 'package:zero_net_final/Student/my_progress.dart';
import 'package:zero_net_final/Student/quiz_screen.dart'; // Isme JoinQuizScreen hai
import 'package:zero_net_final/Student/student_dashboard.dart';
import 'package:zero_net_final/result_database.dart';

class SyncStatusScreen extends StatefulWidget {
  const SyncStatusScreen({super.key});

  @override
  State<SyncStatusScreen> createState() =>
      _SyncStatusScreenState();
}

class _SyncStatusScreenState
    extends State<SyncStatusScreen> {
  // MATRIX THEME PALETTE
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);
  final Color pendingOrange = const Color(0xFFF59E0B);
  final Color criticalRed = const Color(0xFFEF4444);

  bool _isSyncing = false;

  void _notify(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: error ? criticalRed : emeraldGreen,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  // --- 🔥 LOGIC: 1-CLICK FIREBASE CLOUD PULL 🔥 ---
  Future<void> _runAutomaticCloudSync() async {
    setState(() => _isSyncing = true);

    final prefs = await SharedPreferences.getInstance();
    String? stuId = prefs.getString('user_id');

    if (stuId == null || stuId.isEmpty) {
      _notify(
        "IDENTITY ERROR: No student ID found.",
        error: true,
      );
      setState(() => _isSyncing = false);
      return;
    }

    try {
      QuerySnapshot snapshot = await FirebaseFirestore
          .instance
          .collection('published_results')
          .where('student_id', isEqualTo: stuId)
          .get();

      if (snapshot.docs.isEmpty) {
        _notify(
          "CLOUD: Teacher hasn't published any new results for you.",
          error: true,
        );
      } else {
        int addedCount = 0;
        for (var doc in snapshot.docs) {
          Map<String, dynamic> cloudData =
              doc.data() as Map<String, dynamic>;

          await ResultDatabase.instance.insertResult({
            'quiz_id': cloudData['quiz_id'],
            'quiz_title':
                cloudData['quiz_title'] ?? "Quiz Module",
            'subject': cloudData['subject'] ?? "General",
            'student_id': cloudData['student_id'],
            'student_name': cloudData['student_name'],
            'mcq_score': cloudData['total_marks'],
            'short_score': 0,
            'total_marks': cloudData['total_marks'],
            'max_marks': cloudData['max_marks'],
            'status': 'Graded',
            'is_published': 1,
            'submission_time': cloudData['submission_time'],
          });
          addedCount++;
        }
        _notify(
          "SYSTEM SYNC COMPLETE: $addedCount cloud records archived locally.",
        );
        setState(() {});
      }
    } catch (e) {
      _notify(
        "CLOUD SYNC ERROR: Check your uplink/connection.",
        error: true,
      );
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Future<List<Map<String, dynamic>>>
  _getLocalResults() async {
    final prefs = await SharedPreferences.getInstance();
    String id = prefs.getString('user_id') ?? "";
    final db = await ResultDatabase.instance.database;
    return await db.query(
      'student_results',
      where: 'student_id = ?',
      whereArgs: [id],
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
        leading: _buildBackBtn(context),
        title: const Text(
          "Cloud Sync Protocol",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _getLocalResults(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: emeraldGreen,
                    ),
                  );
                }

                var results = snapshot.data ?? [];
                var synced = results
                    .where(
                      (r) =>
                          r['status'] == 'Graded' &&
                          r['is_published'] == 1,
                    )
                    .toList();
                var pending = results
                    .where(
                      (r) =>
                          r['status'] == 'Pending' ||
                          r['is_published'] == 0,
                    )
                    .toList();

                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    _buildCloudHeader(
                      surfaceDark,
                      emeraldGreen,
                    ),
                    const SizedBox(height: 35),

                    if (pending.isNotEmpty) ...[
                      _buildSectionTitle(
                        "PENDING DATA NODES (LOCAL)",
                      ),
                      ...pending.map(
                        (r) => _buildSyncCard(
                          r['quiz_title'] ?? "Quiz Module",
                          "Awaiting Cloud Evaluation",
                          Icons.cloud_upload_rounded,
                          pendingOrange,
                          surfaceDark: surfaceDark,
                          isPending: true,
                          onTap: () => _notify(
                            "Evaluation in progress by teacher node.",
                            error: false,
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],

                    if (synced.isNotEmpty) ...[
                      _buildSectionTitle(
                        "VERIFIED CLOUD ARCHIVE",
                      ),
                      ...synced.map(
                        (r) => _buildSyncCard(
                          r['quiz_title'] ?? "Quiz Module",
                          "Verified Score: ${r['total_marks']}/${r['max_marks']}",
                          Icons.verified_user_rounded,
                          emeraldGreen,
                          surfaceDark: surfaceDark,
                          isPending: false,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (c) =>
                                  const MyProgressScreen(),
                            ),
                          ),
                        ),
                      ),
                    ],

                    if (results.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 40.0),
                        child: Text(
                          "No records found in local node.\nEstablish uplink and sync to pull data.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white24,
                            height: 1.5,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          _buildSyncActionArea(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }

  // --- UI WIDGETS ---

  Widget _buildBackBtn(BuildContext context) {
    return Padding(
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
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: emeraldGreen,
            size: 18,
          ),
        ),
      ),
    );
  }

  Widget _buildSyncActionArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      child: ElevatedButton.icon(
        onPressed: _isSyncing
            ? null
            : _runAutomaticCloudSync,
        icon: _isSyncing
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: bgDark,
                  strokeWidth: 2,
                ),
              )
            : const Icon(
                Icons.cloud_download_rounded,
                size: 22,
              ),
        label: Text(
          _isSyncing ? "FETCHING..." : "SYNC FROM CLOUD",
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: emeraldGreen,
          foregroundColor: bgDark,
          minimumSize: const Size(double.infinity, 64),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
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
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    sub,
                    style: const TextStyle(
                      color: Colors.white30,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (!isPending)
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white10,
                size: 14,
              ),
          ],
        ),
      ),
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
        currentIndex: 0, // Terminal is usually the home
        onTap: (index) {
          if (index == 0)
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (c) => const StudentDashboard(),
              ),
            );
          if (index == 1)
            Navigator.push(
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
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) => const MyProgressScreen(),
              ),
            );
          if (index == 4)
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) => const MyProgressScreen(),
              ),
            );
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: bgDark,
        selectedItemColor: Colors
            .white24, // Keep it dim as we are on a sub-page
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

  Widget _buildCloudHeader(Color surface, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.cloud_sync_rounded,
            color: color,
            size: 28,
          ),
          const SizedBox(width: 18),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Cloud Connection",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
              Text(
                "ZeroNet Hybrid Protocol",
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) => Padding(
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
