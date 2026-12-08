import 'package:flutter_test/flutter_test.dart';
import 'package:notenest/models/note.dart';
import 'package:notenest/utils/date_formatter.dart';

void main() {
  group('Note', () {
    const note = Note(
      id: 1,
      title: 'Groceries',
      content: 'Milk and eggs',
      createdAt: '2026-12-01T10:00:00.000',
      updatedAt: '2026-12-02T15:30:00.000',
      isPinned: true,
      color: 3,
    );

    test('round-trips through the SQLite map representation', () {
      final map = note.toMap();
      expect(map['id'], 1);
      expect(map['title'], 'Groceries');
      expect(map['isPinned'], 1); // stored as INTEGER
      expect(map['color'], 3);

      final restored = Note.fromMap(map);
      expect(restored.id, note.id);
      expect(restored.title, note.title);
      expect(restored.content, note.content);
      expect(restored.createdAt, note.createdAt);
      expect(restored.updatedAt, note.updatedAt);
      expect(restored.isPinned, isTrue);
      expect(restored.color, note.color);
    });

    test('insert maps omit the id so new rows are never overwritten', () {
      const fresh = Note(
        title: 'New',
        content: 'Body',
        createdAt: '2026-12-08T10:00:00.000',
        updatedAt: '2026-12-08T10:00:00.000',
      );
      expect(fresh.toMap().containsKey('id'), isFalse);
    });

    test('isBlank is true only when both fields are empty', () {
      const blank = Note(
        title: '   ',
        content: '\n\t',
        createdAt: 'x',
        updatedAt: 'y',
      );
      expect(blank.isBlank, isTrue);
      expect(note.isBlank, isFalse);
      const titleOnly = Note(
        title: 'Title',
        content: '',
        createdAt: 'x',
        updatedAt: 'y',
      );
      expect(titleOnly.isBlank, isFalse);
    });

    test('copyWith replaces only the requested fields', () {
      final updated = note.copyWith(
        content: 'Milk, eggs, bread',
        updatedAt: '2026-12-08T09:00:00.000',
        isPinned: false,
      );
      expect(updated.id, note.id);
      expect(updated.title, note.title);
      expect(updated.content, 'Milk, eggs, bread');
      expect(updated.createdAt, note.createdAt);
      expect(updated.updatedAt, '2026-12-08T09:00:00.000');
      expect(updated.isPinned, isFalse);
      expect(updated.color, note.color);
    });
  });

  group('DateFormatter', () {
    test('formats a valid ISO timestamp', () {
      final label = DateFormatter.lastUpdated('2020-05-04T14:05:00.000');
      expect(label, isNotEmpty);
      expect(label, contains('2020'));
      expect(label, contains(':')); // always includes a clock time
    });

    test('returns an empty string for malformed input', () {
      expect(DateFormatter.lastUpdated('not-a-date'), '');
      expect(DateFormatter.fullTimestamp(''), '');
    });
  });
}
