import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:zero_net_final/Teacher/question_class.dart';

class QuizDatabase {
  static final QuizDatabase instance =
      QuizDatabase._constructor();
  QuizDatabase._constructor();
  static Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await getDatabase();
    return _db!;
  }

  Future<Database> getDatabase() async {
    final databaseDirPath = await getDatabasesPath();
    final databasePath = join(
      databaseDirPath,
      'QuizDatabase.db',
    );

    return await openDatabase(
      databasePath,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute(
          'CREATE TABLE Quizzes (id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, subject TEXT)',
        );
        await db.execute('''
          CREATE TABLE Questions (
            id INTEGER PRIMARY KEY AUTOINCREMENT, 
            quiz_id INTEGER, 
            question_text TEXT, 
            optA TEXT, optB TEXT, optC TEXT, optD TEXT, 
            correct TEXT,
            FOREIGN KEY (quiz_id) REFERENCES Quizzes (id) ON DELETE CASCADE
          )
        ''');
      },
    );
  }

  // Naya Quiz Insert karna
  Future<int> insertQuiz(
    String title,
    String subject,
  ) async {
    final db = await database;
    int id = await db.insert('Quizzes', {
      'title': title,
      'subject': subject,
    });
    print(
      '--- DB: New Quiz Registered [ID: $id, Title: $title] ---',
    );
    return id;
  }

  // Question Insert karna
  Future<void> addQuestion(QuizQuestion content) async {
    final db = await database;
    await db.insert('Questions', content.toMap());
    print(
      '--- DB: Question added to Quiz ID: ${content.quizId} ---',
    );
  }

  // Terminal par poora data print karne ke liye
  Future<void> printFullDatabase() async {
    final db = await database;
    final List<Map<String, dynamic>> quizzes = await db
        .query('Quizzes');

    print(
      '\n================= TERMINAL DATA PRINT =================',
    );
    if (quizzes.isEmpty) {
      print('Database is currently empty.');
    }

    for (var quiz in quizzes) {
      print('\nQUIZ: ${quiz['title']} (ID: ${quiz['id']})');
      final List<Map<String, dynamic>> questions = await db
          .query(
            'Questions',
            where: 'quiz_id = ?',
            whereArgs: [quiz['id']],
          );

      for (var q in questions) {
        print(
          '  -> Q: ${q['question_text']} | Correct: ${q['correct']}',
        );
      }
    }
    print(
      '\n=======================================================\n',
    );
  }

  // Testing ke liye: IDs reset karne ke liye table clear karo
  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('Questions');
    await db.delete('Quizzes');
    await db.execute(
      "DELETE FROM sqlite_sequence WHERE name='Questions' OR name='Quizzes'",
    );
    print(
      '--- DB: Database cleared and IDs reset to 1 ---',
    );
  }

  Future<List<Map<String, dynamic>>> getQuizzes() async {
    final db = await database;

    // rawQuery use kar rahe hain taaki count bhi mil jaye
    final List<Map<String, dynamic>> result = await db
        .rawQuery('''
      SELECT 
        Quizzes.id, 
        Quizzes.title, 
        Quizzes.subject, 
        COUNT(Questions.id) as questions_count
      FROM Quizzes
      LEFT JOIN Questions ON Quizzes.id = Questions.quiz_id
      GROUP BY Quizzes.id
    ''');

    return result;
  }

  // Kisi specific Quiz ke questions fetch karne ke liye (Hosting ke waqt kaam aayega)
  Future<List<Map<String, dynamic>>> getQuestionsForQuiz(
    int quizId,
  ) async {
    final db = await database;
    return await db.query(
      'Questions',
      where: 'quiz_id = ?',
      whereArgs: [quizId],
    );
  }
}
