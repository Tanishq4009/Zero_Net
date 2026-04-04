class QuizQuestion {
  final int? id;
  final int quizId;
  final String text;
  final String optA, optB, optC, optD;
  final String correct;

  QuizQuestion({
    this.id,
    required this.quizId,
    required this.text,
    required this.optA,
    required this.optB,
    required this.optC,
    required this.optD,
    required this.correct,
  });

  // DB mein data bhejne ke liye
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'quiz_id': quizId,
      'question_text': text,
      'optA': optA,
      'optB': optB,
      'optC': optC,
      'optD': optD,
      'correct': correct,
    };
  }

  // DB se data nikaalne ke liye
  factory QuizQuestion.fromMap(Map<String, dynamic> map) {
    return QuizQuestion(
      id: map['id'],
      quizId: map['quiz_id'],
      text: map['question_text'],
      optA: map['optA'],
      optB: map['optB'],
      optC: map['optC'],
      optD: map['optD'],
      correct: map['correct'],
    );
  }
}
