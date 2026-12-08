import 'package:flutter/material.dart';

import '../models/note.dart';
import '../repositories/note_repository.dart';
import '../utils/app_theme.dart';
import '../utils/date_formatter.dart';
import '../widgets/confirm_dialog.dart';

/// Outcome reported back to the home screen when the editor closes.
enum NoteResult { created, updated, deleted, cancelled }

/// Shared editor used for both creating and editing notes.
///
/// When [note] is `null` the screen creates a new record, otherwise it
/// updates the existing row in place (never inserting a duplicate).
class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({super.key, this.note});

  /// The note to edit, or `null` to create a new one.
  final Note? note;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  final NoteRepository _repository = NoteRepository();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final FocusNode _contentFocus = FocusNode();

  late final String _initialTitle;
  late final String _initialContent;
  late final int _initialColor;
  late final bool _initialPinned;

  late int _color;
  late bool _pinned;
  bool _saving = false;
  int _characterCount = 0;

  bool get _isEditing => widget.note != null;

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    _titleController.text = note?.title ?? '';
    _contentController.text = note?.content ?? '';
    _initialTitle = note?.title ?? '';
    _initialContent = note?.content ?? '';
    _initialColor = note?.color ?? 0;
    _initialPinned = note?.isPinned ?? false;
    _color = _initialColor;
    _pinned = _initialPinned;
    _characterCount = _contentController.text.length;

    _titleController.addListener(_updateCharacterCount);
    _contentController.addListener(_updateCharacterCount);
  }

  @override
  void dispose() {
    _titleController.removeListener(_updateCharacterCount);
    _contentController.removeListener(_updateCharacterCount);
    _titleController.dispose();
    _contentController.dispose();
    _contentFocus.dispose();
    super.dispose();
  }

  void _updateCharacterCount() {
    final count = _contentController.text.length;
    if (count != _characterCount) {
      setState(() => _characterCount = count);
    }
  }

  bool get _hasUnsavedChanges {
    return _titleController.text != _initialTitle ||
        _contentController.text != _initialContent ||
        _color != _initialColor ||
        _pinned != _initialPinned;
  }

  void _showMessage(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  // -------------------------------------------------------------------------
  // Actions
  // -------------------------------------------------------------------------

  Future<void> _handleBack() async {
    if (_hasUnsavedChanges) {
      final discard = await showConfirmDialog(
        context,
        title: 'Discard changes?',
        message: 'Your edits will not be saved.',
        confirmLabel: 'Discard',
        cancelLabel: 'Keep editing',
      );
      if (!discard || !mounted) return;
    }
    if (!mounted) return;
    Navigator.pop(context, NoteResult.cancelled);
  }

  Future<void> _save() async {
    if (_saving) return;

    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    // A note needs at least a title or some content.
    if (title.isEmpty && content.isEmpty) {
      _showMessage('Add a title or some content before saving.');
      return;
    }

    setState(() => _saving = true);
    final now = DateTime.now().toIso8601String();

    try {
      final existing = widget.note;
      if (existing == null) {
        final note = Note(
          title: title,
          content: content,
          createdAt: now,
          updatedAt: now,
          isPinned: _pinned,
          color: _color,
        );
        await _repository.insertNote(note);
        if (!mounted) return;
        _showMessage('Note saved');
        Navigator.pop(context, NoteResult.created);
      } else {
        final updated = existing.copyWith(
          title: title,
          content: content,
          updatedAt: now,
          isPinned: _pinned,
          color: _color,
        );
        final rows = await _repository.updateNote(updated);
        if (!mounted) return;
        if (rows == 0) {
          // The note was removed elsewhere; never create a duplicate.
          _showMessage('This note no longer exists');
          Navigator.pop(context, NoteResult.deleted);
          return;
        }
        _showMessage('Changes saved');
        Navigator.pop(context, NoteResult.updated);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showMessage('Could not save the note. Please try again.');
    }
  }

  Future<void> _deleteNote() async {
    final note = widget.note;
    if (note == null || note.id == null) return;

    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete note?',
      message: 'This note will be permanently deleted. This cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    try {
      await _repository.deleteNote(note.id!);
      if (!mounted) return;
      _showMessage('Note deleted');
      Navigator.pop(context, NoteResult.deleted);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Could not delete the note. Please try again.');
    }
  }

  // -------------------------------------------------------------------------
  // UI
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final note = widget.note;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Back',
            onPressed: _handleBack,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isEditing ? 'Edit note' : 'New note',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (note != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Created ${DateFormatter.fullTimestamp(note.createdAt)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            if (note != null) ...[
              IconButton(
                tooltip: _pinned ? 'Unpin note' : 'Pin note',
                isSelected: _pinned,
                color: _pinned ? scheme.primary : scheme.onSurfaceVariant,
                onPressed: () => setState(() => _pinned = !_pinned),
                icon: Icon(
                  _pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                  size: 22,
                ),
              ),
              IconButton(
                tooltip: 'Delete note',
                onPressed: _deleteNote,
                icon: const Icon(Icons.delete_outline_rounded, size: 22),
              ),
            ],
            const SizedBox(width: 4),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Scrollable title + content area (keeps the layout usable
              // even when the on-screen keyboard leaves little room).
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title ---------------------------------------------
                      TextField(
                        controller: _titleController,
                        autofocus: !_isEditing,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => _contentFocus.requestFocus(),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          height: 1.3,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Title',
                          filled: false,
                          isDense: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.fromLTRB(20, 16, 20, 6),
                          hintStyle: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color:
                                scheme.onSurfaceVariant.withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                      Divider(
                        indent: 20,
                        endIndent: 20,
                        color: scheme.outlineVariant,
                      ),

                      // Content ------------------------------------------
                      TextField(
                        controller: _contentController,
                        focusNode: _contentFocus,
                        minLines: 10,
                        maxLines: null,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(fontSize: 16, height: 1.6),
                        decoration: InputDecoration(
                          hintText: 'Start writing your note...',
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.fromLTRB(20, 14, 20, 20),
                          hintStyle: TextStyle(
                            fontSize: 16,
                            color:
                                scheme.onSurfaceVariant.withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Color picker ------------------------------------------------
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Row(
                  children: [
                    Text(
                      'Color',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: _buildColorPicker(scheme)),
                  ],
                ),
              ),

              // Save bar ----------------------------------------------------
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  border: Border(
                    top: BorderSide(
                      color: scheme.outlineVariant.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      '$_characterCount character'
                      '${_characterCount == 1 ? '' : 's'}',
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.check_rounded, size: 18),
                      label: Text(_isEditing ? 'Save changes' : 'Save note'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildColorPicker(ColorScheme scheme) {
    final brightness = Theme.of(context).brightness;
    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: NoteColors.count,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final selected = _color == index;
          return InkWell(
            onTap: () => setState(() => _color = index),
            customBorder: const CircleBorder(),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: NoteColors.colorFor(index, brightness),
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? scheme.primary : scheme.outlineVariant,
                  width: selected ? 2.5 : 1,
                ),
                boxShadow: selected
                    ? <BoxShadow>[
                        BoxShadow(
                          color: scheme.primary.withValues(alpha: 0.30),
                          blurRadius: 6,
                        ),
                      ]
                    : null,
              ),
              child: selected
                  ? Icon(Icons.check_rounded, size: 16, color: scheme.primary)
                  : null,
            ),
          );
        },
      ),
    );
  }
}
