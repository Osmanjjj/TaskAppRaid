import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'services/monster_attack_service.dart';
// import 'package:firebase_core/firebase_core.dart'; // 一時的に無効化
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'services/database_helper.dart';
import 'theme/game_theme.dart';
import 'utils/error_handler.dart';
// import 'services/revenue_cat_service.dart'; // 一時的に無効化
// import 'services/analytics_service.dart'; // 一時的に無効化

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // .envファイルを読み込む
  await dotenv.load(fileName: ".env");
  
  // Firebaseを初期化（一時的に無効化）
  // await Firebase.initializeApp();
  
  // Supabaseを初期化
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
  
  // RevenueCatを初期化（一時的に無効化）
  // await RevenueCatService.initialize();
  
  // Analyticsを初期化（一時的に無効化）
  // await AnalyticsService.initialize();
  
  runApp(const MyApp());
}

// Supabaseクライアントへのグローバルアクセス
final supabase = Supabase.instance.client;

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ステータスバーのスタイルを設定
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    );
    
    return ChangeNotifierProvider(
      create: (_) => MonsterAttackService()..initialize(),
      child: GlobalErrorHandler(
        child: MaterialApp(
          title: 'HabitRaid',
          debugShowCheckedModeBanner: false,
          theme: GameTheme.darkTheme,
          themeMode: ThemeMode.dark,
          home: const AuthWrapper(),
        ),
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session;
        if (session != null) {
          // ログイン後にデータベースを初期化
          _initializeUserData();
          return const HomeScreen();
        }
        return const AuthScreen();
      },
    );
  }

  // ユーザーデータの初期化
  Future<void> _initializeUserData() async {
    try {
      await DatabaseHelper.initializeDatabase();
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        await DatabaseHelper.ensureStarterCharacter(userId);
      }
    } catch (e) {
      print('ユーザーデータ初期化エラー: $e');
    }
  }
}