import 'package:flutter/material.dart';

import '../models/note.dart';
import '../utils/app_theme.dart';
import '../utils/date_formatter.dart';

/// Actions available from a note card's overflow menu.
enum NoteCardMenu { edit, pin, delete }

/// Rounded card that renders a single note in either list or grid layout.
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.note,
    required this.isGrid,
    required this.onTap,
    required this.onMenuSelected,
  });

  final Note note;

  /// `true` when the card is rendered inside the grid layout.
  final bool isGrid;

  /// Opens the note editor for this note.
  final VoidCallback onTap;

  /// Reports an overflow-menu selection.
  final ValueChanged<NoteCardMenu> onMenuSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = NoteColors.colorFor(
      note.color,
      Theme.of(context).brightness,
    );

    final borderRadius = BorderRadius.circular(18);
    final preview = note.preview;

    final previewText = Text(
      preview.isEmpty ? 'No additional text' : preview,
      maxLines: isGrid ? 5 : 3,
      overflow: TextOverflow.ellipsis,
      style: textTheme.bodyMedium?.copyWith(
        color: preview.isEmpty
            ? scheme.onSurfaceVariant.withValues(alpha: 0.7)
            : scheme.onSurfaceVariant,
        height: 1.35,
      ),
    );

    return Material(
      color: background,
      elevation: isDark ? 0 : 1,
      shadowColor: Colors.black.withValues(alpha: 0.10),
      shape: RoundedRectangleBorder(borderRadius: borderRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: Padding(
          padding: EdgeInsets.all(isGrid ? 14 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (note.isPinned) ...[
                    Icon(
                      Icons.push_pin_rounded,
                      size: 16,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Expanded(
                    child: Text(
                      note.title.trim().isEmpty ? 'Untitled' : note.title.trim(),
                      maxLines: isGrid ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                        height: 1.25,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _MenuButton(
                    isPinned: note.isPinned,
                    onSelected: onMenuSelected,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (isGrid)
                Expanded(child: previewText)
              else
                previewText,
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      DateFormatter.lastUpdated(note.updatedAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.isPinned, required this.onSelected});

  final bool isPinned;
  final ValueChanged<NoteCardMenu> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<NoteCardMenu>(
      tooltip: 'Note options',
      icon: Icon(
        Icons.more_horiz_rounded,
        size: 20,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      onSelected: onSelected,
      itemBuilder: (context) => <PopupMenuEntry<NoteCardMenu>>[
        const PopupMenuItem<NoteCardMenu>(
          value: NoteCardMenu.edit,
          child: Row(
            children: [
              Icon(Icons.edit_rounded, size: 18),
              SizedBox(width: 10),
              Text('Edit'),
            ],
          ),
        ),
        PopupMenuItem<NoteCardMenu>(
          value: NoteCardMenu.pin,
          child: Row(
            children: [
              Icon(
                isPinned ? Icons.push_pin_outlined : Icons.push_pin_rounded,
                size: 18,
              ),
              const SizedBox(width: 10),
              Text(isPinned ? 'Unpin' : 'Pin'),
            ],
          ),
        ),
        const PopupMenuItem<NoteCardMenu>(
          value: NoteCardMenu.delete,
          child: Row(
            children: [
              Icon(Icons.delete_outline_rounded, size: 18),
              SizedBox(width: 10),
              Text('Delete'),
            ],
          ),
        ),
      ],
    );
  }
}
