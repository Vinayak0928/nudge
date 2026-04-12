import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/memory.dart';

class MemoryDB {
  static Database? _db;

  static Future<Database> get db async {
    _db ??= await _init();
    return _db!;
  }

  static Future<Database> _init() async {
    final path = join(await getDatabasesPath(), 'nudge_memories.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, v) => db.execute('''
        CREATE TABLE memories (
          id        INTEGER PRIMARY KEY AUTOINCREMENT,
          title     TEXT NOT NULL,
          note      TEXT,
          imagePath TEXT NOT NULL,
          rating    INTEGER NOT NULL,
          date      TEXT NOT NULL
        )
      '''),
    );
  }

  static Future<int> insert(Memory m) async {
    final d = await db;
    return d.insert(
      'memories',
      m.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<Memory>> getAll() async {
    final d = await db;
    final rows = await d.query('memories', orderBy: 'date DESC');
    return rows.map(Memory.fromMap).toList();
  }

  static Future<void> delete(int id) async {
    final d = await db;
    await d.delete('memories', where: 'id = ?', whereArgs: [id]);
  }
}
