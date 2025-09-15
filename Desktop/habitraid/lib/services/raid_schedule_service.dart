import 'package:flutter/material.dart';

class RaidSchedule {
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final String name;
  final String description;
  final bool isWeekendOnly;
  
  const RaidSchedule({
    required this.startTime,
    required this.endTime,
    required this.name,
    required this.description,
    this.isWeekendOnly = false,
  });
  
  /// 現在時刻がレイド開催時間内かチェック
  bool isActiveNow() {
    final now = DateTime.now();
    final currentTime = TimeOfDay.now();
    
    // 週末限定レイドの場合、曜日をチェック
    if (isWeekendOnly && now.weekday != DateTime.saturday && now.weekday != DateTime.sunday) {
      return false;
    }
    
    // 時間のチェック
    final currentMinutes = currentTime.hour * 60 + currentTime.minute;
    final startMinutes = startTime.hour * 60 + startTime.minute;
    final endMinutes = endTime.hour * 60 + endTime.minute;
    
    return currentMinutes >= startMinutes && currentMinutes <= endMinutes;
  }
  
  /// 次回開催までの時間を取得
  Duration timeUntilNext() {
    final now = DateTime.now();
    final currentTime = TimeOfDay.now();
    
    // 今日の開始時刻を作成
    var nextStart = DateTime(
      now.year,
      now.month,
      now.day,
      startTime.hour,
      startTime.minute,
    );
    
    // 週末限定レイドの場合
    if (isWeekendOnly) {
      // 次の土曜日または日曜日を探す
      while (nextStart.weekday != DateTime.saturday && nextStart.weekday != DateTime.sunday) {
        nextStart = nextStart.add(const Duration(days: 1));
      }
    }
    
    // すでに今日の開催時間を過ぎている場合、次の開催日を計算
    if (nextStart.isBefore(now)) {
      if (isWeekendOnly) {
        // 週末限定の場合、次の週末まで進める
        if (now.weekday == DateTime.sunday) {
          // 日曜日の場合、次の土曜日まで
          nextStart = nextStart.add(Duration(days: 6));
        } else {
          // それ以外の場合、次の土曜日まで
          nextStart = nextStart.add(Duration(days: DateTime.saturday - now.weekday));
        }
      } else {
        // 毎日開催の場合、翌日
        nextStart = nextStart.add(const Duration(days: 1));
      }
    }
    
    return nextStart.difference(now);
  }
}

class RaidScheduleService {
  /// 要件定義に基づくレイドスケジュール
  static const List<RaidSchedule> schedules = [
    // 毎日レイド（20:00-22:00）
    RaidSchedule(
      startTime: TimeOfDay(hour: 20, minute: 0),
      endTime: TimeOfDay(hour: 22, minute: 0),
      name: 'デイリーレイド',
      description: '毎日開催される通常レイドバトル',
      isWeekendOnly: false,
    ),
    // 週末特別レイド（土日13:00-15:00）
    RaidSchedule(
      startTime: TimeOfDay(hour: 13, minute: 0),
      endTime: TimeOfDay(hour: 15, minute: 0),
      name: '週末特別レイド',
      description: '週末限定の特別報酬レイドバトル',
      isWeekendOnly: true,
    ),
  ];
  
  /// 現在アクティブなレイドスケジュールを取得
  static RaidSchedule? getCurrentActiveSchedule() {
    for (final schedule in schedules) {
      if (schedule.isActiveNow()) {
        return schedule;
      }
    }
    return null;
  }
  
  /// 次回のレイドスケジュールと開始までの時間を取得
  static Map<String, dynamic>? getNextSchedule() {
    RaidSchedule? nextSchedule;
    Duration? shortestDuration;
    
    for (final schedule in schedules) {
      if (schedule.isActiveNow()) {
        // 現在アクティブなレイドがある場合
        return {
          'schedule': schedule,
          'duration': Duration.zero,
          'isActive': true,
        };
      }
      
      final duration = schedule.timeUntilNext();
      if (shortestDuration == null || duration < shortestDuration) {
        shortestDuration = duration;
        nextSchedule = schedule;
      }
    }
    
    if (nextSchedule != null && shortestDuration != null) {
      return {
        'schedule': nextSchedule,
        'duration': shortestDuration,
        'isActive': false,
      };
    }
    
    return null;
  }
  
  /// レイドバトルの制限時間（30分）
  static const Duration battleDuration = Duration(minutes: 30);
  
  /// 最大参加人数
  static const int maxParticipants = 100;
  
  /// レイドスケジュールのフォーマット済み文字列を取得
  static String getScheduleDisplayText(RaidSchedule schedule) {
    final startHour = schedule.startTime.hour.toString().padLeft(2, '0');
    final startMinute = schedule.startTime.minute.toString().padLeft(2, '0');
    final endHour = schedule.endTime.hour.toString().padLeft(2, '0');
    final endMinute = schedule.endTime.minute.toString().padLeft(2, '0');
    
    String dayText = schedule.isWeekendOnly ? '土日' : '毎日';
    
    return '$dayText $startHour:$startMinute - $endHour:$endMinute';
  }
  
  /// 残り時間を人間が読みやすい形式に変換
  static String formatDuration(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays}日${duration.inHours.remainder(24)}時間後';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}時間${duration.inMinutes.remainder(60)}分後';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}分後';
    } else {
      return '開催中';
    }
  }
}