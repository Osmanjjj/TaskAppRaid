import 'package:firebase_analytics/firebase_analytics.dart';
import '../main.dart';

class AnalyticsService {
  static FirebaseAnalytics? _analytics;
  static FirebaseAnalyticsObserver? _observer;
  
  static FirebaseAnalytics get analytics {
    _analytics ??= FirebaseAnalytics.instance;
    return _analytics!;
  }
  
  static FirebaseAnalyticsObserver get observer {
    _observer ??= FirebaseAnalyticsObserver(analytics: analytics);
    return _observer!;
  }
  
  /// Analyticsを初期化
  static Future<void> initialize() async {
    try {
      _analytics = FirebaseAnalytics.instance;
      _observer = FirebaseAnalyticsObserver(analytics: _analytics!);
      
      // ユーザーIDを設定
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        await setUserId(userId);
      }
      
      print('Firebase Analytics initialized successfully');
    } catch (e) {
      print('Failed to initialize Firebase Analytics: $e');
    }
  }
  
  /// ユーザーIDを設定
  static Future<void> setUserId(String userId) async {
    try {
      await analytics.setUserId(id: userId);
    } catch (e) {
      print('Error setting user ID: $e');
    }
  }
  
  /// ユーザープロパティを設定
  static Future<void> setUserProperty({
    required String name,
    required String value,
  }) async {
    try {
      await analytics.setUserProperty(name: name, value: value);
    } catch (e) {
      print('Error setting user property: $e');
    }
  }
  
  // ============= 認証関連イベント =============
  
  /// サインアップイベント
  static Future<void> logSignUp(String method) async {
    try {
      await analytics.logSignUp(signUpMethod: method);
    } catch (e) {
      print('Error logging sign up: $e');
    }
  }
  
  /// ログインイベント
  static Future<void> logLogin(String method) async {
    try {
      await analytics.logLogin(loginMethod: method);
    } catch (e) {
      print('Error logging login: $e');
    }
  }
  
  // ============= 習慣関連イベント =============
  
  /// 習慣作成イベント
  static Future<void> logHabitCreated({
    required String category,
    required String difficulty,
    required String frequency,
  }) async {
    try {
      await analytics.logEvent(
        name: 'habit_created',
        parameters: {
          'category': category,
          'difficulty': difficulty,
          'frequency': frequency,
        },
      );
    } catch (e) {
      print('Error logging habit created: $e');
    }
  }
  
  /// 習慣完了イベント
  static Future<void> logHabitCompleted({
    required String habitId,
    required String category,
    required int streakCount,
    required int pointsEarned,
  }) async {
    try {
      await analytics.logEvent(
        name: 'habit_completed',
        parameters: {
          'habit_id': habitId,
          'category': category,
          'streak_count': streakCount,
          'points_earned': pointsEarned,
        },
      );
    } catch (e) {
      print('Error logging habit completed: $e');
    }
  }
  
  /// ストリーク達成イベント
  static Future<void> logStreakAchievement({
    required int streakDays,
    required String habitId,
  }) async {
    try {
      await analytics.logEvent(
        name: 'streak_achievement',
        parameters: {
          'streak_days': streakDays,
          'habit_id': habitId,
        },
      );
    } catch (e) {
      print('Error logging streak achievement: $e');
    }
  }
  
  // ============= ゲーム関連イベント =============
  
  /// レベルアップイベント
  static Future<void> logLevelUp({
    required int newLevel,
    required String characterId,
  }) async {
    try {
      await analytics.logEvent(
        name: 'level_up',
        parameters: {
          'level': newLevel,
          'character_id': characterId,
        },
      );
    } catch (e) {
      print('Error logging level up: $e');
    }
  }
  
  /// レイドバトル参加イベント
  static Future<void> logRaidParticipation({
    required String raidId,
    required int damageDealt,
    required int rank,
  }) async {
    try {
      await analytics.logEvent(
        name: 'raid_participation',
        parameters: {
          'raid_id': raidId,
          'damage_dealt': damageDealt,
          'rank': rank,
        },
      );
    } catch (e) {
      print('Error logging raid participation: $e');
    }
  }
  
  /// ガチャ実行イベント
  static Future<void> logGacha({
    required String poolId,
    required int count,
    required String costType,
    required int costAmount,
    List<String>? obtainedCharacters,
  }) async {
    try {
      await analytics.logEvent(
        name: 'gacha_pull',
        parameters: {
          'pool_id': poolId,
          'pull_count': count,
          'cost_type': costType,
          'cost_amount': costAmount,
          if (obtainedCharacters != null)
            'obtained_characters': obtainedCharacters.join(','),
        },
      );
    } catch (e) {
      print('Error logging gacha: $e');
    }
  }
  
  // ============= ソーシャル関連イベント =============
  
  /// ギルド参加イベント
  static Future<void> logGuildJoin({
    required String guildId,
    required String guildName,
  }) async {
    try {
      await analytics.logEvent(
        name: 'guild_join',
        parameters: {
          'guild_id': guildId,
          'guild_name': guildName,
        },
      );
    } catch (e) {
      print('Error logging guild join: $e');
    }
  }
  
  /// フレンド追加イベント
  static Future<void> logFriendAdd({
    required String friendId,
    required String method,
  }) async {
    try {
      await analytics.logEvent(
        name: 'friend_add',
        parameters: {
          'friend_id': friendId,
          'method': method, // 'qr_code', 'search', etc.
        },
      );
    } catch (e) {
      print('Error logging friend add: $e');
    }
  }
  
  // ============= 課金関連イベント =============
  
  /// 購入イベント
  static Future<void> logPurchase({
    required String productId,
    required double price,
    required String currency,
    required String purchaseType,
  }) async {
    try {
      await analytics.logPurchase(
        currency: currency,
        value: price,
        items: [
          AnalyticsEventItem(
            itemId: productId,
            itemName: productId,
            itemCategory: purchaseType,
            quantity: 1,
            price: price,
          ),
        ],
      );
    } catch (e) {
      print('Error logging purchase: $e');
    }
  }
  
  /// サブスクリプション開始イベント
  static Future<void> logSubscriptionStart({
    required String planId,
    required double price,
    required String period,
  }) async {
    try {
      await analytics.logEvent(
        name: 'subscription_start',
        parameters: {
          'plan_id': planId,
          'price': price,
          'period': period,
        },
      );
    } catch (e) {
      print('Error logging subscription start: $e');
    }
  }
  
  /// サブスクリプション解約イベント
  static Future<void> logSubscriptionCancel({
    required String planId,
    required String reason,
  }) async {
    try {
      await analytics.logEvent(
        name: 'subscription_cancel',
        parameters: {
          'plan_id': planId,
          'reason': reason,
        },
      );
    } catch (e) {
      print('Error logging subscription cancel: $e');
    }
  }
  
  // ============= UI関連イベント =============
  
  /// 画面表示イベント
  static Future<void> logScreenView({
    required String screenName,
    String? screenClass,
  }) async {
    try {
      await analytics.logScreenView(
        screenName: screenName,
        screenClass: screenClass,
      );
    } catch (e) {
      print('Error logging screen view: $e');
    }
  }
  
  /// チュートリアル開始イベント
  static Future<void> logTutorialBegin() async {
    try {
      await analytics.logTutorialBegin();
    } catch (e) {
      print('Error logging tutorial begin: $e');
    }
  }
  
  /// チュートリアル完了イベント
  static Future<void> logTutorialComplete() async {
    try {
      await analytics.logTutorialComplete();
    } catch (e) {
      print('Error logging tutorial complete: $e');
    }
  }
  
  // ============= エンゲージメント関連イベント =============
  
  /// 日次アクティブユーザー
  static Future<void> logDailyActive() async {
    try {
      await analytics.logEvent(
        name: 'daily_active',
        parameters: {
          'timestamp': DateTime.now().toIso8601String(),
        },
      );
    } catch (e) {
      print('Error logging daily active: $e');
    }
  }
  
  /// セッション時間
  static Future<void> logSessionDuration({
    required int durationSeconds,
  }) async {
    try {
      await analytics.logEvent(
        name: 'session_duration',
        parameters: {
          'duration_seconds': durationSeconds,
        },
      );
    } catch (e) {
      print('Error logging session duration: $e');
    }
  }
  
  // ============= カスタムイベント =============
  
  /// カスタムイベント
  static Future<void> logCustomEvent({
    required String name,
    Map<String, dynamic>? parameters,
  }) async {
    try {
      await analytics.logEvent(
        name: name,
        parameters: parameters,
      );
    } catch (e) {
      print('Error logging custom event: $e');
    }
  }
  
  // ============= ユーティリティ =============
  
  /// アナリティクスの有効/無効を切り替え
  static Future<void> setAnalyticsEnabled(bool enabled) async {
    try {
      await analytics.setAnalyticsCollectionEnabled(enabled);
    } catch (e) {
      print('Error setting analytics enabled: $e');
    }
  }
  
  /// デバッグモードの設定（開発時のみ）
  static void setDebugMode(bool enabled) {
    // Firebase Analyticsのデバッグモードは、
    // iOSの場合: Xcodeの起動引数に -FIRAnalyticsDebugEnabled を追加
    // Androidの場合: adb shell setprop debug.firebase.analytics.app com.yourcompany.habitraid
    print('Debug mode setting is configured via platform-specific methods');
  }
}