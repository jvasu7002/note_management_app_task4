import 'dart:async';

import 'package:flutter/material.dart';

import '../models/note.dart';
import '../repositories/note_repository.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/note_card.dart';
import '../widgets/search_bar.dart';
import 'note_editor_screen.dart';

/// Main screen: welcome header, search, note count, grid/list toggle,
/// the note collection and the "create note" floating action button.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.themeMode});

  /// Session-wide theme mode, shared with [NoteNestApp].
  final ValueNotifier<ThemeMode> themeMode;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final NoteRepository _repository = NoteRepository();
  final TextEditingController _searchController = TextEditingController();

  List<Note> _notes = const <Note>[];
  String _query = '';
  bool _isLoading = true;
  bool _hasLoadError = false;
  bool _isGrid = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _fetchNotes();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  // -------------------------------------------------------------------------
  // Data
  // -------------------------------------------------------------------------

  /// Loads notes matching the current query straight from SQLite.
  Future<void> _fetchNotes() async {
    try {
      final query = _query.trim();
      final notes = query.isEmpty
          ? await _repository.getAllNotes()
          : await _repository.searchNotes(query);
      if (!mounted || query != _query.trim()) return; // stale response
      setState(() {
        _notes = notes;
        _isLoading = false;
        _hasLoadError = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasLoadError = true;
      });
      if (_notes.isNotEmpty) {
        _showMessage('Could not refresh your notes');
      }
    }
  }

  void _onQueryChanged(String value) {
    _query = value;
    setState(() {}); // keep the clear button in sync while typing
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _fetchNotes);
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    _query = '';
    setState(() {});
    _fetchNotes();
  }

  // -------------------------------------------------------------------------
  // Actions
  // -------------------------------------------------------------------------

  Future<void> _openEditor({Note? note}) async {
    await Navigator.push<NoteResult>(
      context,
      MaterialPageRoute(builder: (context) => NoteEditorScreen(note: note)),
    );
    if (!mounted) return;
    await _fetchNotes(); // reflect create / update / delete results
  }

  Future<bool> _confirmDeleteDialog() {
    return showConfirmDialog(
      context,
      title: 'Delete note?',
      message:
          'This note will be permanently deleted. This cannot be undone.',
      confirmLabel: 'Delete',
    );
  }

  Future<void> _confirmAndDelete(Note note) async {
    final confirmed = await _confirmDeleteDialog();
    if (!confirmed || !mounted) return;
    await _performDelete(note);
  }

  /// Swipe-to-delete: only asks for confirmation here; the actual deletion
  /// runs in [Dismissible.onDismissed] so the item animates away smoothly.
  Future<bool> _confirmSwipeDelete(Note note) => _confirmDeleteDialog();

  Future<void> _performDelete(Note note) async {
    final id = note.id;
    if (id == null) return;
    try {
      await _repository.deleteNote(id);
      if (!mounted) return;
      setState(() => _notes.removeWhere((item) => item.id == id));
      _showMessage('Note deleted');
    } catch (_) {
      if (!mounted) return;
      _showMessage('Could not delete the note');
      await _fetchNotes(); // restore the item if the delete failed
    }
  }

  Future<void> _togglePin(Note note) async {
    final pinned = !note.isPinned;
    try {
      await _repository.updateNote(note.copyWith(isPinned: pinned));
      if (!mounted) return;
      _showMessage(pinned ? 'Note pinned' : 'Note unpinned');
      await _fetchNotes(); // re-apply pinned-first ordering
    } catch (_) {
      if (!mounted) return;
      _showMessage('Could not update the note');
    }
  }

  Future<void> _onMenuSelected(Note note, NoteCardMenu action) async {
    switch (action) {
      case NoteCardMenu.edit:
        await _openEditor(note: note);
      case NoteCardMenu.pin:
        await _togglePin(note);
      case NoteCardMenu.delete:
        await _confirmAndDelete(note);
    }
  }

  void _cycleThemeMode() {
    const modes = <ThemeMode>[
      ThemeMode.system,
      ThemeMode.light,
      ThemeMode.dark,
    ];
    final current = widget.themeMode.value;
    widget.themeMode.value = modes[(modes.indexOf(current) + 1) % modes.length];
  }

  void _showMessage(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  // -------------------------------------------------------------------------
  // UI helpers
  // -------------------------------------------------------------------------

  IconData get _themeIcon {
    switch (widget.themeMode.value) {
      case ThemeMode.light:
        return Icons.light_mode_rounded;
      case ThemeMode.dark:
        return Icons.dark_mode_rounded;
      case ThemeMode.system:
        return Icons.brightness_auto_rounded;
    }
  }

  String get _themeTooltip {
    switch (widget.themeMode.value) {
      case ThemeMode.light:
        return 'Theme: light';
      case ThemeMode.dark:
        return 'Theme: dark';
      case ThemeMode.system:
        return 'Theme: system';
    }
  }

  String get _countLabel {
    final count = _notes.length;
    if (_query.trim().isNotEmpty) {
      return '$count ${count == 1 ? 'result' : 'results'}';
    }
    return '$count ${count == 1 ? 'note' : 'notes'}';
  }

  // -------------------------------------------------------------------------
  // Build
  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header -------------------------------------------------------
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'NoteNest',
                              style: textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Your thoughts, organized.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ValueListenableBuilder<ThemeMode>(
                        valueListenable: widget.themeMode,
                        builder: (context, mode, child) {
                          return IconButton(
                            tooltip: _themeTooltip,
                            onPressed: _cycleThemeMode,
                            icon: Icon(_themeIcon),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppSearchBar(
                    controller: _searchController,
                    onChanged: _onQueryChanged,
                    onClear: _clearSearch,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const SizedBox(width: 4),
                      Text(
                        _countLabel,
                        style: textTheme.labelLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: _isGrid ? 'List view' : 'Grid view',
                        onPressed: () => setState(() => _isGrid = !_isGrid),
                        icon: Icon(
                          _isGrid
                              ? Icons.view_list_rounded
                              : Icons.grid_view_rounded,
                          size: 22,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Notes --------------------------------------------------------
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Create note',
        onPressed: () => _openEditor(),
        child: const Icon(Icons.add_rounded, size: 30),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _notes.isEmpty && !_hasLoadError) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_hasLoadError && _notes.isEmpty) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: 'Could not load your notes',
        message:
            'Something went wrong while reading the local database. '
            'Please try again.',
        actionLabel: 'Retry',
        onAction: () {
          setState(() {
            _isLoading = true;
            _hasLoadError = false;
          });
          _fetchNotes();
        },
      );
    }

    if (_notes.isEmpty) {
      if (_query.trim().isNotEmpty) {
        return EmptyState(
          icon: Icons.search_off_rounded,
          title: 'No matching notes',
          message: 'No notes match "${_query.trim()}". '
              'Try a different keyword.',
          actionLabel: 'Clear search',
          actionIcon: Icons.close_rounded,
          onAction: _clearSearch,
        );
      }
      return const EmptyState(
        icon: Icons.lightbulb_outline_rounded,
        title: 'No notes yet',
        message: 'Tap the + button to create your first note. '
            'Everything is stored offline on this device.',
      );
    }

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: RefreshIndicator(
        key: ValueKey<String>(_isGrid ? 'grid-view' : 'list-view'),
        onRefresh: _fetchNotes,
        child: _isGrid ? _buildGrid() : _buildList(),
      ),
    );
  }

  Widget _buildList() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
      itemCount: _notes.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _buildNoteItem(_notes[index]),
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 200,
      ),
      itemCount: _notes.length,
      itemBuilder: (context, index) => _buildNoteItem(_notes[index]),
    );
  }

  Widget _buildNoteItem(Note note) {
    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: ValueKey<String>('note-${note.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmSwipeDelete(note),
      onDismissed: (direction) {
        _performDelete(note);
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 26),
        decoration: BoxDecoration(
          color: scheme.error,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(Icons.delete_rounded, color: scheme.onError),
      ),
      child: NoteCard(
        note: note,
        isGrid: _isGrid,
        onTap: () => _openEditor(note: note),
        onMenuSelected: (action) => _onMenuSelected(note, action),
      ),
    );
  }
}
