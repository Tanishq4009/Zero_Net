import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:zero_net_final/quiz_database.dart';
import 'package:zero_net_final/result_database.dart';

class ManualGradingScreen extends StatefulWidget {
  final Map<String, dynamic>
  resultData; // 'student_results' table ki row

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
  // MATRIX THEME COLORS
  final Color bgDark = const Color(0xFF0F172A);
  final Color surfaceDark = const Color(0xFF1E293B);
  final Color emeraldGreen = const Color(0xFF10B981);

  final TextEditingController _shortScoreController =
      TextEditingController();
  Map<String, dynamic> _responses = {};
  List<Map<String, dynamic>> _shortQuestions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _prepareData();
    // Agar pehle se grading ho chuki hai toh purane marks dikhao
    _shortScoreController.text =
        (widget.resultData['short_score'] ?? 0).toString();
  }

  Future<void> _prepareData() async {
    // 1. Parse Responses JSON
    _responses = jsonDecode(
      widget.resultData['responses_json'] ?? '{}',
    );

    // 2. Fetch original questions to show Question Text
    final allQs = await QuizDatabase.instance
        .getQuestionsForQuiz(widget.resultData['quiz_id']);

    // 3. Filter only Short Answer questions (jinka correct == 'TEXT')
    _shortQuestions = allQs
        .where((q) => q['correct'] == 'TEXT')
        .toList();

    setState(() => _isLoading = false);
  }

  // --- LOGIC: SAVE MARKS ---
  Future<void> _saveFinalMarks() async {
    int mcqScore = widget.resultData['mcq_score'] ?? 0;
    int manualScore =
        int.tryParse(_shortScoreController.text.trim()) ??
        0;
    int total = mcqScore + manualScore;

    await ResultDatabase.instance
        .updateResult(widget.resultData['id'], {
          'short_score': manualScore,
          'total_marks': total,
          'status': 'Graded',
        });

    _showSnackBar(
      "DATA ARCHIVED: Marks updated for ${widget.resultData['student_name']}",
    );
    if (mounted) Navigator.pop(context);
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
          : SingleChildScrollView(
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
                      "No short answers to evaluate.",
                      style: TextStyle(
                        color: Colors.white24,
                      ),
                    ),

                  ..._shortQuestions
                      .map((q) => _buildQuestionBlock(q))
                      .toList(),

                  const SizedBox(height: 30),
                  _buildSectionLabel("MANUAL MARKING UNIT"),
                  const SizedBox(height: 10),
                  _buildScoreInput(),
                  const SizedBox(
                    height: 100,
                  ), // Spacing for bottom button
                ],
              ),
            ),
      bottomSheet: _buildBottomAction(),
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
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: emeraldGreen,
                child: const Icon(
                  Icons.person,
                  color: Colors.black,
                ),
              ),
              const SizedBox(width: 15),
              Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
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
                    "Node ID: ${widget.resultData['student_id']}",
                    style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 30, color: Colors.white10),
          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "MCQ SCORE (AUTO):",
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                "${widget.resultData['mcq_score']}",
                style: TextStyle(
                  color: emeraldGreen,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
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
    String studentAns =
        _responses[qId] ?? "NO RESPONSE DETECTED";

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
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
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: surfaceDark,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              studentAns,
              style: TextStyle(
                color: emeraldGreen.withOpacity(0.9),
                fontSize: 13,
                fontStyle: FontStyle.italic,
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
      ),
      decoration: InputDecoration(
        filled: true,
        fillColor: surfaceDark,
        hintText: "Enter marks for short answers...",
        hintStyle: const TextStyle(color: Colors.white12),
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
      padding: const EdgeInsets.all(20),
      color: bgDark,
      child: ElevatedButton(
        onPressed: _saveFinalMarks,
        style: ElevatedButton.styleFrom(
          backgroundColor: emeraldGreen,
          foregroundColor: bgDark,
          minimumSize: const Size(double.infinity, 60),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          elevation: 8,
          shadowColor: emeraldGreen.withOpacity(0.3),
        ),
        child: const Text(
          "COMMIT EVALUATION",
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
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

  void _showSnackBar(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(m),
          backgroundColor: surfaceDark,
          behavior: SnackBarBehavior.floating,
        ),
      );
}
