import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class LocalDatabaseService {
  static Database? _database;

  static const String _dbName = 'icare_local.db';
  static const String _tableHistory = 'riwayat_lokal';

  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  static Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = join(dbPath, _dbName);

    return openDatabase(
      fullPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableHistory (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            judul TEXT NOT NULL,
            tinggi_air_cm REAL NOT NULL,
            debit_air_lpm REAL NOT NULL,
            durasi TEXT NOT NULL,
            pompa_menyala INTEGER NOT NULL,
            mode_otomatis INTEGER NOT NULL,
            timestamp_ms INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  /// Simpan satu catatan riwayat pompa/sensor ke SQLite
  static Future<int> insertHistoryLog({
    required String title,
    required double waterLevelCm,
    required double waterFlowLpm,
    required String durationLabel,
    required bool isPumpOn,
    required bool isAutoMode,
    int? timestampMs,
  }) async {
    final db = await database;
    return db.insert(
      _tableHistory,
      {
        'judul': title,
        'tinggi_air_cm': waterLevelCm,
        'debit_air_lpm': waterFlowLpm,
        'durasi': durationLabel,
        'pompa_menyala': isPumpOn ? 1 : 0,
        'mode_otomatis': isAutoMode ? 1 : 0,
        'timestamp_ms': timestampMs ?? DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Ambil seluruh daftar riwayat lokal terbaru
  static Future<List<Map<String, Object?>> > getAllHistoryLogs({
    int limit = 50,
  }) async {
    final db = await database;
    return db.query(
      _tableHistory,
      orderBy: 'timestamp_ms DESC',
      limit: limit,
    );
  }

  /// Ambil 1 data terakhir untuk cache tampilan awal sebelum Firebase terhubung
  static Future<Map<String, Object?>?> getLatestSnapshot() async {
    final db = await database;
    final rows = await db.query(
      _tableHistory,
      orderBy: 'timestamp_ms DESC',
      limit: 1,
    );
    return rows.isNotEmpty ? rows.first : null;
  }

  /// Hitung total record yang tersimpan di SQLite
  static Future<int> getHistoryCount() async {
    final db = await database;
    final result =
        await db.rawQuery('SELECT COUNT(*) as total FROM $_tableHistory');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Bersihkan seluruh catatan riwayat di SQLite
  static Future<void> clearAllLogs() async {
    final db = await database;
    await db.delete(_tableHistory);
  }
}