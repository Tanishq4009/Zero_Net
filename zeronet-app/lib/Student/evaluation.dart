import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zero_net_final/Student/manual_evaluation.dart';
import 'package:zero_net_final/result_database.dart';

class EvaluationListScreen extends StatefulWidget {
  final int quizId;
  final String quizTitle;

  const EvaluationListScreen({
    super.key,
    required this.quizId,
    required this.quizTitle,
  });

  @override
  State<EvaluationListScreen> createState() =>
      _EvaluationListScreenState();
}

class _EvaluationListScreenState
    extends State<EvaluationListScreen> {
  // MATRIX THEME
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);
  final Color pendingOrange = const Color(0xFFF59E0B);

  bool _isBulkPublishing = false;

  // --- LOGIC: BULK POST TO CLOUD ---
  Future<void> _postAllResults(
    List<Map<String, dynamic>> results,
  ) async {
    // Sirf wahi results uthao jo Graded hain par Published nahi
    final gradedButUnpublished = results
        .where(
          (r) =>
              r['status'] == 'Graded' &&
              r['is_published'] == 0,
        )
        .toList();

    if (gradedButUnpublished.isEmpty) {
      _showSnackBar(
        "NO NEW GRADED NODES: Everything is already synced or pending check.",
        isError: true,
      );
      return;
    }

    setState(() => _isBulkPublishing = true);

    try {
      WriteBatch batch = FirebaseFirestore.instance.batch();

      for (var res in gradedButUnpublished) {
        String docId =
            "${res['quiz_id']}_${res['student_id']}";
        DocumentReference docRef = FirebaseFirestore
            .instance
            .collection('published_results')
            .doc(docId);

        batch.set(docRef, {
          'quiz_id': res['quiz_id'],
          'quiz_title': widget.quizTitle,
          'subject': res['subject'] ?? 'General',
          'student_id': res['student_id'],
          'student_name': res['student_name'],
          'total_marks': res['total_marks'],
          'max_marks': res['max_marks'],
          'submission_time': res['submission_time'],
          'published_at': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();

      // Update Local DB status
      final db = await ResultDatabase.instance.database;
      await db.rawUpdate(
        'UPDATE student_results SET is_published = 1 WHERE quiz_id = ? AND status = ?',
        [widget.quizId, 'Graded'],
      );

      _showSnackBar(
        "✅ CLOUD UPLINK SUCCESS: ${gradedButUnpublished.length} results live.",
      );
      setState(() {});
    } catch (e) {
      _showSnackBar(
        "❌ UPLINK FAULT: Check connection/hotspot status.",
        isError: true,
      );
    } finally {
      setState(() => _isBulkPublishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      appBar: _buildAppBar(),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: ResultDatabase.instance.getResultsForQuiz(
          widget.quizId,
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return Center(
              child: CircularProgressIndicator(
                color: emeraldGreen,
              ),
            );
          }

          final results = snapshot.data ?? [];
          int gradedCount = results
              .where((r) => r['status'] == 'Graded')
              .length;

          if (results.isEmpty) return _buildEmptyState();

          return Column(
            children: [
              // 1. Stats HUD
              _buildStatsHUD(results.length, gradedCount),

              // 2. Submission List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  itemCount: results.length,
                  itemBuilder: (context, index) =>
                      _buildStudentTile(results[index]),
                ),
              ),

              // 3. Global Action
              _buildBottomAction(results),
            ],
          );
        },
      ),
    );
  }

  // --- UI COMPONENTS ---

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: bgDark,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: Colors.white,
          size: 18,
        ),
        onPressed: () => Navigator.pop(context),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "SUBMISSION HUB",
            style: TextStyle(
              color: emeraldGreen,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          Text(
            widget.quizTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsHUD(int total, int graded) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: surfaceDark,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withOpacity(0.05),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _statItem(
              "SUBMISSIONS",
              total.toString(),
              Colors.blueAccent,
            ),
            Container(
              width: 1,
              height: 30,
              color: Colors.white10,
            ),
            _statItem(
              "GRADED",
              graded.toString(),
              emeraldGreen,
            ),
            Container(
              width: 1,
              height: 30,
              color: Colors.white10,
            ),
            _statItem(
              "PENDING",
              (total - graded).toString(),
              pendingOrange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem(String label, String val, Color color) {
    return Column(
      children: [
        Text(
          val,
          style: TextStyle(
            color: color,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white24,
            fontSize: 8,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildStudentTile(Map<String, dynamic> res) {
    bool isGraded = res['status'] == 'Graded';
    bool isSynced = res['is_published'] == 1;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isGraded
              ? emeraldGreen.withOpacity(0.1)
              : Colors.white.withOpacity(0.03),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: isGraded
                ? emeraldGreen.withOpacity(0.1)
                : Colors.white.withOpacity(0.05),
            child: Icon(
              Icons.person_outline,
              color: isGraded
                  ? emeraldGreen
                  : Colors.white38,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  res['student_name'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Row(
                  children: [
                    Text(
                      res['status'].toUpperCase(),
                      style: TextStyle(
                        color: isGraded
                            ? emeraldGreen
                            : pendingOrange,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (isSynced) ...[
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.cloud_done_rounded,
                        color: Colors.blueAccent,
                        size: 12,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isGraded
                  ? Colors.white.withOpacity(0.05)
                  : emeraldGreen.withOpacity(0.1),
              foregroundColor: isGraded
                  ? Colors.white70
                  : emeraldGreen,
              elevation: 0,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isGraded
                      ? Colors.white10
                      : emeraldGreen.withOpacity(0.3),
                ),
              ),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (c) =>
                      ManualGradingScreen(resultData: res),
                ),
              ).then((_) => setState(() {}));
            },
            child: Text(
              isGraded ? "REVISE" : "GRADE",
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomAction(
    List<Map<String, dynamic>> results,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
      child: ElevatedButton.icon(
        onPressed: _isBulkPublishing
            ? null
            : () => _postAllResults(results),
        icon: _isBulkPublishing
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Icon(
                Icons.rocket_launch_rounded,
                size: 18,
              ),
        label: Text(
          _isBulkPublishing
              ? "SYNCHRONIZING..."
              : "PUBLISH GRADED NODES",
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: emeraldGreen,
          foregroundColor: bgDark,
          minimumSize: const Size(double.infinity, 60),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 60,
            color: Colors.white10,
          ),
          const SizedBox(height: 16),
          const Text(
            "NO SUBMISSIONS DETECTED",
            style: TextStyle(
              color: Colors.white24,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String m, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          m,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: isError
            ? Colors.redAccent
            : surfaceDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
