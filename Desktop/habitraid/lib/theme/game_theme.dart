import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GameTheme {
  // ゲーム風のカラーパレット
  static const Color primaryGold = Color(0xFFFFD700);
  static const Color darkPurple = Color(0xFF2C1B47);
  static const Color neonBlue = Color(0xFF00D4FF);
  static const Color neonPink = Color(0xFFFF00F7);
  static const Color deepRed = Color(0xFFB71C1C);
  static const Color mysticGreen = Color(0xFF00FF88);
  static const Color cosmicPurple = Color(0xFF7B2FBF);
  static const Color shadowBlack = Color(0xFF0A0E27);
  static const Color darkBackground = Color(0xFF0A0E27);
  static const Color background = Color(0xFF0A0E27); // エイリアスを追加
  static const Color primaryDark = Color(0xFF1A1A2E); // プライマリダークカラーを追加
  
  // レアリティカラー
  static const Color rarityCommon = Color(0xFFB0BEC5);
  static const Color rarityRare = Color(0xFF42A5F5);
  static const Color rarityEpic = Color(0xFFAB47BC);
  static const Color rarityLegendary = Color(0xFFFFA726);
  static const Color rarityMythic = Color(0xFFEF5350);
  
  // グラデーション
  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFFFD700), Color(0xFFFFA000)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient cosmicGradient = LinearGradient(
    colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient fireGradient = LinearGradient(
    colors: [Color(0xFFFF6B6B), Color(0xFFFFE66D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static const LinearGradient iceGradient = LinearGradient(
    colors: [Color(0xFF4ECDC4), Color(0xFF556270)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  
  static ThemeData get darkTheme => ThemeData(
    brightness: Brightness.dark,
    primaryColor: primaryGold,
    scaffoldBackgroundColor: shadowBlack,
    
    // カスタムフォント
    textTheme: TextTheme(
      // タイトル用フォント
      displayLarge: GoogleFonts.blackOpsOne(
        fontSize: 48,
        fontWeight: FontWeight.bold,
        color: primaryGold,
        shadows: [
          Shadow(
            blurRadius: 10.0,
            color: primaryGold.withOpacity(0.5),
            offset: const Offset(0, 0),
          ),
        ],
      ),
      displayMedium: GoogleFonts.orbitron(
        fontSize: 34,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
      displaySmall: GoogleFonts.orbitron(
        fontSize: 28,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      
      // ヘッドライン
      headlineLarge: GoogleFonts.pressStart2p(
        fontSize: 24,
        color: neonBlue,
      ),
      headlineMedium: GoogleFonts.rajdhani(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
      headlineSmall: GoogleFonts.rajdhani(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      
      // ボディテキスト
      bodyLarge: GoogleFonts.exo2(
        fontSize: 16,
        color: Colors.white.withOpacity(0.9),
      ),
      bodyMedium: GoogleFonts.exo2(
        fontSize: 14,
        color: Colors.white.withOpacity(0.8),
      ),
      bodySmall: GoogleFonts.exo2(
        fontSize: 12,
        color: Colors.white.withOpacity(0.7),
      ),
    ),
    
    // カラースキーム
    colorScheme: const ColorScheme.dark(
      primary: primaryGold,
      secondary: neonBlue,
      tertiary: neonPink,
      surface: Color(0xFF1A1A2E),
      background: shadowBlack,
      error: deepRed,
      onPrimary: shadowBlack,
      onSecondary: Colors.white,
      onSurface: Colors.white,
      onBackground: Colors.white,
      onError: Colors.white,
    ),
    
    // AppBar
    appBarTheme: AppBarTheme(
      elevation: 0,
      backgroundColor: Colors.transparent,
      titleTextStyle: GoogleFonts.blackOpsOne(
        fontSize: 24,
        color: primaryGold,
        letterSpacing: 1.5,
      ),
      iconTheme: const IconThemeData(
        color: primaryGold,
        size: 28,
      ),
    ),
    
    // Card
    cardTheme: CardThemeData(
      color: const Color(0xFF1A1A2E),
      elevation: 8,
      shadowColor: neonBlue.withOpacity(0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: neonBlue.withOpacity(0.3),
          width: 1,
        ),
      ),
    ),
    
    // ElevatedButton
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryGold,
        foregroundColor: shadowBlack,
        elevation: 8,
        shadowColor: primaryGold.withOpacity(0.5),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: GoogleFonts.orbitron(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    ),
    
    // FilledButton
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: neonBlue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    ),
    
    // FloatingActionButton
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: neonPink,
      foregroundColor: Colors.white,
      elevation: 12,
      shape: CircleBorder(),
    ),
    
    // IconTheme
    iconTheme: const IconThemeData(
      color: primaryGold,
      size: 24,
    ),
    
    // DividerTheme
    dividerTheme: DividerThemeData(
      color: neonBlue.withOpacity(0.2),
      thickness: 1,
    ),
  );
  
  // カスタムボックスデコレーション
  static BoxDecoration get glowingBox => BoxDecoration(
    gradient: cosmicGradient,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [
      BoxShadow(
        color: neonBlue.withOpacity(0.5),
        blurRadius: 20,
        spreadRadius: 2,
      ),
      BoxShadow(
        color: neonPink.withOpacity(0.3),
        blurRadius: 30,
        spreadRadius: -5,
      ),
    ],
  );
  
  static BoxDecoration get crystalBox => BoxDecoration(
    gradient: LinearGradient(
      colors: [
        Colors.white.withOpacity(0.1),
        Colors.white.withOpacity(0.05),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    borderRadius: BorderRadius.circular(20),
    border: Border.all(
      color: Colors.white.withOpacity(0.2),
      width: 1,
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.blue.withOpacity(0.2),
        blurRadius: 10,
        spreadRadius: 1,
      ),
    ],
  );
  
  static BoxDecoration get metalBox => BoxDecoration(
    gradient: LinearGradient(
      colors: [
        const Color(0xFF4A4A4A),
        const Color(0xFF2C2C2C),
        const Color(0xFF1A1A1A),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: const [0.0, 0.5, 1.0],
    ),
    borderRadius: BorderRadius.circular(12),
    border: Border.all(
      color: const Color(0xFF6A6A6A),
      width: 2,
    ),
    boxShadow: const [
      BoxShadow(
        color: Colors.black54,
        blurRadius: 8,
        offset: Offset(2, 2),
      ),
      BoxShadow(
        color: Color(0xFF5A5A5A),
        blurRadius: 3,
        offset: Offset(-1, -1),
      ),
    ],
  );
  
  // レアリティに応じた装飾
  static BoxDecoration getRarityDecoration(String rarity) {
    Color baseColor;
    Color glowColor;
    
    switch (rarity.toLowerCase()) {
      case 'common':
        baseColor = rarityCommon;
        glowColor = rarityCommon.withOpacity(0.3);
        break;
      case 'rare':
        baseColor = rarityRare;
        glowColor = rarityRare.withOpacity(0.4);
        break;
      case 'epic':
        baseColor = rarityEpic;
        glowColor = rarityEpic.withOpacity(0.5);
        break;
      case 'legendary':
        baseColor = rarityLegendary;
        glowColor = rarityLegendary.withOpacity(0.6);
        break;
      case 'mythic':
        baseColor = rarityMythic;
        glowColor = rarityMythic.withOpacity(0.7);
        break;
      default:
        baseColor = rarityCommon;
        glowColor = rarityCommon.withOpacity(0.3);
    }
    
    return BoxDecoration(
      gradient: LinearGradient(
        colors: [
          baseColor.withOpacity(0.3),
          baseColor.withOpacity(0.1),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: baseColor,
        width: 2,
      ),
      boxShadow: [
        BoxShadow(
          color: glowColor,
          blurRadius: 20,
          spreadRadius: 2,
        ),
      ],
    );
  }
}