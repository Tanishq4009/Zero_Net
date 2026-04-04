import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zero_net_final/quiz_database.dart';
import 'package:zero_net_final/result_database.dart';

class ManualGradingScreen extends StatefulWidget {
  final Map<String, dynamic> resultData;

  const ManualGradingScreen({
    super.key,
    required this.resultData,
  });

  @override
  State<ManualGradingScreen> createState() =>
      _ManualGradingScreenState();
}

class _ManualGradingScreenState
    extends State<ManualGradingScreen> {
  // MATRIX THEME PALETTE
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);
  final Color criticalRed = const Color(0xFFEF4444);

  final TextEditingController _shortScoreController =
      TextEditingController();
  Map<String, dynamic> _parsedPayload = {};
  List<Map<String, dynamic>> _shortQuestions = [];
  bool _isLoading = true;
  bool _isPublishing = false;

  @override
  void initState() {
    super.initState();
    _prepareData();
    _shortScoreController.text =
        (widget.resultData['short_score'] ?? 0).toString();
  }

  Future<void> _prepareData() async {
    try {
      // 1. Decode Full JSON Payload from Student
      _parsedPayload = jsonDecode(
        widget.resultData['responses_json'] ?? '{}',
      );

      // 2. Fetch Questions to display actual text
      final allQs = await QuizDatabase.instance
          .getQuestionsForQuiz(
            widget.resultData['quiz_id'],
          );

      // 3. Filter Short/Subjective questions
      _shortQuestions = allQs
          .where((q) => q['correct'] == 'TEXT')
          .toList();
    } catch (e) {
      debugPrint("Data Prep Error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- LOGIC: COMMIT TO LOCAL DB & PUBLISH TO FIREBASE ---
  Future<void> _commitAndPublish() async {
    setState(() => _isPublishing = true);

    int mcqScore = widget.resultData['mcq_score'] ?? 0;
    int manualScore =
        int.tryParse(_shortScoreController.text.trim()) ??
        0;
    int total = mcqScore + manualScore;

    try {
      // 1. UPDATE LOCAL SQLITE
      await ResultDatabase.instance
          .updateResult(widget.resultData['id'], {
            'short_score': manualScore,
            'total_marks': total,
            'status': 'Graded',
            'is_published': 1,
          });

      // 2. UPLOAD TO FIREBASE FIRESTORE
      // Unique Doc ID: QuizID_StudentID
      String docId =
          "${widget.resultData['quiz_id']}_${widget.resultData['student_id']}";

      await FirebaseFirestore.instance
          .collection('published_results')
          .doc(docId)
          .set({
            'quiz_id': widget.resultData['quiz_id'],
            'quiz_title': widget.resultData['quiz_title'],
            'subject':
                widget.resultData['subject'] ?? 'General',
            'student_id': widget.resultData['student_id'],
            'student_name':
                widget.resultData['student_name'],
            'total_marks': total,
            'max_marks': widget.resultData['max_marks'],
            'submission_time':
                widget.resultData['submission_time'],
            'published_at': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 15));

      _showSnackBar(
        "✅ CLOUD UPLINK SUCCESSFUL!",
        isError: false,
      );
      if (mounted) Navigator.pop(context);
    } on FirebaseException catch (e) {
      _showSnackBar(
        "❌ FIREBASE ERROR: ${e.message}",
        isError: true,
      );
    } catch (e) {
      _showSnackBar(
        "⚠️ CONNECTION ERROR: Check Internet & Hotspot status.",
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isPublishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: bgDark,
        elevation: 0,
        title: const Text(
          "Evaluation Terminal",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontSize: 18,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: emeraldGreen,
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        _buildSummaryCard(),
                        const SizedBox(height: 30),
                        _buildSectionLabel(
                          "SUBJECTIVE RESPONSES",
                        ),
                        const SizedBox(height: 15),

                        if (_shortQuestions.isEmpty)
                          const Text(
                            "No subjective answers found in this module.",
                            style: TextStyle(
                              color: Colors.white24,
                            ),
                          ),

                        ..._shortQuestions
                            .map(
                              (q) => _buildQuestionBlock(q),
                            )
                            .toList(),

                        const SizedBox(height: 30),
                        _buildSectionLabel(
                          "MANUAL MARKING UNIT",
                        ),
                        const SizedBox(height: 10),
                        _buildScoreInput(),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
                _buildBottomAction(),
              ],
            ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: emeraldGreen.withOpacity(0.1),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: emeraldGreen.withOpacity(0.1),
            child: Icon(Icons.person, color: emeraldGreen),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.resultData['student_name'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                Text(
                  "Auto Marks: ${widget.resultData['mcq_score']}",
                  style: TextStyle(
                    color: emeraldGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionBlock(Map<String, dynamic> q) {
    String qId = q['id'].toString();
    Map<String, dynamic> shortAnswers =
        _parsedPayload['short_answers'] ?? {};
    String studentAns =
        shortAnswers[qId] ?? "NO RESPONSE DETECTED";

    bool isMissing =
        studentAns == "NO RESPONSE DETECTED" ||
        studentAns.trim().isEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withOpacity(0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Q: ${q['question_text']}",
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: bgDark.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isMissing
                    ? criticalRed.withOpacity(0.2)
                    : emeraldGreen.withOpacity(0.2),
              ),
            ),
            child: Text(
              isMissing
                  ? "NO RESPONSE DETECTED"
                  : studentAns,
              style: TextStyle(
                color: isMissing
                    ? criticalRed.withOpacity(0.7)
                    : emeraldGreen.withOpacity(0.9),
                fontSize: 14,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreInput() {
    return TextField(
      controller: _shortScoreController,
      keyboardType: TextInputType.number,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 20,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: surfaceDark,
        labelText: "Final Subjective Marks",
        labelStyle: const TextStyle(
          color: Colors.white38,
          fontSize: 14,
        ),
        prefixIcon: Icon(
          Icons.edit_note_rounded,
          color: emeraldGreen,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: emeraldGreen),
        ),
      ),
    );
  }

  Widget _buildBottomAction() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 30),
      color: Colors.transparent,
      child: ElevatedButton(
        onPressed: _isPublishing ? null : _commitAndPublish,
        style: ElevatedButton.styleFrom(
          backgroundColor: emeraldGreen,
          foregroundColor: bgDark,
          disabledBackgroundColor: surfaceDark,
          minimumSize: const Size(double.infinity, 64),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 8,
          shadowColor: emeraldGreen.withOpacity(0.4),
        ),
        child: _isPublishing
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Color(0xFF0F172A),
                  strokeWidth: 3,
                ),
              )
            : const Text(
                "COMMIT & PUBLISH TO CLOUD",
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) => Text(
    label,
    style: TextStyle(
      color: emeraldGreen.withOpacity(0.7),
      fontSize: 10,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.5,
    ),
  );

  void _showSnackBar(
    String m, {
    bool isError = false,
  }) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        m,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      backgroundColor: isError ? criticalRed : surfaceDark,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(15),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
    ),
  );
}
