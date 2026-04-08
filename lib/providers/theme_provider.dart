import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.dark;
  String _currentThemeId = 'theme_default'; 



  ThemeProvider() {
    _loadTheme();
  }

  String _chartType = 'Pie';

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  String get currentThemeId => _currentThemeId;

  String get chartType => _chartType;
  void setChartType(String type) {
    _chartType = type;
    _saveTheme();
    notifyListeners();
  }

  // white dark theme on off
  void toggleTheme(bool isOn) {
    _themeMode = isOn ? ThemeMode.dark : ThemeMode.light;
    _saveTheme(); 
    notifyListeners();
  }

  // new bought theme 
  void setCustomTheme(String themeId) {
    _currentThemeId = themeId;
    _saveTheme();
    notifyListeners();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('isDarkMode') ?? true; 
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    _currentThemeId = prefs.getString('custom_theme_id') ?? 'theme_default';
    _chartType = prefs.getString('analytics_chart_type') ?? 'Pie';
    notifyListeners();
  }

  Future<void> _saveTheme() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', _themeMode == ThemeMode.dark);
    await prefs.setString('custom_theme_id', _currentThemeId);
    await prefs.setString('analytics_chart_type', _chartType);
  }

  ThemeData get currentThemeData {
    // default theme
    Color primary = Colors.blueAccent;
    Color secondary = Colors.cyan;
    Color bg = isDarkMode ? const Color(0xFF121212) : const Color(0xFFF5F7FA);
    Color card = isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;
    Color text = isDarkMode ? Colors.white : Colors.black;
    Brightness brightness = isDarkMode ? Brightness.dark : Brightness.light;

    // custom theme
    if (_currentThemeId == 'theme_neon') {
      primary = const Color(0xFF39FF14); 
      secondary = const Color(0xFF00FFCC); 
      bg = const Color(0xFF0D0D0D); 
      card = const Color(0xFF1A1A1A); 
      text = Colors.white; 
      brightness = Brightness.dark; 
    } 
    else if (_currentThemeId == 'theme_gold') {
      primary = const Color(0xFFFFD700); 
      secondary = const Color(0xFFFFA500); 
      bg = const Color(0xFF141414); 
      card = const Color(0xFF222222); 
      text = const Color(0xFFF5F5DC); 
      brightness = Brightness.dark;
    }

    // theme to flutter
    return ThemeData(
      brightness: brightness,
      primaryColor: primary,
      scaffoldBackgroundColor: bg,
      cardColor: card,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: primary,
        onPrimary: Colors.black,
        secondary: secondary,
        onSecondary: Colors.black,
        error: Colors.redAccent,
        onError: Colors.white,
        surface: card,
        onSurface: text,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        elevation: 0,
        iconTheme: IconThemeData(color: primary),
        titleTextStyle: TextStyle(color: text, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      dividerColor: Colors.transparent,
    );
  }
}