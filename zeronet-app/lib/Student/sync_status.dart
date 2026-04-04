import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // Firebase package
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

  // --- UI HELPER: NOTIFICATION ---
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
      // 1. Fetch only this student's published results from Firebase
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

          // 2. Save/Update in Local SQLite Database
          await ResultDatabase.instance.insertResult({
            'quiz_id': cloudData['quiz_id'],
            'quiz_title':
                cloudData['quiz_title'] ?? "Quiz Module",
            'subject': cloudData['subject'] ?? "General",
            'student_id': cloudData['student_id'],
            'student_name': cloudData['student_name'],
            'mcq_score':
                cloudData['total_marks'], // Cloud has final calculated marks
            'short_score': 0,
            'total_marks': cloudData['total_marks'],
            'max_marks': cloudData['max_marks'],
            'status': 'Graded',
            'is_published':
                1, // Marked as published because it came from cloud
            'submission_time': cloudData['submission_time'],
          });
          addedCount++;
        }

        _notify(
          "SYSTEM SYNC COMPLETE: $addedCount cloud records archived locally.",
        );
        setState(() {}); // Refresh UI to show new data
      }
    } catch (e) {
      _notify(
        "CLOUD SYNC ERROR: Ensure you have an active Internet Connection.",
        error: true,
      );
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  // Fetch local data to display current status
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
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: emeraldGreen,
                size: 18,
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const Text(
          "Cloud Sync Protocol",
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
                        ),
                      ),
                    ],

                    if (results.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 40.0),
                        child: Text(
                          "No records found in local node.\nTurn on Internet & click Sync below to pull from Cloud.",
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

          // 🔥 THE MAGIC 1-CLICK CLOUD SYNC BUTTON 🔥
          Container(
            padding: const EdgeInsets.fromLTRB(
              24,
              20,
              24,
              40,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [bgDark.withOpacity(0.0), bgDark],
              ),
            ),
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
                _isSyncing
                    ? "FETCHING FROM CLOUD..."
                    : "SYNC FROM CLOUD",
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  letterSpacing: 1,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: emeraldGreen,
                foregroundColor: bgDark,
                minimumSize: const Size(
                  double.infinity,
                  64,
                ),
                elevation: 8,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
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
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.cloud_sync_rounded,
              color: color,
              size: 28,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Cloud Connection",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
                Text(
                  "ZeroNet Hybrid Active",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.38),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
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
}
