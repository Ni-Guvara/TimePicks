import 'package:flutter/material.dart';

class AppTheme {
  // 主色调
  static const Color primaryPink = Color(0xFFFF5B7A); // 主粉红
  static const Color primaryOrange = Color(0xFFFF9966); // 橙色
  static const Color primaryYellow = Color(0xFFFFC966); // 黄色
  static const Color primaryPurple = Color(0xFFE5A5D5); // 紫粉
  
  // 中立色
  static const Color white = Color(0xFFFFFFFF);
  static const Color lightGray = Color(0xFFF5F5F5);
  static const Color gray = Color(0xFFE8E8E8);
  static const Color darkGray = Color(0xFF666666);
  static const Color textDark = Color(0xFF333333);
  
  // 强调色
  static const Color accentGreen = Color(0xFF1BCB7F);
  static const Color errorRed = Color(0xFFFF4757);
  static const Color warningOrange = Color(0xFFFFAA00);
  
  // 渐变定义
  static const LinearGradient homeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      primaryPink,
      primaryPurple,
      primaryOrange,
      primaryYellow,
    ],
    stops: [0.0, 0.3, 0.6, 1.0],
  );

  // 主题数据
  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primaryPink,
      brightness: Brightness.light,
      primary: primaryPink,
      secondary: primaryOrange,
      tertiary: primaryPurple,
    ),
    scaffoldBackgroundColor: lightGray,
    appBarTheme: const AppBarTheme(
      backgroundColor: white,
      foregroundColor: textDark,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: textDark,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: white,
      selectedItemColor: primaryPink,
      unselectedItemColor: darkGray,
      elevation: 8,
      type: BottomNavigationBarType.fixed,
    ),
    cardTheme: CardTheme(
      color: white,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: gray),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: gray),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: primaryPink, width: 2),
      ),
      hintStyle: const TextStyle(color: darkGray, fontSize: 14),
    ),
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        fontSize: 32,
        fontWeight: FontWeight.bold,
        color: textDark,
      ),
      displayMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.bold,
        color: textDark,
      ),
      headlineSmall: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: textDark,
      ),
      titleLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: textDark,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        color: textDark,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        color: textDark,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        color: darkGray,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: primaryPink,
      foregroundColor: white,
      elevation: 4,
    ),
  );

  // 常用间距
  static const double paddingXS = 4;
  static const double paddingS = 8;
  static const double paddingM = 16;
  static const double paddingL = 24;
  static const double paddingXL = 32;

  // 圆角半径
  static const double radiusS = 4;
  static const double radiusM = 8;
  static const double radiusL = 12;
  static const double radiusXL = 16;

  // 阴影
  static final BoxShadow softShadow = BoxShadow(
    color: textDark.withOpacity(0.08),
    blurRadius: 8,
    offset: const Offset(0, 2),
  );

  static final BoxShadow mediumShadow = BoxShadow(
    color: textDark.withOpacity(0.12),
    blurRadius: 12,
    offset: const Offset(0, 4),
  );
}
