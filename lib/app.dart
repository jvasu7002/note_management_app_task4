import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'utils/app_theme.dart';

/// Root widget of the NoteNest application.
///
/// Hosts the Material 3 theming (light + dark) and keeps track of the
/// session-wide [ThemeMode] chosen by the user from the home screen.
class NoteNestApp extends StatefulWidget {
  const NoteNestApp({super.key});

  @override
  State<NoteNestApp> createState() => _NoteNestAppState();
}

class _NoteNestAppState extends State<NoteNestApp> {
  /// Follows the system setting until the user cycles through it manually.
  final ValueNotifier<ThemeMode> _themeMode = ValueNotifier<ThemeMode>(ThemeMode.system);

  @override
  void dispose() {
    _themeMode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _themeMode,
      builder: (context, themeMode, child) {
        return MaterialApp(
          title: 'NoteNest',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          home: HomeScreen(themeMode: _themeMode),
        );
      },
    );
  }
}
