import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Owns the single SQLite connection used by NoteNest.
///
/// The database file is named `notenest.db` and lives in the platform's
/// databases directory (on Android this resolves to
/// `/data/data/<app-id>/databases/notenest.db`).
class DatabaseHelper {
  DatabaseHelper._();

  /// Singleton so every screen works against the same connection.
  static final DatabaseHelper instance = DatabaseHelper._();

  static const String databaseName = 'notenest.db';
  static const String tableNotes = 'notes';
  static const int databaseVersion = 1;

  static const String _createNotesTable = '''
    CREATE TABLE $tableNotes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL,
      content TEXT NOT NULL,
      createdAt TEXT NOT NULL,
      updatedAt TEXT NOT NULL,
      isPinned INTEGER DEFAULT 0,
      color INTEGER DEFAULT 0
    )
  ''';

  Database? _database;
  Future<Database>? _opening;

  /// Returns the shared database, opening it on first use.
  ///
  /// Concurrent callers await the same open operation so the database is
  /// only created once.
  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    final pending = _opening;
    if (pending != null) {
      return pending;
    }
    final opening = _open();
    _opening = opening;
    try {
      final db = await opening;
      _database = db;
      return db;
    } finally {
      _opening = null;
    }
  }

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), databaseName);
    return openDatabase(
      path,
      version: databaseVersion,
      onCreate: (db, version) async {
        await db.execute(_createNotesTable);
      },
      onConfigure: (db) async {
        // Fail fast on malformed SQL instead of silently ignoring errors.
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  /// Closes the connection (mainly useful for tests and graceful shutdown).
  Future<void> close() async {
    final db = _database;
    _database = null;
    await db?.close();
  }
}
