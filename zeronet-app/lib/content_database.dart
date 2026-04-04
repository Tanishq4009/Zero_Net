import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class ContentDatabase {
  static final ContentDatabase instance =
      ContentDatabase._init();
  static Database? _database;

  ContentDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('content.db');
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
    CREATE TABLE Lessons (
      content_id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL,
      subject TEXT,
      content_type TEXT NOT NULL,
      content_data TEXT NOT NULL,
      notes TEXT,
      sync_status INTEGER DEFAULT 0
    )
  ''');
  }

  // --- 2. INSERT LESSON (For Student Side - Cloud Download) ---
  Future<int> insertLesson(
    Map<String, dynamic> lessonData,
  ) async {
    final db = await instance.database;

    return await db.insert('Lessons', {
      'title': lessonData['title'] ?? 'Untitled Node',
      'subject': lessonData['subject'] ?? 'General',
      'content_type': lessonData['content_type'] ?? 'TEXT',
      'content_data': lessonData['content_data'] ?? '',
      'notes': lessonData['notes'] ?? '',
      'sync_status':
          1, // Cloud se aaya hai toh already synced hai
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // --- 3. SAVE FULL LESSON (For Teacher Side - Local Creation) ---
  Future<int> saveFullLesson({
    required String title,
    required String subject,
    required String filePath,
    required String type,
    required String notes,
  }) async {
    final db = await instance.database;

    print("DB: Archiving $title to local storage...");

    return await db.insert('Lessons', {
      'title': title,
      'subject': subject,
      'content_type': type,
      'content_data': filePath,
      'notes': notes,
      'sync_status': 0, // Awaiting Cloud Sync
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // --- 4. FETCH METHODS ---
  Future<List<Map<String, dynamic>>>
  getAllLessonsWithContent() async {
    final db = await instance.database;
    return await db.query(
      'Lessons',
      orderBy: 'content_id DESC',
    );
  }

  Future<List<Map<String, dynamic>>>
  getUnsyncedData() async {
    final db = await instance.database;
    return await db.query(
      'Lessons',
      where: 'sync_status = ?',
      whereArgs: [0],
    );
  }

  // --- 5. MAINTENANCE METHODS ---
  Future<int> updateSyncStatus(int id) async {
    final db = await instance.database;
    return await db.update(
      'Lessons',
      {'sync_status': 1},
      where: 'content_id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteLesson(int id) async {
    final db = await instance.database;
    return await db.delete(
      'Lessons',
      where: 'content_id = ?',
      whereArgs: [id],
    );
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
