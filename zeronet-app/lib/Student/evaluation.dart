import 'package:flutter/material.dart';
import 'package:zero_net_final/Student/manual_evaluation.dart';
import 'package:zero_net_final/result_database.dart'; // Apna DB path check kar lena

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
  // MATRIX THEME COLORS
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);

  // --- LOGIC: POST RESULTS ---
  // Ye function sabhi students ke results publish kar dega
  Future<void> _postResults() async {
    final db = ResultDatabase.instance;
    await db.database.then((database) {
      return database.rawUpdate(
        'UPDATE student_results SET is_published = 1 WHERE quiz_id = ?',
        [widget.quizId],
      );
    });

    _showSnackBar(
      "UPLINK SUCCESS: Results published to student terminals.",
    );
    setState(() {}); // UI refresh karne ke liye
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: bgDark,
        elevation: 0,
        title: Text(
          "Evaluation: ${widget.quizTitle}",
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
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
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                "No submissions detected.",
                style: TextStyle(color: Colors.white38),
              ),
            );
          }

          final results = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: results.length,
            itemBuilder: (context, index) {
              return _buildStudentTile(results[index]);
            },
          );
        },
      ),
      // Bottom Button to Publish Results
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
        color: bgDark,
        child: ElevatedButton.icon(
          onPressed: _postResults,
          icon: const Icon(Icons.send_rounded, size: 18),
          label: const Text(
            "POST RESULTS TO STUDENTS",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: emeraldGreen,
            foregroundColor: bgDark,
            minimumSize: const Size(double.infinity, 55),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
        ),
      ),
    );
  }

  // --- UI HELPER: STUDENT TILE ---
  Widget _buildStudentTile(Map<String, dynamic> res) {
    bool isGraded = res['status'] == 'Graded';
    bool isPublished = res['is_published'] == 1;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isGraded
              ? emeraldGreen.withOpacity(0.3)
              : Colors.orange.withOpacity(0.3),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 8,
        ),
        title: Text(
          res['student_name'],
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Row(
          children: [
            Text(
              "STATUS: ${res['status']}",
              style: TextStyle(
                color: isGraded
                    ? emeraldGreen
                    : Colors.orange,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (isPublished) ...[
              const SizedBox(width: 10),
              const Icon(
                Icons.visibility,
                color: Colors.blueAccent,
                size: 14,
              ),
            ],
          ],
        ),
        trailing: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: isGraded
                ? Colors.white10
                : emeraldGreen.withOpacity(0.1),
            foregroundColor: isGraded
                ? Colors.white
                : emeraldGreen,
            side: BorderSide(
              color: isGraded
                  ? Colors.white24
                  : emeraldGreen,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () {
            // Manual Grading screen par bhejenge
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (c) =>
                    ManualGradingScreen(resultData: res),
              ),
            ).then(
              (_) => setState(() {}),
            ); // Wapas aane par list refresh karein
          },
          child: Text(isGraded ? "EDIT" : "CHECK"),
        ),
      ),
    );
  }

  void _showSnackBar(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(m),
          backgroundColor: surfaceDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
}
