import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart'; // ✅ NUEVO

class AppThemeData {
  final String id;
  final String name;
  final Color backgroundColor;
  final Color surfaceColor;
  final Color primaryColor;
  final Color headerGradientStart;

  const AppThemeData({
    required this.id,
    required this.name,
    required this.backgroundColor,
    required this.surfaceColor,
    required this.primaryColor,
    required this.headerGradientStart,
  });
}

class ThemeProvider extends ChangeNotifier {
  static const _prefKey = 'app_theme_id'; // ✅ NUEVO

  static const List<AppThemeData> themes = [
    AppThemeData(
      id: 'classic',
      name: 'Clásico',
      backgroundColor: Color(0xFF121212),
      surfaceColor: Color(0xFF181818),
      primaryColor: Color(0xFF1DB954),
      headerGradientStart: Color(0xFF5A4A3C),
    ),
    AppThemeData(
      id: 'ocean',
      name: 'Océano',
      backgroundColor: Color(0xFF0D1B2A),
      surfaceColor: Color(0xFF1A2A3A),
      primaryColor: Color(0xFF00B4D8),
      headerGradientStart: Color(0xFF0077B6),
    ),
    AppThemeData(
      id: 'sunset',
      name: 'Atardecer',
      backgroundColor: Color(0xFF1A0A0A),
      surfaceColor: Color(0xFF2A1010),
      primaryColor: Color(0xFFFF6B6B),
      headerGradientStart: Color(0xFFC1440E),
    ),
    AppThemeData(
      id: 'violet',
      name: 'Violeta',
      backgroundColor: Color(0xFF120D1A),
      surfaceColor: Color(0xFF1E1428),
      primaryColor: Color(0xFF9B59B6),
      headerGradientStart: Color(0xFF4A235A),
    ),
    AppThemeData(
      id: 'gold',
      name: 'Dorado',
      backgroundColor: Color(0xFF1A1500),
      surfaceColor: Color(0xFF282200),
      primaryColor: Color(0xFFF0B429),
      headerGradientStart: Color(0xFF7B5E00),
    ),
    AppThemeData(
      id: 'midnight',
      name: 'Medianoche',
      backgroundColor: Color(0xFF0A0A14),
      surfaceColor: Color(0xFF141420),
      primaryColor: Color(0xFF5865F2),
      headerGradientStart: Color(0xFF2C3090),
    ),
  ];

  AppThemeData _current = themes.first;
  AppThemeData get current => _current;

  // ✅ NUEVO: carga el tema guardado al arrancar la app
  Future<void> loadSavedTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString(_prefKey);
    if (savedId != null) {
      _current = themes.firstWhere(
        (t) => t.id == savedId,
        orElse: () => themes.first,
      );
      notifyListeners();
    }
  }

  void setTheme(String id) {
    final t = themes.firstWhere((t) => t.id == id, orElse: () => themes.first);
    if (t.id != _current.id) {
      _current = t;
      notifyListeners();
      _saveTheme(); // ✅ NUEVO
    }
  }

  // ✅ NUEVO: persiste la elección
  Future<void> _saveTheme() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, _current.id);
  }

  ThemeData get materialTheme => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _current.backgroundColor,
        primaryColor: _current.primaryColor,
        colorScheme: ColorScheme.dark(
          primary: _current.primaryColor,
          surface: _current.surfaceColor,
          onPrimary: Colors.black,
        ),
      );
}
