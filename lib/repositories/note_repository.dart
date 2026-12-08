import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/note.dart';

/// Data-access layer for notes.
///
/// All queries are parameterized and asynchronous. The repository never keeps
/// notes in memory as the source of truth - every read goes back to SQLite.
class NoteRepository {
  NoteRepository({DatabaseHelper? databaseHelper})
      : _helper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _helper;

  Future<Database> get _database => _helper.database;

  String get _table => DatabaseHelper.tableNotes;

  /// Inserts a new note and returns the auto-incremented id.
  Future<int> insertNote(Note note) async {
    final db = await _database;
    return db.insert(_table, note.toMap());
  }

  /// Returns every note, pinned first, then most recently updated first.
  Future<List<Note>> getAllNotes() async {
    final db = await _database;
    final rows = await db.query(_table, orderBy: 'isPinned DESC, updatedAt DESC');
    return rows.map(Note.fromMap).toList(growable: false);
  }

  /// Returns a single note by id, or `null` when it does not exist.
  Future<Note?> getNoteById(int id) async {
    final db = await _database;
    final rows = await db.query(
      _table,
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Note.fromMap(rows.first);
  }

  /// Updates the note matching [Note.id] in place (no duplicate rows).
  ///
  /// Returns the number of affected rows (0 when the note no longer exists).
  Future<int> updateNote(Note note) async {
    final id = note.id;
    if (id == null) {
      throw ArgumentError('Cannot update a note without an id.');
    }
    final db = await _database;
    return db.update(
      _table,
      note.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  /// Permanently deletes the note with [id]. Returns the number of deleted rows.
  Future<int> deleteNote(int id) async {
    final db = await _database;
    return db.delete(_table, where: 'id = ?', whereArgs: <Object?>[id]);
  }

  /// Case-insensitive search over title and content.
  ///
  /// An empty query returns all notes. Results keep the standard ordering:
  /// pinned notes first, then most recently updated.
  Future<List<Note>> searchNotes(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return getAllNotes();
    }
    final pattern = '%${_escapeLike(trimmed.toLowerCase())}%';
    final db = await _database;
    final rows = await db.rawQuery(
      '''
      SELECT * FROM $_table
      WHERE LOWER(title) LIKE ? ESCAPE '\\'
         OR LOWER(content) LIKE ? ESCAPE '\\'
      ORDER BY isPinned DESC, updatedAt DESC
      ''',
      <Object?>[pattern, pattern],
    );
    return rows.map(Note.fromMap).toList(growable: false);
  }

  /// Escapes LIKE wildcards so user input is matched literally.
  static String _escapeLike(String value) {
    return value
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }
}
