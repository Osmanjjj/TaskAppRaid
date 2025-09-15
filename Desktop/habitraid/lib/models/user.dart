
class User {
  final String id;
  final String? email;
  final String username;
  final String? avatarUrl;
  final String? bio;
  final int level;
  final int experience;
  final int totalPoints;
  final DateTime createdAt;
  final DateTime updatedAt;

  User({
    required this.id,
    this.email,
    required this.username,
    this.avatarUrl,
    this.bio,
    this.level = 1,
    this.experience = 0,
    this.totalPoints = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'],
        email: json['email'],
        username: json['username'],
        avatarUrl: json['avatar_url'],
        bio: json['bio'],
        level: json['level'] ?? 1,
        experience: json['experience'] ?? 0,
        totalPoints: json['total_points'] ?? 0,
        createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
        updatedAt: DateTime.parse(json['updated_at'] ?? DateTime.now().toIso8601String()),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'username': username,
        'avatar_url': avatarUrl,
        'bio': bio,
        'level': level,
        'experience': experience,
        'total_points': totalPoints,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  User copyWith({
    String? id,
    String? email,
    String? username,
    String? avatarUrl,
    String? bio,
    int? level,
    int? experience,
    int? totalPoints,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      level: level ?? this.level,
      experience: experience ?? this.experience,
      totalPoints: totalPoints ?? this.totalPoints,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Calculate experience needed for next level
  int get experienceNeededForNextLevel {
    final nextLevelExp = calculateExperienceForLevel(level + 1);
    return nextLevelExp - experience;
  }

  // Calculate experience for a given level
  static int calculateExperienceForLevel(int level) {
    // Using a simple exponential formula: level^2 * 100
    return (level * level) * 100;
  }

  // Calculate progress to next level (0.0 to 1.0)
  double get levelProgress {
    final currentLevelExp = calculateExperienceForLevel(level);
    final nextLevelExp = calculateExperienceForLevel(level + 1);
    final expInCurrentLevel = experience - currentLevelExp;
    final expNeededForLevel = nextLevelExp - currentLevelExp;
    
    if (expNeededForLevel <= 0) return 1.0;
    return (expInCurrentLevel / expNeededForLevel).clamp(0.0, 1.0);
  }

  // Check if user should level up
  bool get shouldLevelUp {
    return experience >= calculateExperienceForLevel(level + 1);
  }

  // Calculate what level the user should be based on experience
  int get calculatedLevel {
    int level = 1;
    while (experience >= calculateExperienceForLevel(level + 1)) {
      level++;
    }
    return level;
  }

  // Get display name (username or email)
  String get displayName => username.isNotEmpty ? username : email ?? 'User';

  // Get initials for avatar
  String get initials {
    final name = displayName;
    if (name.isEmpty) return '?';
    
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    } else {
      return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
    }
  }
}

class Friendship {
  final String id;
  final String userId;
  final String friendId;
  final String status; // 'pending', 'accepted', 'blocked'
  final DateTime createdAt;

  // Related objects (not from database directly)
  final User? user;
  final User? friend;

  Friendship({
    required this.id,
    required this.userId,
    required this.friendId,
    this.status = 'pending',
    required this.createdAt,
    this.user,
    this.friend,
  });

  factory Friendship.fromJson(Map<String, dynamic> json) => Friendship(
        id: json['id'],
        userId: json['user_id'],
        friendId: json['friend_id'],
        status: json['status'] ?? 'pending',
        createdAt: DateTime.parse(json['created_at']),
        user: json['user'] != null ? User.fromJson(json['user']) : null,
        friend: json['friend'] != null ? User.fromJson(json['friend']) : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'friend_id': friendId,
        'status': status,
        'created_at': createdAt.toIso8601String(),
      };

  Friendship copyWith({
    String? id,
    String? userId,
    String? friendId,
    String? status,
    DateTime? createdAt,
    User? user,
    User? friend,
  }) {
    return Friendship(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      friendId: friendId ?? this.friendId,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      user: user ?? this.user,
      friend: friend ?? this.friend,
    );
  }

  // Check status
  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isBlocked => status == 'blocked';

  // Get friend's display name
  String get friendDisplayName => friend?.displayName ?? 'Unknown User';
}

class Support {
  final String id;
  final String supporterId;
  final String supportedId;
  final String habitId;
  final String? message;
  final DateTime createdAt;

  // Related objects (not from database directly)
  final User? supporter;
  final User? supported;
  final Map<String, dynamic>? habit;

  Support({
    required this.id,
    required this.supporterId,
    required this.supportedId,
    required this.habitId,
    this.message,
    required this.createdAt,
    this.supporter,
    this.supported,
    this.habit,
  });

  factory Support.fromJson(Map<String, dynamic> json) => Support(
        id: json['id'],
        supporterId: json['supporter_id'],
        supportedId: json['supported_id'],
        habitId: json['habit_id'],
        message: json['message'],
        createdAt: DateTime.parse(json['created_at']),
        supporter: json['supporter'] != null
            ? User.fromJson(json['supporter'])
            : null,
        supported: json['supported'] != null
            ? User.fromJson(json['supported'])
            : null,
        habit: json['habit'],
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'supporter_id': supporterId,
        'supported_id': supportedId,
        'habit_id': habitId,
        'message': message,
        'created_at': createdAt.toIso8601String(),
      };

  Support copyWith({
    String? id,
    String? supporterId,
    String? supportedId,
    String? habitId,
    String? message,
    DateTime? createdAt,
    User? supporter,
    User? supported,
    Map<String, dynamic>? habit,
  }) {
    return Support(
      id: id ?? this.id,
      supporterId: supporterId ?? this.supporterId,
      supportedId: supportedId ?? this.supportedId,
      habitId: habitId ?? this.habitId,
      message: message ?? this.message,
      createdAt: createdAt ?? this.createdAt,
      supporter: supporter ?? this.supporter,
      supported: supported ?? this.supported,
      habit: habit ?? this.habit,
    );
  }

  // Get supporter's display name
  String get supporterDisplayName => supporter?.displayName ?? 'Unknown User';

  // Get supported user's display name
  String get supportedDisplayName => supported?.displayName ?? 'Unknown User';

  // Get habit title
  String get habitTitle => habit?['title'] ?? 'Unknown Habit';
}

class RankingEntry {
  final String userId;
  final int value;
  final int rank;

  // Related objects (not from database directly)
  final User? user;

  RankingEntry({
    required this.userId,
    required this.value,
    required this.rank,
    this.user,
  });

  factory RankingEntry.fromJson(Map<String, dynamic> json) => RankingEntry(
        userId: json['user_id'],
        value: json['value'],
        rank: json['rank'],
        user: json['user'] != null ? User.fromJson(json['user']) : null,
      );

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'value': value,
        'rank': rank,
      };

  // Get user display name
  String get userDisplayName => user?.displayName ?? 'Unknown User';
}

class Ranking {
  final String id;
  final String rankingType; // 'weekly_completion', 'monthly_points', 'raid_damage', 'guild'
  final DateTime periodStart;
  final DateTime periodEnd;
  final List<RankingEntry> data;
  final DateTime createdAt;

  Ranking({
    required this.id,
    required this.rankingType,
    required this.periodStart,
    required this.periodEnd,
    required this.data,
    required this.createdAt,
  });

  factory Ranking.fromJson(Map<String, dynamic> json) {
    List<RankingEntry> dataList = [];
    
    if (json['data'] != null) {
      if (json['data'] is List) {
        dataList = (json['data'] as List)
            .map((entry) => RankingEntry.fromJson(entry))
            .toList();
      }
    }

    return Ranking(
      id: json['id'],
      rankingType: json['ranking_type'],
      periodStart: DateTime.parse(json['period_start']),
      periodEnd: DateTime.parse(json['period_end']),
      data: dataList,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'ranking_type': rankingType,
        'period_start': periodStart.toIso8601String(),
        'period_end': periodEnd.toIso8601String(),
        'data': data.map((entry) => entry.toJson()).toList(),
        'created_at': createdAt.toIso8601String(),
      };

  // Get ranking type display name
  String get rankingTypeDisplayName {
    switch (rankingType) {
      case 'weekly_completion':
        return 'Weekly Completions';
      case 'monthly_points':
        return 'Monthly Points';
      case 'raid_damage':
        return 'Raid Damage';
      case 'guild':
        return 'Guild Ranking';
      default:
        return rankingType.replaceAll('_', ' ').split(' ')
            .map((word) => word[0].toUpperCase() + word.substring(1))
            .join(' ');
    }
  }

  // Find user rank by user ID
  int? findUserRank(String userId) {
    try {
      final entry = data.firstWhere((entry) => entry.userId == userId);
      return entry.rank;
    } catch (e) {
      return null;
    }
  }

  // Get top N entries
  List<RankingEntry> getTopEntries(int n) {
    return data.take(n).toList();
  }
}