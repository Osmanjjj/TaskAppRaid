import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'dart:typed_data';
import '../main.dart';
import '../models/habit.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static bool _isInitialized = false;
  
  /// 通知サービスを初期化
  static Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      // タイムゾーンの初期化
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Tokyo'));
      
      // Firebaseメッセージングは一時的に無効化
      
      // iOS/Android通知設定
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      
      const DarwinInitializationSettings iosSettings =
          DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      
      const InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );
      
      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );
      
      // FCMトークンの取得と保存
      await _setupFCMToken();
      
      // Firebaseメッセージングリスナーは一時的に無効化
      
      _isInitialized = true;
      print('NotificationService initialized successfully');
    } catch (e) {
      print('Failed to initialize NotificationService: $e');
    }
  }
  
  /// 通知権限をリクエスト
  static Future<bool> requestPermission() async {
    try {
      // iOSの場合
      // Firebase Messagingは一時的に無効化
      
      // Androidの場合（Android 13以降）
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      
      if (androidPlugin != null) {
        final granted = await androidPlugin.requestNotificationsPermission();
        return granted ?? false;
      }
      
      return true; // Android 12以下は自動的に許可
    } catch (e) {
      print('Error requesting permission: $e');
      return false;
    }
  }
  
  /// FCMトークンの取得と保存
  static Future<void> _setupFCMToken() async {
    // Firebase Messagingは一時的に無効化
    print('FCM token setup skipped (Firebase disabled)');
  }
  
  /// FCMトークンをSupabaseに保存（スタブ）
  static Future<void> _saveFCMToken(String token) async {
    // Firebase Messagingは一時的に無効化
    print('FCM token save skipped (Firebase disabled)');
  }
  
  /// プラットフォームを取得
  static String _getPlatform() {
    // Platform.isIOS / Platform.isAndroid を使用
    return 'unknown'; // 実際にはPlatformクラスを使用
  }
  
  // Firebaseメッセージハンドラーは一時的に無効化
  
  /// 通知がタップされた時の処理
  static void _onNotificationTapped(NotificationResponse response) {
    print('Notification tapped with payload: ${response.payload}');
    // ナビゲーション処理など
  }
  
  /// ローカル通知を表示
  static Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
    int id = 0,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'habitraid_channel',
      'HabitRaid Notifications',
      channelDescription: '習慣リマインダーと重要な通知',
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'ticker',
    );
    
    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    
    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    
    await _localNotifications.show(
      id,
      title,
      body,
      details,
      payload: payload,
    );
  }
  
  // ============= モンスター攻撃通知機能 =============
  
  /// モンスター攻撃の警告を表示
  static Future<void> showMonsterAttackWarning({
    required String attackType,
    required int damage,
  }) async {
    String title;
    String body;
    
    switch (attackType) {
      case 'special':
        title = '⚠️ 特殊攻撃警告！';
        body = 'モンスターが強力な攻撃を準備中！予想ダメージ: $damage';
        break;
      case 'strong':
        title = '⚠️ 強攻撃警告！';
        body = 'モンスターが攻撃準備中！予想ダメージ: $damage';
        break;
      default:
        title = '⚠️ 攻撃警告！';
        body = 'モンスターが攻撃してきます！予想ダメージ: $damage';
    }
    
    await showNotification(
      title: title,
      body: body,
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      payload: 'monster_attack',
    );
  }
  
  /// モンスター攻撃をスケジュール
  static Future<void> scheduleMonsterAttack({
    required DateTime attackTime,
    required String message,
  }) async {
    try {
      final androidDetails = AndroidNotificationDetails(
        'monster_attack',
        'モンスター攻撃',
        channelDescription: 'モンスターの攻撃を警告します',
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 500, 200, 500]),
      );
      
      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'default',
      );
      
      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      
      await _localNotifications.zonedSchedule(
        'monster_attack'.hashCode,
        '⚠️ モンスター攻撃！',
        message,
        tz.TZDateTime.from(attackTime, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'monster_attack',
      );
    } catch (e) {
      print('Error scheduling monster attack: $e');
    }
  }
  
  /// 定期攻撃警告をスケジュール（22:00と23:30）
  static Future<void> scheduleAttackWarnings() async {
    try {
      final now = DateTime.now();
      
      // 22:00の警告
      final warning22 = DateTime(now.year, now.month, now.day, 22, 0);
      final nextWarning22 = warning22.isBefore(now) 
          ? warning22.add(Duration(days: 1))
          : warning22;
      
      await _localNotifications.zonedSchedule(
        'attack_warning_22'.hashCode,
        '⚠️ ボスが攻撃準備中！',
        '残り2時間でタスクを完了して攻撃を回避しよう！',
        tz.TZDateTime.from(nextWarning22, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'attack_warning',
            '攻撃警告',
            channelDescription: 'ボスの攻撃を事前に警告します',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // 毎日同じ時刻
        payload: 'attack_warning_22',
      );
      
      // 23:30の最終警告
      final warning2330 = DateTime(now.year, now.month, now.day, 23, 30);
      final nextWarning2330 = warning2330.isBefore(now) 
          ? warning2330.add(Duration(days: 1))
          : warning2330;
      
      await _localNotifications.zonedSchedule(
        'attack_warning_2330'.hashCode,
        '🚨 最終警告！',
        '30分後にボスの攻撃！今ならまだ間に合う！',
        tz.TZDateTime.from(nextWarning2330, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            'attack_warning',
            '攻撃警告',
            channelDescription: 'ボスの攻撃を事前に警告します',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            vibrationPattern: Int64List.fromList([0, 1000, 500, 1000]),
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: 'default',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // 毎日同じ時刻
        payload: 'attack_warning_2330',
      );
      
      print('攻撃警告通知をスケジュールしました: 22:00と23:30');
    } catch (e) {
      print('Error scheduling attack warnings: $e');
    }
  }
  
  /// プレイヤー敗北通知
  static Future<void> showDefeatNotification() async {
    await showNotification(
      title: '💀 敗北...',
      body: 'モンスターに倒されました。習慣を完了して復活しましょう！',
      id: 'defeat'.hashCode,
      payload: 'player_defeat',
    );
  }
  
  /// シールド獲得通知
  static Future<void> showShieldGainedNotification(int amount) async {
    await showNotification(
      title: '🛡️ シールド獲得！',
      body: '+$amountのシールドを獲得しました',
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      payload: 'shield_gained',
    );
  }
  
  /// 復活通知
  static Future<void> showReviveNotification() async {
    await showNotification(
      title: '✨ 復活！',
      body: 'HPが回復しました。再び戦いに挑みましょう！',
      id: 'revive'.hashCode,
      payload: 'player_revive',
    );
  }
  
  // ============= 習慣リマインダー機能 =============
  
  /// 習慣のリマインダーをスケジュール
  static Future<void> scheduleHabitReminder({
    required Habit habit,
    required DateTime scheduledTime,
  }) async {
    try {
      final androidDetails = AndroidNotificationDetails(
        'habit_reminder',
        '習慣リマインダー',
        channelDescription: '設定した時刻に習慣を思い出させます',
        importance: Importance.high,
        priority: Priority.high,
      );
      
      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );
      
      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );
      
      // タイムゾーンを考慮したスケジューリング
      await _localNotifications.zonedSchedule(
        habit.id.hashCode, // ユニークなID
        '習慣の時間です！',
        '「${habit.title}」を実行しましょう',
        tz.TZDateTime.from(scheduledTime, tz.local),
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // 毎日同じ時刻
        payload: 'habit:${habit.id}',
      );
      
      print('Scheduled reminder for habit: ${habit.title}');
    } catch (e) {
      print('Error scheduling habit reminder: $e');
    }
  }
  
  /// 習慣リマインダーをキャンセル
  static Future<void> cancelHabitReminder(String habitId) async {
    try {
      await _localNotifications.cancel(habitId.hashCode);
      print('Cancelled reminder for habit: $habitId');
    } catch (e) {
      print('Error cancelling habit reminder: $e');
    }
  }
  
  /// すべての習慣リマインダーを更新
  static Future<void> updateAllHabitReminders() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      // アクティブな習慣を取得
      final habits = await supabase
          .from('habits')
          .select()
          .eq('user_id', userId)
          .eq('is_active', true);
      
      // 既存のリマインダーをすべてキャンセル
      await _localNotifications.cancelAll();
      
      // 新しいリマインダーをスケジュール
      for (final habitData in habits) {
        final habit = Habit.fromJson(habitData);
        if (habit.reminderTime != null) {
          // reminder_timeをDateTimeに変換
          final timeParts = habit.reminderTime!.split(':');
          final now = DateTime.now();
          final scheduledTime = DateTime(
            now.year,
            now.month,
            now.day,
            int.parse(timeParts[0]),
            int.parse(timeParts[1]),
          );
          
          await scheduleHabitReminder(
            habit: habit,
            scheduledTime: scheduledTime,
          );
        }
      }
      
      print('Updated all habit reminders');
    } catch (e) {
      print('Error updating habit reminders: $e');
    }
  }
  
  // ============= レイドバトル通知 =============
  
  /// レイドバトル開始通知
  static Future<void> notifyRaidStart({
    required String raidName,
    required DateTime startTime,
  }) async {
    await showNotification(
      id: 1000,
      title: 'レイドバトル開始！',
      body: '$raidNameが出現しました！今すぐ参加しよう！',
      payload: 'raid:start',
    );
  }
  
  /// レイドバトル終了間近通知
  static Future<void> notifyRaidEnding({
    required String raidName,
    required int minutesRemaining,
  }) async {
    await showNotification(
      id: 1001,
      title: 'レイドバトル終了まもなく！',
      body: '$raidNameが残り${minutesRemaining}分で終了します',
      payload: 'raid:ending',
    );
  }
  
  // ============= ストリーク通知 =============
  
  /// ストリーク継続リマインダー
  static Future<void> notifyStreakReminder({
    required int currentStreak,
    required String habitTitle,
  }) async {
    await showNotification(
      id: 2000,
      title: '${currentStreak}日連続達成中！',
      body: '「$habitTitle」のストリークを継続しましょう！',
      payload: 'streak:reminder',
    );
  }
  
  /// ストリーク達成通知
  static Future<void> notifyStreakAchievement({
    required int streakDays,
    required String habitTitle,
  }) async {
    String title;
    String body;
    
    if (streakDays == 7) {
      title = '🎉 1週間達成！';
      body = '「$habitTitle」を7日連続で達成しました！';
    } else if (streakDays == 30) {
      title = '🏆 1ヶ月達成！';
      body = '「$habitTitle」を30日連続で達成しました！素晴らしい！';
    } else if (streakDays == 100) {
      title = '💎 100日達成！';
      body = '「$habitTitle」を100日連続で達成！レジェンドです！';
    } else {
      title = '🔥 ${streakDays}日連続！';
      body = '「$habitTitle」のストリークが続いています！';
    }
    
    await showNotification(
      id: 2001,
      title: title,
      body: body,
      payload: 'streak:achievement:$streakDays',
    );
  }
  
  // ============= ソーシャル通知 =============
  
  /// フレンドからの応援通知
  static Future<void> notifyCheer({
    required String fromUsername,
    required String message,
  }) async {
    await showNotification(
      id: 3000,
      title: '$fromUsernameから応援が届きました！',
      body: message,
      payload: 'social:cheer',
    );
  }
  
  /// ギルドクエスト通知
  static Future<void> notifyGuildQuest({
    required String questName,
    required bool isComplete,
  }) async {
    await showNotification(
      id: 3001,
      title: isComplete ? 'ギルドクエスト達成！' : '新しいギルドクエスト！',
      body: questName,
      payload: 'guild:quest',
    );
  }
  
  // ============= バッジ更新 =============
  
  /// アプリバッジを更新（iOS）
  static Future<void> updateBadgeCount(int count) async {
    try {
      // iOS only
      await _localNotifications
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(badge: true);
      
      // バッジカウントの更新はFCM経由で行う
      // または、flutter_app_badgerパッケージを使用
    } catch (e) {
      print('Error updating badge count: $e');
    }
  }
  
  /// バッジをクリア
  static Future<void> clearBadge() async {
    await updateBadgeCount(0);
  }
}