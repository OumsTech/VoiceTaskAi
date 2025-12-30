import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppTheme {
  final String id;
  final String name;
  final ThemeData themeData;
  final Color previewColor;

  AppTheme({
    required this.id,
    required this.name,
    required this.themeData,
    required this.previewColor,
  });
}

class ThemeService extends ChangeNotifier {
  static const String _prefsKey = 'selected_theme_id';

  late String _currentThemeId;

  // Define Themes

  // 1. Classic (Purple/Blue) - existing style
  static final _classic = AppTheme(
    id: 'classic',
    name: 'Classic',
    previewColor: const Color(0xFF5E60CE),
    themeData: ThemeData(
      brightness: Brightness.light,
      primaryColor: const Color(0xFF5E60CE),
      scaffoldBackgroundColor: const Color(0xFFF4F6F8),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      colorScheme: ColorScheme.light(
        primary: const Color(0xFF5E60CE),
        secondary: const Color(0xFF4EA8DE),
        surface: Colors.white,
        background: const Color(0xFFF4F6F8),
        onSurface: const Color(0xFF2B2D42),
      ),
      textTheme: GoogleFonts.interTextTheme(),
      useMaterial3: true,
    ),
  );

  // 2. Cozy (Warm Paper/Beige) - Bullet Journal style
  static final _cozy = AppTheme(
    id: 'cozy',
    name: 'Cozy',
    previewColor: const Color(0xFFD4C5A9),
    themeData: ThemeData(
      brightness: Brightness.light,
      primaryColor: const Color(0xFFA98467), // Brownish
      scaffoldBackgroundColor: const Color(0xFFF3E9DC), // Beige paper
      cardTheme: CardThemeData(
        color: const Color(0xFFFDF6E3), // Creamier white
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: const Color(0xFFA98467).withOpacity(0.2)),
        ),
      ),
      colorScheme: ColorScheme.light(
        primary: const Color(0xFFA98467),
        secondary: const Color(0xFFADC178), // Muted green
        surface: const Color(0xFFFDF6E3),
        background: const Color(0xFFF3E9DC),
        onSurface: const Color(0xFF4A3B32), // Dark brown text
      ),
      // Use serif/handwriting style map implicitly via global font override in UI if needed,
      // but here we set base.
      textTheme: GoogleFonts.patrickHandTextTheme().apply(
        bodyColor: const Color(0xFF4A3B32),
        displayColor: const Color(0xFF4A3B32),
      ),
      useMaterial3: true,
    ),
  );

  // 3. Midnight (Dark Mode)
  static final _midnight = AppTheme(
    id: 'midnight',
    name: 'Midnight',
    previewColor: const Color(0xFF121212),
    themeData: ThemeData(
      brightness: Brightness.dark,
      primaryColor: const Color(0xFFBB86FC),
      scaffoldBackgroundColor: const Color(0xFF121212),
      cardTheme: CardThemeData(
        color: const Color(0xFF1E1E1E),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
      ),
      colorScheme: ColorScheme.dark(
        primary: const Color(0xFFBB86FC),
        secondary: const Color(0xFF03DAC6),
        surface: const Color(0xFF1E1E1E),
        background: const Color(0xFF121212),
        onSurface: const Color(0xFFE0E0E0),
      ),
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
      useMaterial3: true,
    ),
  );

  // 4. Nature (Sage/Green)
  static final _nature = AppTheme(
    id: 'nature',
    name: 'Nature',
    previewColor: const Color(0xFF606C38),
    themeData: ThemeData(
      brightness: Brightness.light,
      primaryColor: const Color(0xFF606C38), // Forest green
      scaffoldBackgroundColor: const Color(0xFFFEFAE0), // Off-white/yellowish
      cardTheme: CardThemeData(
        color: const Color(0xFFFAEDCD).withOpacity(0.5), // Wood tone
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: const Color(0xFF606C38).withOpacity(0.2)),
        ),
      ),
      colorScheme: ColorScheme.light(
        primary: const Color(0xFF606C38),
        secondary: const Color(0xFFDDA15E), // Earthy orange
        surface: const Color(0xFFFAEDCD),
        background: const Color(0xFFFEFAE0),
        onSurface: const Color(0xFF283618), // Dark green text
      ),
      textTheme: GoogleFonts.nunitoTextTheme().apply(
        bodyColor: const Color(0xFF283618),
        displayColor: const Color(0xFF283618),
      ),
      useMaterial3: true,
    ),
  );

  // 5. Ocean (Teal/Blue)
  static final _ocean = AppTheme(
    id: 'ocean',
    name: 'Ocean',
    previewColor: const Color(0xFF00695C),
    themeData: ThemeData(
      brightness: Brightness.light,
      primaryColor: const Color(0xFF00695C), // Teal 800
      scaffoldBackgroundColor: const Color(0xFFE0F7FA), // Cyan 50
      cardTheme: CardThemeData(
        color: const Color(0xFFB2EBF2).withOpacity(0.5), // Cyan 100
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: const Color(0xFF00695C).withOpacity(0.2)),
        ),
      ),
      colorScheme: ColorScheme.light(
        primary: const Color(0xFF00695C),
        secondary: const Color(0xFF00BCD4), // Cyan
        surface: const Color(0xFFE0F7FA),
        background: const Color(0xFFE0F7FA),
        onSurface: const Color(0xFF004D40), // Teal 900
      ),
      textTheme: GoogleFonts.montserratTextTheme().apply(
        bodyColor: const Color(0xFF004D40),
        displayColor: const Color(0xFF004D40),
      ),
      useMaterial3: true,
    ),
  );

  // 6. Sunset (Orange/Pink)
  static final _sunset = AppTheme(
    id: 'sunset',
    name: 'Sunset',
    previewColor: const Color(0xFFFF5722),
    themeData: ThemeData(
      brightness: Brightness.light,
      primaryColor: const Color(0xFFFF5722), // Deep Orange
      scaffoldBackgroundColor: const Color(0xFFFFF3E0), // Orange 50
      cardTheme: CardThemeData(
        color: const Color(0xFFFFE0B2).withOpacity(0.5), // Orange 100
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: const Color(0xFFFF5722).withOpacity(0.2)),
        ),
      ),
      colorScheme: ColorScheme.light(
        primary: const Color(0xFFFF5722),
        secondary: const Color(0xFFFF4081), // Pink Accent
        surface: const Color(0xFFFFF3E0),
        background: const Color(0xFFFFF3E0),
        onSurface: const Color(0xFFBF360C), // Deep Orange 900
      ),
      textTheme: GoogleFonts.latoTextTheme().apply(
        bodyColor: const Color(0xFFBF360C),
        displayColor: const Color(0xFFBF360C),
      ),
      useMaterial3: true,
    ),
  );

  // 7. Candy (Pink/Purple)
  static final _candy = AppTheme(
    id: 'candy',
    name: 'Candy',
    previewColor: const Color(0xFFE91E63),
    themeData: ThemeData(
      brightness: Brightness.light,
      primaryColor: const Color(0xFFE91E63), // Pink
      scaffoldBackgroundColor: const Color(0xFFFCE4EC), // Pink 50
      cardTheme: CardThemeData(
        color: const Color(0xFFF8BBD0).withOpacity(0.5), // Pink 100
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: const Color(0xFFE91E63).withOpacity(0.2)),
        ),
      ),
      colorScheme: ColorScheme.light(
        primary: const Color(0xFFE91E63),
        secondary: const Color(0xFF9C27B0), // Purple
        surface: const Color(0xFFFCE4EC),
        background: const Color(0xFFFCE4EC),
        onSurface: const Color(0xFF880E4F), // Pink 900
      ),
      textTheme: GoogleFonts.quicksandTextTheme().apply(
        bodyColor: const Color(0xFF880E4F),
        displayColor: const Color(0xFF880E4F),
      ),
      useMaterial3: true,
    ),
  );

  final List<AppTheme> themes = [
    _classic,
    _cozy,
    _midnight,
    _nature,
    _ocean,
    _sunset,
    _candy,
  ];

  ThemeService() {
    _currentThemeId = 'classic';
    _loadTheme();
  }

  AppTheme get currentTheme =>
      themes.firstWhere((t) => t.id == _currentThemeId, orElse: () => _classic);

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _currentThemeId = prefs.getString(_prefsKey) ?? 'classic';
    notifyListeners();
  }

  Future<void> setTheme(String id) async {
    if (_currentThemeId == id) return;

    _currentThemeId = id;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, id);
  }
}
