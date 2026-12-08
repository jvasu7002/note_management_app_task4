import 'package:flutter/material.dart';

/// Rounded search field shown at the top of the home screen.
class AppSearchBar extends StatelessWidget {
  const AppSearchBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  /// Text controller owned by the parent so the query survives rebuilds.
  final TextEditingController controller;

  /// Called on every keystroke (the parent debounces the actual query).
  final ValueChanged<String> onChanged;

  /// Called when the user taps the clear (x) button.
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      textCapitalization: TextCapitalization.sentences,
      style: const TextStyle(fontSize: 15),
      decoration: InputDecoration(
        hintText: 'Search by title or content...',
        prefixIcon: Icon(Icons.search_rounded, color: scheme.onSurfaceVariant),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                onPressed: onClear,
                icon: Icon(Icons.close_rounded, color: scheme.onSurfaceVariant),
              ),
      ),
    );
  }
}
