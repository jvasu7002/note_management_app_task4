/// Data model for a single note stored in the `notes` SQLite table.
///
/// Timestamps are stored as ISO-8601 strings so that they sort
/// lexicographically in the same order as chronologically, which lets the
/// repository order notes with a plain `ORDER BY` clause.
class Note {
  const Note({
    this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.isPinned = false,
    this.color = 0,
  });

  /// Creates a [Note] from a row of the `notes` table.
  factory Note.fromMap(Map<String, Object?> map) {
    return Note(
      id: map['id'] as int?,
      title: map['title'] as String,
      content: map['content'] as String,
      createdAt: map['createdAt'] as String,
      updatedAt: map['updatedAt'] as String,
      isPinned: ((map['isPinned'] as int?) ?? 0) != 0,
      color: (map['color'] as int?) ?? 0,
    );
  }

  /// Primary key. `null` for notes that have not been inserted yet.
  final int? id;

  final String title;
  final String content;

  /// ISO-8601 creation timestamp.
  final String createdAt;

  /// ISO-8601 timestamp of the last modification.
  final String updatedAt;

  /// Whether the note is pinned to the top of the list.
  final bool isPinned;

  /// Index into the NoteNest color palette (0 = default).
  final int color;

  /// Row representation used for SQLite inserts/updates.
  ///
  /// The `id` entry is only included when it is known, so an insert never
  /// overwrites an existing record and an update always targets one row.
  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'title': title,
      'content': content,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'isPinned': isPinned ? 1 : 0,
      'color': color,
    };
  }

  /// Returns a copy of this note with the provided fields replaced.
  Note copyWith({
    int? id,
    String? title,
    String? content,
    String? createdAt,
    String? updatedAt,
    bool? isPinned,
    int? color,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isPinned: isPinned ?? this.isPinned,
      color: color ?? this.color,
    );
  }

  /// True when both the title and the content are empty/whitespace.
  ///
  /// Blank notes are rejected by the editor before they reach the database.
  bool get isBlank => title.trim().isEmpty && content.trim().isEmpty;

  /// Single-line friendly preview shown on note cards.
  String get preview => content.trim();

  @override
  String toString() => 'Note(id: $id, title: $title, pinned: $isPinned)';
}
