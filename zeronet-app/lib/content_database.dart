import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class ContentDatabase {
  static final ContentDatabase instance =
      ContentDatabase._constructor();
  ContentDatabase._constructor();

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
      'ZeroNet_Content.db',
    );

    return await openDatabase(
      databasePath,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        // Lessons Table
        await db.execute('''
          CREATE TABLE Lessons (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            subject TEXT NOT NULL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
          )
        ''');

        // LessonContent Table
        await db.execute('''
          CREATE TABLE LessonContent (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            lesson_id INTEGER, 
            content_type TEXT, 
            file_path TEXT,    
            notes TEXT,
            sync_status INTEGER DEFAULT 0, 
            FOREIGN KEY (lesson_id) REFERENCES Lessons (id) ON DELETE CASCADE
          )
        ''');

        // Quizzes & Questions Tables
        await db.execute('''
          CREATE TABLE Quizzes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            lesson_id INTEGER,
            title TEXT,
            subject TEXT,
            FOREIGN KEY (lesson_id) REFERENCES Lessons (id) ON DELETE CASCADE
          )
        ''');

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

  // SAVE
  Future<void> saveFullLesson({
    required String title,
    required String subject,
    String? filePath,
    required String type,
    required String notes,
  }) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      int lessonId = await txn.insert('Lessons', {
        'title': title,
        'subject': subject,
      });
      await txn.insert('LessonContent', {
        'lesson_id': lessonId,
        'content_type': type,
        'file_path': filePath ?? "",
        'notes': notes,
        'sync_status': 0,
      });
    });
  }

  // FETCH ALL (For Library)
  Future<List<Map<String, dynamic>>>
  getAllLessonsWithContent() async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT 
        L.id, L.title, L.subject, L.created_at,
        LC.id as content_id, LC.file_path, LC.content_type, LC.notes, LC.sync_status
      FROM Lessons L
      INNER JOIN LessonContent LC ON L.id = LC.lesson_id
      ORDER BY L.created_at DESC
    ''');
  }

  // FETCH UNSYNCED (For Sync Screen)
  Future<List<Map<String, dynamic>>>
  getUnsyncedData() async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT 
        LC.id as content_id, LC.file_path, LC.content_type,
        L.title as lesson_title, L.subject as lesson_subject
      FROM LessonContent LC
      INNER JOIN Lessons L ON LC.lesson_id = L.id
      WHERE LC.sync_status = 0
    ''');
  }

  // UPDATE & DELETE
  Future<void> updateSyncStatus(int contentId) async {
    final db = await instance.database;
    await db.update(
      'LessonContent',
      {'sync_status': 1},
      where: 'id = ?',
      whereArgs: [contentId],
    );
  }

  Future<void> deleteLesson(int lessonId) async {
    final db = await instance.database;
    await db.delete(
      'Lessons',
      where: 'id = ?',
      whereArgs: [lessonId],
    );
  }
}
