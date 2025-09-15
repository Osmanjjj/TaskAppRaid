import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../main.dart';
import '../models/habit.dart';
import 'analytics_service.dart';

// バックグラウンドメッセージハンドラー（トップレベル関数である必要がある）
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('Handling a background message: ${message.messageId}');
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static FirebaseMessaging? _messaging;
  static bool _isInitialized = false;
  
  /// 通知サービスを初期化
  static Future<void> initialize() async {
    if (_isInitialized) return;
    
    try {
      // タイムゾーンの初期化
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Tokyo'));
      
      // Firebaseメッセージングの初期化
      _messaging = FirebaseMessaging.instance;
      
      // バックグラウンドメッセージハンドラーの設定
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      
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
      
      // フォアグラウンドメッセージリスナー
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      
      // アプリが開かれた時のメッセージハンドリング
      FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);
      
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
      if (_messaging != null) {
        final settings = await _messaging!.requestPermission(
          alert: true,
          badge: true,
          sound: true,
          provisional: false,
        );
        
        if (settings.authorizationStatus == AuthorizationStatus.authorized) {
          print('User granted permission');
          return true;
        } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
          print('User granted provisional permission');
          return true;
        } else {
          print('User declined or has not accepted permission');
          return false;
        }
      }
      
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
    try {
      final token = await _messaging?.getToken();
      if (token != null) {
        await _saveFCMToken(token);
      }
      
      // トークンリフレッシュリスナー
      _messaging?.onTokenRefresh.listen(_saveFCMToken);
    } catch (e) {
      print('Error setting up FCM token: $e');
    }
  }
  
  /// FCMトークンをSupabaseに保存
  static Future<void> _saveFCMToken(String token) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      await supabase.from('user_devices').upsert({
        'user_id': userId,
        'fcm_token': token,
        'platform': _getPlatform(),
        'updated_at': DateTime.now().toIso8601String(),
      });
      
      print('FCM token saved: $token');
    } catch (e) {
      print('Error saving FCM token: $e');
    }
  }
  
  /// プラットフォームを取得
  static String _getPlatform() {
    // Platform.isIOS / Platform.isAndroid を使用
    return 'unknown'; // 実際にはPlatformクラスを使用
  }
  
  /// フォアグラウンドメッセージの処理
  static void _handleForegroundMessage(RemoteMessage message) {
    print('Got a message whilst in the foreground!');
    print('Message data: ${message.data}');
    
    if (message.notification != null) {
      _showLocalNotification(
        title: message.notification!.title ?? 'HabitRaid',
        body: message.notification!.body ?? '',
        payload: message.data.toString(),
      );
    }
  }
  
  /// アプリが開かれた時のメッセージ処理
  static void _handleMessageOpenedApp(RemoteMessage message) {
    print('Message clicked!');
    // アナリティクスイベントを記録
    AnalyticsService.logCustomEvent(
      name: 'notification_opened',
      parameters: {
        'message_id': message.messageId,
        'type': message.data['type'],
      },
    );
  }
  
  /// 通知がタップされた時の処理
  static void _onNotificationTapped(NotificationResponse response) {
    print('Notification tapped with payload: ${response.payload}');
    // ナビゲーション処理など
  }
  
  /// ローカル通知を表示
  static Future<void> _showLocalNotification({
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
      
      const details = NotificationDetails(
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
    await _showLocalNotification(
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
    await _showLocalNotification(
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
    await _showLocalNotification(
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
    
    await _showLocalNotification(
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
    await _showLocalNotification(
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
    await _showLocalNotification(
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