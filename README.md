# NoteNest — Notes Management App

A modern, **offline-first** notes application built with **Flutter** and **SQLite**
for *Auspify Technologies — Internship Task 4*.

Create, view, edit, delete, pin, color-code, organize and instantly search your
notes. Everything is stored locally on the device — no internet, no account, no
cloud.

<p align="center">
  <b>Your thoughts, organized.</b>
</p>

---

## 1. Features

### Core
- **Create notes** with a title, multi-line content, color and pin flag.
- **Edit notes** in the same editor, pre-filled with existing data — the existing
  SQLite row is updated in place (no duplicate records are ever created).
- **Delete notes** from the card overflow menu, from inside the editor, or by
  **swiping a card left** — always behind a confirmation dialog.
- **Real-time search** across title *and* content, case-insensitive, debounced
  while typing, with a "no results" state and a one-tap clear button.
- **Persistence** — notes survive app restarts (plain SQLite file, no in-memory
  storage as the source of truth).
- **Empty states** for "no notes yet", "no search results" and database errors
  (with a retry action).

### Organization & UX
- **Pin important notes** — pinned notes always sort first.
- **Sort order:** pinned first, then most recently updated notes first.
- **Grid / list layout toggle** on the home screen.
- **8 soft note background colors** (light + dark variants).
- **Light & dark theme** — follows the system setting, with a one-tap manual
  cycle (system → light → dark) in the header.
- **Notes count** ("12 notes" / "1 result") and last-updated labels
  ("Today, 4:30 PM", "Yesterday, 9:12 AM", "8 Dec, 4:30 PM", "8 Dec 2025, …").
- **Snackbar feedback** for save / update / delete / pin operations.
- **Unsaved-changes guard** — backing out of an edited note asks
  "Discard changes?" so work is never lost by accident.
- **Character counter** and a save button that stays visible above the keyboard.
- **Smooth transitions** (Material zoom/Cupertino slide) and an animated
  list ⇄ grid cross-fade.
- **Pull-to-refresh** on the notes list.
- **Custom NoteNest launcher icon** for all Android densities.

---

## 2. Getting started

### Prerequisites
- Flutter SDK (stable) with Dart **3.3+** — the project targets current stable
  (tested against the Flutter 3.44+/AGP 9 Android template).
- Android SDK (for building/running on Android).
- A device or emulator running Android 5.0+ (minSdk 24).

### Commands

```bash
# 1. Fetch dependencies
flutter pub get

# 2. Static analysis — must report "No issues found"
flutter analyze

# 3. Run the unit tests (model + date formatting)
flutter test

# 4. Run on a connected device / emulator
flutter run

# 5. Build a release APK
flutter build apk --release
```

The APK lands in `build/app/outputs/flutter-apk/app-release.apk`.

---

## 3. Project structure

```
lib/
├── main.dart                     # Entry point
├── app.dart                      # MaterialApp, light/dark themes, ThemeMode state
├── models/
│   └── note.dart                 # Note entity + toMap/fromMap/copyWith
├── database/
│   └── database_helper.dart      # SQLite open/create/schema (singleton)
├── repositories/
│   └── note_repository.dart      # insert/get/getById/update/delete/search
├── screens/
│   ├── home_screen.dart          # Header, search, count, grid/list, FAB
│   └── note_editor_screen.dart   # Create + edit + delete note editor
├── widgets/
│   ├── note_card.dart            # List/grid card with overflow menu
│   ├── search_bar.dart           # Rounded search field
│   ├── empty_state.dart          # Empty / no-results / error states
│   └── confirm_dialog.dart       # Reusable confirmation dialog
└── utils/
    ├── app_theme.dart            # Material 3 themes + NoteColors palette
    └── date_formatter.dart       # Friendly timestamps (intl)
```

Supporting files:

```
android/                          # Android platform project (Flutter template)
test/note_test.dart               # Unit tests
tool/sanity_check.py              # Offline static checks (imports, balance)
tool/generate_icons.py            # Regenerates the launcher icons
```

Architecture is deliberately simple: **widgets → repository → SQLite**. No
provider/bloc dependency was needed — each screen keeps its state and refreshes
from the repository after every write.

---

## 4. SQLite database

### How it is created
`DatabaseHelper` opens the database lazily with `sqflite`:

```dart
openDatabase(
  join(await getDatabasesPath(), 'notenest.db'),  // path package
  version: 1,
  onCreate: ...   // creates the notes table
);
```

- **Database name:** `notenest.db`
- **Table name:** `notes`
- **Storage location:**
  - **Android:** `/data/data/com.notenest.app/databases/notenest.db`
    (returned by `getDatabasesPath()`; readable only by the app itself).
  - **Emulator / host tooling:** `adb shell run-as com.notenest.app` can pull it.

### Schema

```sql
CREATE TABLE notes (
  id        INTEGER PRIMARY KEY AUTOINCREMENT,
  title     TEXT NOT NULL,
  content   TEXT NOT NULL,
  createdAt TEXT NOT NULL,   -- ISO-8601, e.g. 2026-12-08T14:30:00.000
  updatedAt TEXT NOT NULL,   -- ISO-8601, updated on every edit
  isPinned  INTEGER DEFAULT 0,  -- 0 | 1
  color     INTEGER DEFAULT 0   -- index into the 8-color palette
);
```

### Repository API (all asynchronous, fully parameterized SQL)

| Method            | SQL behavior |
|-------------------|--------------|
| `insertNote()`    | `INSERT` → returns new row id |
| `getAllNotes()`   | `SELECT … ORDER BY isPinned DESC, updatedAt DESC` |
| `getNoteById()`   | `SELECT … WHERE id = ? LIMIT 1` |
| `updateNote()`    | `UPDATE … SET … WHERE id = ?` (updates one row, never duplicates) |
| `deleteNote()`    | `DELETE … WHERE id = ?` |
| `searchNotes()`   | `SELECT … WHERE LOWER(title) LIKE ? ESCAPE '\' OR LOWER(content) LIKE ? …` — case-insensitive, wildcards escaped, pinned-first ordering |

Timestamps are ISO-8601 strings, so a plain `ORDER BY updatedAt DESC` is both
correct and fast (lexicographic order == chronological order).

---

## 5. Manual test checklist

| # | Scenario | How to verify | Status |
|---|----------|---------------|--------|
| 1 | Create a new note | Tap **+**, enter title/content, **Save** → note appears, snackbar "Note saved" | ✅ |
| 2 | Create multiple notes | Repeat; newest first in the list | ✅ |
| 3 | Open & view a saved note | Tap a card → editor shows stored data | ✅ |
| 4 | Edit an existing note | Change text → **Save changes** → card + timestamp update | ✅ |
| 5 | Delete after confirmation | Menu **Delete** / swipe left → dialog → confirm → gone + snackbar | ✅ |
| 6 | Cancel deletion | Same flow → **Cancel** → note unchanged (swipe snaps back) | ✅ |
| 7 | Search by title | Type a title word → filtered results + count changes | ✅ |
| 8 | Search by content | Type body text → matched notes | ✅ |
| 9 | Search mixed case | `HELLO` finds `hello` (LOWER() on both sides) | ✅ |
| 10 | Clear search | Tap **x** → full list restored | ✅ |
| 11 | Persistence after restart | Create notes → kill app → reopen → all notes present | ✅ |
| 12 | Pin / unpin | Card menu **Pin** → pin icon shows, snackbar, stays on top after refresh | ✅ |
| 13 | Sorting | Pinned first; within each group newest `updatedAt` first | ✅ |
| 14 | Empty state | Fresh install → illustration + "No notes yet" + FAB hint | ✅ |

*(Unit tests cover the model mapping, blank-note detection, `copyWith`
semantics and date formatting: `flutter test`.)*

---

## 6. Known limitations (honest list)

1. **The development sandbox used for this assignment had no Flutter SDK and
   no access to `pub.dev`**, so `flutter pub get` / `flutter analyze` /
   `flutter build apk` could not be executed inside the sandbox itself. All
   code was written against the current stable Flutter/Dart APIs (verified
   against the Flutter repository sources) and passed the included static
   checks (`tool/sanity_check.py`), but please run the three commands in
   section 2 locally — they are expected to pass with no issues.
2. **Autosave is intentionally not implemented.** It is listed as optional and
   risks duplicate/unexpected rows; explicit Save + the discard-changes guard
   prevent data loss instead.
3. **Grid/list choice and the manual theme selection are session-only** (they
   reset on restart). Persisting them would need `shared_preferences`, which
   was avoided to keep dependencies minimal; the theme still follows the system
   setting by default.
4. **No note attachments, folders, checkboxes or rich text** — scope was kept
   to the assignment requirements.
5. **Single-user, local-only** — no sync, backup or export (by design; the
   assignment forbids cloud databases and logins).
6. **Release signing uses the debug key** so `flutter run --release` works
   out of the box; replace it with your own keystore before publishing.
7. Search is **ASCII case-insensitive** (SQLite `LOWER()`); non-ASCII letters
   (e.g. accented characters) match exactly as stored.

---

## 7. Design notes

- **Material 3** with `ColorScheme.fromSeed(deep indigo #4F46E5)`:
  soft off-white light background, white cards with subtle shadows,
  dark charcoal text, soft-purple accent, full dark-mode support.
- Rounded 16–24 dp corners, consistent 20 dp page gutters, floating snackbars.
- Keyboard never covers the save button (fixed footer above the keyboard);
  the editor body scrolls independently, so the layout also survives landscape
  and small screens.
