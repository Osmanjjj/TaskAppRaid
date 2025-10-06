
class HabitFrequency {
  final String type; // 'daily', 'weekly', 'custom'
  final List<int>? days; // For weekly: [1,2,3,4,5,6,7], for custom: specific days
  final int? target; // Target count per period

  HabitFrequency({
    required this.type,
    this.days,
    this.target,
  });

  factory HabitFrequency.fromJson(Map<String, dynamic> json) => HabitFrequency(
        type: json['type'],
        days: json['days']?.cast<int>(),
        target: json['target'],
      );

  Map<String, dynamic> toJson() => {
        'type': type,
        'days': days,
        'target': target,
      };
}

class Habit {
  final String id;
  final String userId;
  final String title;
  final String? category;
  final String? description;
  final HabitFrequency frequency;
  final String difficulty; // 'easy', 'normal', 'hard'
  final String? reminderTime; // TIME format from database
  final bool isActive;
  final String? color;
  final String? icon;
  final int currentStreak;
  final int longestStreak;
  final DateTime? lastCompletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  // 追加プロパティ
  bool get isCompletedToday {
    if (lastCompletedAt == null) return false;
    final now = DateTime.now();
    return lastCompletedAt!.year == now.year &&
           lastCompletedAt!.month == now.month &&
           lastCompletedAt!.day == now.day;
  }
  
  DateTime? get nextDueDate {
    // シンプルな実装: 今日の終わりを返す
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, 23, 59, 59);
  }

  Habit({
    required this.id,
    required this.userId,
    required this.title,
    this.category,
    this.description,
    required this.frequency,
    this.difficulty = 'normal',
    this.reminderTime,
    this.isActive = true,
    this.color,
    this.icon,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastCompletedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Habit.fromJson(Map<String, dynamic> json) {
    // Handle frequency - it might be a string from database or already a map
    HabitFrequency frequency;
    
    // Check if frequency field exists and handle accordingly
    if (json['frequency'] != null) {
      if (json['frequency'] is String) {
        // If it's a string, it's likely from the old format - create a default daily frequency
        frequency = HabitFrequency(type: json['frequency']);
      } else if (json['frequency'] is Map) {
        // If it's already a map, parse it normally
        frequency = HabitFrequency.fromJson(Map<String, dynamic>.from(json['frequency']));
      } else {
        // Default to daily if unexpected format
        frequency = HabitFrequency(type: 'daily');
      }
    } else {
      // If no frequency field, default to daily
      frequency = HabitFrequency(type: 'daily');
    }

    return Habit(
      id: json['id'],
      userId: json['user_id'],
      title: json['title'],
      category: json['category'] ?? json['category_id'],
      description: json['description'],
      frequency: frequency,
      difficulty: json['difficulty'] ?? 'normal',
      reminderTime: json['reminder_time'],
      isActive: json['is_active'] ?? true,
      color: json['color'],
      icon: json['icon'],
      currentStreak: json['current_streak'] ?? 0,
      longestStreak: json['longest_streak'] ?? 0,
      lastCompletedAt: json['last_completed_at'] != null 
          ? DateTime.parse(json['last_completed_at']) 
          : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'category': category,
      'description': description,
      'frequency': frequency.toJson(),
      'difficulty': difficulty,
      'reminder_time': reminderTime,
      'is_active': isActive,
      'color': color,
      'icon': icon,
      'current_streak': currentStreak,
      'longest_streak': longestStreak,
      'last_completed_at': lastCompletedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Habit copyWith({
    String? id,
    String? userId,
    String? title,
    String? category,
    String? description,
    HabitFrequency? frequency,
    String? difficulty,
    String? reminderTime,
    bool? isActive,
    String? color,
    String? icon,
    int? currentStreak,
    int? longestStreak,
    DateTime? lastCompletedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Habit(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      frequency: frequency ?? this.frequency,
      difficulty: difficulty ?? this.difficulty,
      reminderTime: reminderTime ?? this.reminderTime,
      isActive: isActive ?? this.isActive,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      lastCompletedAt: lastCompletedAt ?? this.lastCompletedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class HabitLog {
  final String id;
  final String habitId;
  final String userId;
  final DateTime completedAt;
  final int points;
  final int streakCount;
  final bool timeBonusApplied;
  final String? note;

  // Related objects (not from database directly)
  final Habit? habit;

  HabitLog({
    required this.id,
    required this.habitId,
    required this.userId,
    required this.completedAt,
    required this.points,
    this.streakCount = 1,
    this.timeBonusApplied = false,
    this.note,
    this.habit,
  });

  factory HabitLog.fromJson(Map<String, dynamic> json) => HabitLog(
        id: json['id'],
        habitId: json['habit_id'],
        userId: json['user_id'],
        completedAt: DateTime.parse(json['completed_at']),
        points: json['points'],
        streakCount: json['streak_count'] ?? 1,
        timeBonusApplied: json['time_bonus_applied'] ?? false,
        note: json['notes'] ?? json['note'],  // 'notes' or 'note' field
        habit: json['habit'] != null ? Habit.fromJson(json['habit']) : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'habit_id': habitId,
        'user_id': userId,
        'completed_at': completedAt.toIso8601String(),
        'points': points,
        'streak_count': streakCount,
        'time_bonus_applied': timeBonusApplied,
        'note': note,
      };

  HabitLog copyWith({
    String? id,
    String? habitId,
    String? userId,
    DateTime? completedAt,
    int? points,
    int? streakCount,
    bool? timeBonusApplied,
    String? note,
    Habit? habit,
  }) {
    return HabitLog(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      userId: userId ?? this.userId,
      completedAt: completedAt ?? this.completedAt,
      points: points ?? this.points,
      streakCount: streakCount ?? this.streakCount,
      timeBonusApplied: timeBonusApplied ?? this.timeBonusApplied,
      note: note ?? this.note,
      habit: habit ?? this.habit,
    );
  }
}