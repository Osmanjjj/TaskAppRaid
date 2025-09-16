import 'dart:async';
import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import '../models/habit.dart';
import '../main.dart';

class EnhancedNotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  
  static bool _isInitialized = false;
  
  // 通知チャンネル
  static const String habitReminderChannel = 'habit_reminder';
  static const String levelUpChannel = 'level_up';
  static const String streakChannel = 'streak_achievement';
  static const String raidChannel = 'raid_battle';
  static const String friendChannel = 'friend_activity';
  
  // 初期化
  static Future<void> initialize() async {
    if (_isInitialized) return;
    
    tz.initializeTimeZones();
    
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
      onDidReceiveLocalNotification: _onDidReceiveLocalNotification,
    );
    
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    
    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );
    
    // Android通知チャンネルの作成
    if (Platform.isAndroid) {
      await _createNotificationChannels();
    }
    
    _isInitialized = true;
  }
  
  // Android通知チャンネル作成
  static Future<void> _createNotificationChannels() async {
    const channels = [
      AndroidNotificationChannel(
        habitReminderChannel,
        '習慣リマインダー',
        description: '習慣の実行時間をお知らせします',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
      AndroidNotificationChannel(
        levelUpChannel,
        'レベルアップ',
        description: 'レベルアップや実績の通知',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
      ),
      AndroidNotificationChannel(
        streakChannel,
        'ストリーク達成',
        description: '連続記録の達成をお知らせします',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
      AndroidNotificationChannel(
        raidChannel,
        'レイドバトル',
        description: 'レイドバトルの開始・終了通知',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
      AndroidNotificationChannel(
        friendChannel,
        'フレンド活動',
        description: 'フレンドからのサポートやリクエスト',
        importance: Importance.defaultImportance,
        playSound: true,
      ),
    ];
    
    for (final channel in channels) {
      await _notifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }
  }
  
  // iOS通知受信時のコールバック
  static void _onDidReceiveLocalNotification(
    int id,
    String? title,
    String? body,
    String? payload,
  ) {
    // iOS特有の処理
    print('iOS Notification received: $title');
  }
  
  // 通知タップ時のコールバック
  static void _onNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null) {
      _handleNotificationAction(payload);
    }
  }
  
  // 通知アクションのハンドリング
  static void _handleNotificationAction(String payload) {
    final parts = payload.split(':');
    if (parts.length < 2) return;
    
    final action = parts[0];
    final data = parts[1];
    
    switch (action) {
      case 'habit':
        // 習慣画面へ遷移
        print('Navigate to habit: $data');
        break;
      case 'raid':
        // レイド画面へ遷移
        print('Navigate to raid: $data');
        break;
      case 'friend':
        // フレンド画面へ遷移
        print('Navigate to friend: $data');
        break;
      case 'achievement':
        // 実績画面へ遷移
        print('Navigate to achievement: $data');
        break;
    }
  }
  
  // 権限リクエスト
  static Future<bool> requestPermissions() async {
    if (Platform.isIOS) {
      final ios = _notifications.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await ios?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted ?? false;
    } else if (Platform.isAndroid) {
      final android = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      
      if (Platform.version.contains('13')) {
        final granted = await android?.requestNotificationsPermission();
        return granted ?? false;
      }
      return true; // Android 12以下は自動的に許可
    }
    return false;
  }
  
  // 即座に通知を表示
  static Future<void> showInstantNotification({
    required String title,
    required String body,
    String? payload,
    String channelId = habitReminderChannel,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      habitReminderChannel,
      '習慣リマインダー',
      channelDescription: '習慣の実行時間をお知らせします',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
      color: Color(0xFFFFD700),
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
    
    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }
  
  // 習慣リマインダーのスケジュール
  static Future<void> scheduleHabitReminder({
    required String habitId,
    required String habitTitle,
    required DateTime scheduledTime,
    String? description,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      habitReminderChannel,
      '習慣リマインダー',
      channelDescription: '習慣の実行時間をお知らせします',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(
        description ?? '今日も頑張りましょう！',
        contentTitle: '🎯 $habitTitle',
        summaryText: 'HabitRaid',
      ),
      color: const Color(0xFFFFD700),
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
    );
    
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      badgeNumber: 1,
    );
    
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    
    await _notifications.zonedSchedule(
      habitId.hashCode,
      '🎯 習慣の時間です！',
      '$habitTitle を実行しましょう',
      tz.TZDateTime.from(scheduledTime, tz.local),
      details,
      payload: 'habit:$habitId',
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // 毎日同じ時刻に繰り返し
    );
  }
  
  // レベルアップ通知
  static Future<void> showLevelUpNotification({
    required int newLevel,
    String? rewardDescription,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      levelUpChannel,
      'レベルアップ',
      channelDescription: 'レベルアップや実績の通知',
      importance: Importance.max,
      priority: Priority.max,
      styleInformation: BigTextStyleInformation(
        rewardDescription ?? '新しいスキルがアンロックされました！',
        contentTitle: '🎊 レベル $newLevel 達成！',
        summaryText: 'おめでとうございます！',
      ),
      color: const Color(0xFFFFD700),
      showProgress: false,
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      sound: RawResourceAndroidNotificationSound('level_up'),
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 1000, 500, 1000]),
    );
    
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'level_up.aiff',
    );
    
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );
    
    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      '🎊 レベルアップ！',
      'レベル $newLevel に到達しました！',
      details,
      payload: 'achievement:level_$newLevel',
    );
  }
  
  // ストリーク達成通知
  static Future<void> showStreakNotification({
    required int streakDays,
    required String habitTitle,
  }) async {
    String emoji;
    String message;
    
    if (streakDays >= 100) {
      emoji = '💎';
      message = '伝説的な継続力です！';
    } else if (streakDays >= 50) {
      emoji = '🔥';
      message = '素晴らしい継続力！';
    } else if (streakDays >= 30) {
      emoji = '⭐';
      message = '1ヶ月達成！';
    } else if (streakDays >= 7) {
      emoji = '🎯';
      message = '1週間達成！';
    } else {
      emoji = '✨';
      message = '良い調子です！';
    }
    
    final androidDetails = AndroidNotificationDetails(
      streakChannel,
      'ストリーク達成',
      channelDescription: '連続記録の達成をお知らせします',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(
        message,
        contentTitle: '$emoji $streakDays日連続達成！',
        summaryText: habitTitle,
      ),
      color: const Color(0xFFFF6B6B),
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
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
    
    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      '$emoji $streakDays日連続達成！',
      '$habitTitle: $message',
      details,
      payload: 'achievement:streak_$streakDays',
    );
  }
  
  // レイドバトル通知
  static Future<void> showRaidNotification({
    required String raidTitle,
    required String message,
    String? raidId,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      raidChannel,
      'レイドバトル',
      channelDescription: 'レイドバトルの開始・終了通知',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(
        message,
        contentTitle: '⚔️ $raidTitle',
        summaryText: 'レイドバトル',
      ),
      color: const Color(0xFFB71C1C),
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      actions: [
        const AndroidNotificationAction(
          'join',
          '参加する',
          icon: DrawableResourceAndroidBitmap('@drawable/ic_sword'),
        ),
        const AndroidNotificationAction(
          'later',
          '後で',
        ),
      ],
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
    
    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      '⚔️ レイドバトル',
      '$raidTitle: $message',
      details,
      payload: 'raid:${raidId ?? 'unknown'}',
    );
  }
  
  // フレンド通知
  static Future<void> showFriendNotification({
    required String friendName,
    required String action,
    String? friendId,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      friendChannel,
      'フレンド活動',
      channelDescription: 'フレンドからのサポートやリクエスト',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      color: const Color(0xFF42A5F5),
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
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
    
    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      '👥 フレンド通知',
      '$friendName $action',
      details,
      payload: 'friend:${friendId ?? 'unknown'}',
    );
  }
  
  // 特定の通知をキャンセル
  static Future<void> cancelNotification(int id) async {
    await _notifications.cancel(id);
  }
  
  // すべての通知をキャンセル
  static Future<void> cancelAllNotifications() async {
    await _notifications.cancelAll();
  }
  
  // ペンディング通知の取得
  static Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    return await _notifications.pendingNotificationRequests();
  }
  
  // バッジ数の更新（iOSのみ）
  static Future<void> updateBadgeCount(int count) async {
    if (Platform.isIOS) {
      // iOSのバッジ数を更新
      // 実際の実装にはプラットフォーム固有のコードが必要
    }
  }
  
  // 通知設定の保存
  static Future<void> saveNotificationSettings({
    required bool habitReminders,
    required bool levelUpAlerts,
    required bool streakNotifications,
    required bool raidAlerts,
    required bool friendActivity,
    required String quietHoursStart,
    required String quietHoursEnd,
  }) async {
    // ローカルストレージに設定を保存
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notification_habit_reminders', habitReminders);
    await prefs.setBool('notification_level_up', levelUpAlerts);
    await prefs.setBool('notification_streak', streakNotifications);
    await prefs.setBool('notification_raid', raidAlerts);
    await prefs.setBool('notification_friend', friendActivity);
    await prefs.setString('notification_quiet_start', quietHoursStart);
    await prefs.setString('notification_quiet_end', quietHoursEnd);
  }
}

import 'package:shared_preferences/shared_preferences.dart';