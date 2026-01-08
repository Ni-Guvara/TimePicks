import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path_lib;
import '../models/record_model.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();

  factory DatabaseService() {
    return _instance;
  }

  DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = path_lib.join(databasePath, 'readcore.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE records (
            id TEXT PRIMARY KEY,
            text TEXT NOT NULL,
            audioPath TEXT,
            createdAt INTEGER NOT NULL,
            updatedAt INTEGER,
            duration REAL NOT NULL
          )
        ''');
      },
    );
  }

  // 插入记录
  Future<void> insertRecord(RecordModel record) async {
    final db = await database;
    await db.insert(
      'records',
      record.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // 查询所有记录（按创建时间倒序）
  Future<List<RecordModel>> getAllRecords() async {
    final db = await database;
    final maps = await db.query(
      'records',
      orderBy: 'createdAt DESC',
    );
    return [for (final map in maps) RecordModel.fromMap(map)];
  }

  // 按ID查询记录
  Future<RecordModel?> getRecordById(String id) async {
    final db = await database;
    final maps = await db.query(
      'records',
      where: 'id = ?',
      whereArgs: [id],
    );
    return maps.isEmpty ? null : RecordModel.fromMap(maps.first);
  }

  // 更新记录
  Future<void> updateRecord(RecordModel record) async {
    final db = await database;
    await db.update(
      'records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  // 删除记录
  Future<void> deleteRecord(String id) async {
    final db = await database;
    await db.delete(
      'records',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // 搜索记录（按文本内容）
  Future<List<RecordModel>> searchRecords(String query) async {
    final db = await database;
    final maps = await db.query(
      'records',
      where: 'text LIKE ?',
      whereArgs: ['%$query%'],
      orderBy: 'createdAt DESC',
    );
    return [for (final map in maps) RecordModel.fromMap(map)];
  }

  // 清空所有记录
  Future<void> deleteAllRecords() async {
    final db = await database;
    await db.delete('records');
  }

  // 获取统计信息
  Future<Map<String, dynamic>> getStatistics() async {
    final db = await database;
    final totalCount = Sqflite.firstIntValue(
            await db.rawQuery('SELECT COUNT(*) FROM records')) ??
        0;

    final totalDuration =
        await db.rawQuery('SELECT SUM(duration) as total FROM records');

    final total = totalDuration.isNotEmpty
        ? (totalDuration[0]['total'] as num?)?.toDouble() ?? 0.0
        : 0.0;

    return {
      'totalRecords': totalCount,
      'totalDuration': total,
    };
  }
}
