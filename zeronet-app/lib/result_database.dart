import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class ResultDatabase {
  static final ResultDatabase instance =
      ResultDatabase._init();
  static Database? _database;

  ResultDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('results.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
  CREATE TABLE student_results (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    quiz_id INTEGER,
    student_id TEXT,
    student_name TEXT,
    mcq_score INTEGER,
    short_score INTEGER, -- Teacher manually fill karegi
    total_marks INTEGER,
    status TEXT, -- 'Pending' or 'Graded'
    is_published INTEGER DEFAULT 0, -- 0: Hidden, 1: Visible to Student
    responses_json TEXT, -- Poora JSON yahan store hoga
    submission_time TEXT
  )
''');
  }

  Future<void> updateResult(
    int id,
    Map<String, dynamic> data,
  ) async {
    final db = await instance.database;
    await db.update(
      'student_results',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Map<String, dynamic>>> getPublishedResults(
    String studentId,
  ) async {
    final db = await instance.database;

    // Sirf wahi results jo 'Published' hain aur is student ke hain
    return await db.query(
      'student_results',
      where: 'student_id = ? AND is_published = 1',
      whereArgs: [studentId],
      orderBy:
          'submission_time DESC', // Latest pehle dikhega
    );
  }

  Future<int> insertResult(
    Map<String, dynamic> result,
  ) async {
    final db = await instance.database;
    return await db.insert('student_results', result);
  }

  Future<List<Map<String, dynamic>>> getResultsForQuiz(
    int quizId,
  ) async {
    final db = await instance.database;
    return await db.query(
      'student_results',
      where: 'quiz_id = ?',
      whereArgs: [quizId],
    );
  }
}
