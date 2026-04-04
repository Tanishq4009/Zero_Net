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
      _parsedPayload = jsonDecode(
        widget.resultData['responses_json'] ?? '{}',
      );
      final allQs = await QuizDatabase.instance
          .getQuestionsForQuiz(
            widget.resultData['quiz_id'],
          );
      _shortQuestions = allQs
          .where((q) => q['correct'] == 'TEXT')
          .toList();
    } catch (e) {
      debugPrint("Data Prep Error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- 🔥 LOGIC: VALIDATE, COMMIT & PUBLISH 🔥 ---
  Future<void> _commitAndPublish() async {
    int mcqScore = widget.resultData['mcq_score'] ?? 0;
    int maxAllowed = widget.resultData['max_marks'] ?? 100;
    int manualScore =
        int.tryParse(_shortScoreController.text.trim()) ??
        0;
    int total = mcqScore + manualScore;

    // 🛑 VALIDATION: Marks limit check
    if (total > maxAllowed) {
      _showSnackBar(
        "❌ OVERFLOW: Total marks ($total) cannot exceed Max Marks ($maxAllowed)",
        isError: true,
      );
      return;
    }

    setState(() => _isPublishing = true);

    try {
      // 1. UPDATE LOCAL SQLITE (Mark as Graded)
      await ResultDatabase.instance
          .updateResult(widget.resultData['id'], {
            'short_score': manualScore,
            'total_marks': total,
            'status': 'Graded',
            'is_published': 1,
          });

      // 2. UPLOAD TO FIREBASE (Student will pull from here)
      String docId =
          "${widget.resultData['quiz_id']}_${widget.resultData['student_id']}";

      await FirebaseFirestore.instance
          .collection('published_results')
          .doc(docId)
          .set({
            'quiz_id': widget.resultData['quiz_id'],
            'quiz_title':
                widget.resultData['quiz_title'] ??
                "Quiz Module",
            'subject':
                widget.resultData['subject'] ?? 'General',
            'student_id': widget.resultData['student_id'],
            'student_name':
                widget.resultData['student_name'],
            'total_marks': total,
            'max_marks': maxAllowed,
            'submission_time':
                widget.resultData['submission_time'],
            'published_at': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 15));

      _showSnackBar(
        "✅ CLOUD UPLINK SUCCESSFUL: Results Published.",
      );
      if (mounted)
        Navigator.pop(
          context,
          true,
        ); // Return true to refresh list
    } catch (e) {
      _showSnackBar(
        "⚠️ CONNECTION ERROR: Check Uplink status.",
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
                          "STUDENT RESPONSES (SUBJECTIVE)",
                        ),
                        const SizedBox(height: 15),
                        if (_shortQuestions.isEmpty)
                          const Text(
                            "No subjective answers to grade.",
                            style: TextStyle(
                              color: Colors.white24,
                              fontSize: 12,
                            ),
                          ),
                        ..._shortQuestions
                            .map(
                              (q) => _buildQuestionBlock(q),
                            )
                            .toList(),
                        const SizedBox(height: 30),
                        _buildSectionLabel(
                          "MANUAL GRADING UNIT",
                        ),
                        const SizedBox(height: 12),
                        _buildScoreInput(),
                        const SizedBox(height: 10),
                        Text(
                          "Note: Auto-calculated MCQ marks (${widget.resultData['mcq_score']}) will be added to this score.",
                          style: const TextStyle(
                            color: Colors.white24,
                            fontSize: 10,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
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
            child: Icon(
              Icons.assignment_ind_rounded,
              color: emeraldGreen,
            ),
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
                  "Quiz: ${widget.resultData['quiz_title']}",
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              Text(
                "${widget.resultData['mcq_score']}",
                style: TextStyle(
                  color: emeraldGreen,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
              const Text(
                "MCQ",
                style: TextStyle(
                  color: Colors.white24,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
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
        shortAnswers[qId] ?? "--- NO RESPONSE ---";

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceDark,
        borderRadius: BorderRadius.circular(20),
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
          const SizedBox(height: 15),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: bgDark.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: emeraldGreen.withOpacity(0.1),
              ),
            ),
            child: SelectableText(
              studentAns,
              style: TextStyle(
                color: emeraldGreen.withOpacity(0.9),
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
        fontSize: 24,
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: surfaceDark,
        hintText: "Enter marks...",
        hintStyle: const TextStyle(color: Colors.white10),
        labelText:
            "Short Answer Marks (Out of ${widget.resultData['max_marks'] - widget.resultData['mcq_score']})",
        labelStyle: const TextStyle(
          color: Colors.white38,
          fontSize: 12,
        ),
        prefixIcon: const Icon(
          Icons.plus_one_rounded,
          color: Colors.orangeAccent,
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
      child: ElevatedButton(
        onPressed: _isPublishing ? null : _commitAndPublish,
        style: ElevatedButton.styleFrom(
          backgroundColor: emeraldGreen,
          foregroundColor: bgDark,
          minimumSize: const Size(double.infinity, 64),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 8,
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
                "FINALIZE & PUBLISH",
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
            ? criticalRed
            : surfaceDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
