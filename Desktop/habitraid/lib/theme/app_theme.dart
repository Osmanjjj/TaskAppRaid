import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // プライマリカラー
  static const Color primaryGreen = Color(0xFF4CAF50);
  static const Color darkGreen = Color(0xFF2E7D32);
  static const Color lightGreen = Color(0xFF81C784);
  
  // アクセントカラー
  static const Color goldColor = Color(0xFFFFD700);
  static const Color purpleAccent = Color(0xFF9C27B0);
  static const Color blueAccent = Color(0xFF2196F3);
  
  // レアリティカラー
  static const Color commonGray = Color(0xFF9E9E9E);
  static const Color rareBlue = Color(0xFF2196F3);
  static const Color epicPurple = Color(0xFF9C27B0);
  static const Color legendaryGold = Color(0xFFFFD700);
  static const Color mythicRed = Color(0xFFFF5252);
  
  // バックグラウンド
  static const Color bgDark = Color(0xFF1A1A2E);
  static const Color bgCard = Color(0xFF16213E);
  static const Color bgLight = Color(0xFFF5F5F5);
  static const Color gameBackground = Color(0xFF1A1A2E);
  static const Color cardBackground = Color(0xFF16213E);
  static const Color primaryColor = primaryGreen;
  static const Color accentColor = goldColor;
  
  static ThemeData lightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primaryGreen,
      scaffoldBackgroundColor: bgLight,
      
      // カラースキーム
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryGreen,
        brightness: Brightness.light,
        primary: primaryGreen,
        secondary: goldColor,
        tertiary: purpleAccent,
        surface: Colors.white,
        background: bgLight,
      ),
      
      // テキストテーマ
      textTheme: GoogleFonts.notoSansTextTheme(
        ThemeData.light().textTheme,
      ).copyWith(
        displayLarge: GoogleFonts.sairaStencilOne(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: darkGreen,
        ),
        displayMedium: GoogleFonts.sairaStencilOne(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: darkGreen,
        ),
        titleLarge: GoogleFonts.notoSans(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
        titleMedium: GoogleFonts.notoSans(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
        bodyLarge: GoogleFonts.notoSans(
          fontSize: 16,
          color: Colors.black87,
        ),
        bodyMedium: GoogleFonts.notoSans(
          fontSize: 14,
          color: Colors.black87,
        ),
      ),
      
      // AppBarテーマ
      appBarTheme: AppBarTheme(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.sairaStencilOne(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      
      // カードテーマ
      cardTheme: CardThemeData(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        clipBehavior: Clip.antiAlias,
      ),
      
      // ボタンテーマ
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 4,
          textStyle: GoogleFonts.notoSans(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      
      // フローティングアクションボタン
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: goldColor,
        foregroundColor: Colors.white,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      
      // ボトムナビゲーションバー
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primaryGreen,
        unselectedItemColor: Colors.grey,
        selectedLabelStyle: GoogleFonts.notoSans(
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
        unselectedLabelStyle: GoogleFonts.notoSans(
          fontSize: 12,
        ),
        type: BottomNavigationBarType.fixed,
        elevation: 8,
      ),
      
      // チップテーマ
      chipTheme: ChipThemeData(
        backgroundColor: lightGreen.withOpacity(0.2),
        labelStyle: GoogleFonts.notoSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: darkGreen,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      
      // スナックバーテーマ
      snackBarTheme: SnackBarThemeData(
        backgroundColor: darkGreen,
        contentTextStyle: GoogleFonts.notoSans(
          color: Colors.white,
          fontSize: 14,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  
  static ThemeData darkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: primaryGreen,
      scaffoldBackgroundColor: bgDark,
      
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryGreen,
        brightness: Brightness.dark,
        primary: primaryGreen,
        secondary: goldColor,
        tertiary: purpleAccent,
        surface: bgCard,
        background: bgDark,
      ),
      
      textTheme: GoogleFonts.notoSansTextTheme(
        ThemeData.dark().textTheme,
      ).copyWith(
        displayLarge: GoogleFonts.sairaStencilOne(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: lightGreen,
        ),
        displayMedium: GoogleFonts.sairaStencilOne(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: lightGreen,
        ),
      ),
      
      appBarTheme: AppBarTheme(
        backgroundColor: bgCard,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.sairaStencilOne(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: lightGreen,
        ),
      ),
      
      cardTheme: CardThemeData(
        color: bgCard,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
  
  // レアリティに基づいたグラデーション
  static LinearGradient getRarityGradient(String rarity) {
    switch (rarity.toLowerCase()) {
      case 'legendary':
        return LinearGradient(
          colors: [legendaryGold, legendaryGold.withOpacity(0.6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'epic':
        return LinearGradient(
          colors: [epicPurple, epicPurple.withOpacity(0.6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'rare':
        return LinearGradient(
          colors: [rareBlue, rareBlue.withOpacity(0.6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 'mythic':
        return LinearGradient(
          colors: [mythicRed, mythicRed.withOpacity(0.6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      default:
        return LinearGradient(
          colors: [commonGray, commonGray.withOpacity(0.6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }
  
  // レベルに基づいた色
  static Color getLevelColor(int level) {
    if (level >= 100) return mythicRed;
    if (level >= 75) return legendaryGold;
    if (level >= 50) return epicPurple;
    if (level >= 25) return rareBlue;
    return commonGray;
  }
  
  // アニメーション設定
  static const Duration quickAnimation = Duration(milliseconds: 200);
  static const Duration normalAnimation = Duration(milliseconds: 300);
  static const Duration slowAnimation = Duration(milliseconds: 500);
  
  // シャドウ設定
  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Colors.black.withOpacity(0.1),
      spreadRadius: 0,
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];
  
  static List<BoxShadow> elevatedShadow = [
    BoxShadow(
      color: primaryGreen.withOpacity(0.3),
      spreadRadius: 0,
      blurRadius: 20,
      offset: const Offset(0, 8),
    ),
  ];
}