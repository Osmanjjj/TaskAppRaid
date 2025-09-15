class RankingEntry {
  final String id;
  final String username;
  final int level;
  final String? avatarUrl;
  final int totalPoints;
  final int rank;
  final int? pointsEarned;
  final int? habitsCompleted;
  final int? raidsParticipated;
  final int? totalDamage;
  final int? maxStreak;
  final int? habitsWithStreaks;

  RankingEntry({
    required this.id,
    required this.username,
    required this.level,
    this.avatarUrl,
    required this.totalPoints,
    required this.rank,
    this.pointsEarned,
    this.habitsCompleted,
    this.raidsParticipated,
    this.totalDamage,
    this.maxStreak,
    this.habitsWithStreaks,
  });

  factory RankingEntry.fromJson(Map<String, dynamic> json) {
    return RankingEntry(
      id: json['id'],
      username: json['username'] ?? 'Unknown',
      level: json['level'] ?? 1,
      avatarUrl: json['avatar_url'],
      totalPoints: json['total_points'] ?? json['points_earned'] ?? 0,
      rank: json['rank'] ?? 0,
      pointsEarned: json['points_earned'],
      habitsCompleted: json['habits_completed'],
      raidsParticipated: json['raids_participated'],
      totalDamage: json['total_damage'],
      maxStreak: json['max_streak'],
      habitsWithStreaks: json['habits_with_streaks'],
    );
  }
}

class GuildRanking {
  final String id;
  final String name;
  final String? description;
  final int memberCount;
  final int totalPoints;
  final int averagePoints;
  final int rank;

  GuildRanking({
    required this.id,
    required this.name,
    this.description,
    required this.memberCount,
    required this.totalPoints,
    required this.averagePoints,
    required this.rank,
  });

  factory GuildRanking.fromJson(Map<String, dynamic> json) {
    return GuildRanking(
      id: json['id'],
      name: json['name'] ?? 'Unknown Guild',
      description: json['description'],
      memberCount: json['member_count'] ?? 0,
      totalPoints: json['total_points'] ?? 0,
      averagePoints: json['average_points'] ?? 0,
      rank: json['rank'] ?? 0,
    );
  }
}

class WeeklyRanking {
  final String userId;
  final String username;
  final int level;
  final String? avatarUrl;
  final int pointsEarned;
  final int habitsCompleted;
  final int raidsParticipated;
  final int rank;
  final DateTime weekStart;
  final DateTime weekEnd;

  WeeklyRanking({
    required this.userId,
    required this.username,
    required this.level,
    this.avatarUrl,
    required this.pointsEarned,
    required this.habitsCompleted,
    required this.raidsParticipated,
    required this.rank,
    required this.weekStart,
    required this.weekEnd,
  });

  factory WeeklyRanking.fromJson(Map<String, dynamic> json) {
    return WeeklyRanking(
      userId: json['id'] ?? json['user_id'],
      username: json['username'] ?? 'Unknown',
      level: json['level'] ?? 1,
      avatarUrl: json['avatar_url'],
      pointsEarned: json['points_earned'] ?? 0,
      habitsCompleted: json['habits_completed'] ?? 0,
      raidsParticipated: json['raids_participated'] ?? 0,
      rank: json['rank'] ?? 0,
      weekStart: json['week_start'] != null 
          ? DateTime.parse(json['week_start'])
          : DateTime.now(),
      weekEnd: json['week_end'] != null
          ? DateTime.parse(json['week_end'])
          : DateTime.now(),
    );
  }

  RankingEntry toRankingEntry() {
    return RankingEntry(
      id: userId,
      username: username,
      level: level,
      avatarUrl: avatarUrl,
      totalPoints: pointsEarned,
      rank: rank,
      pointsEarned: pointsEarned,
      habitsCompleted: habitsCompleted,
      raidsParticipated: raidsParticipated,
    );
  }
}

class MonthlyRanking {
  final String userId;
  final String username;
  final int level;
  final String? avatarUrl;
  final int pointsEarned;
  final int habitsCompleted;
  final int raidsParticipated;
  final int rank;
  final DateTime monthStart;
  final DateTime monthEnd;

  MonthlyRanking({
    required this.userId,
    required this.username,
    required this.level,
    this.avatarUrl,
    required this.pointsEarned,
    required this.habitsCompleted,
    required this.raidsParticipated,
    required this.rank,
    required this.monthStart,
    required this.monthEnd,
  });

  factory MonthlyRanking.fromJson(Map<String, dynamic> json) {
    return MonthlyRanking(
      userId: json['id'] ?? json['user_id'],
      username: json['username'] ?? 'Unknown',
      level: json['level'] ?? 1,
      avatarUrl: json['avatar_url'],
      pointsEarned: json['points_earned'] ?? 0,
      habitsCompleted: json['habits_completed'] ?? 0,
      raidsParticipated: json['raids_participated'] ?? 0,
      rank: json['rank'] ?? 0,
      monthStart: json['month_start'] != null
          ? DateTime.parse(json['month_start'])
          : DateTime.now(),
      monthEnd: json['month_end'] != null
          ? DateTime.parse(json['month_end'])
          : DateTime.now(),
    );
  }

  RankingEntry toRankingEntry() {
    return RankingEntry(
      id: userId,
      username: username,
      level: level,
      avatarUrl: avatarUrl,
      totalPoints: pointsEarned,
      rank: rank,
      pointsEarned: pointsEarned,
      habitsCompleted: habitsCompleted,
      raidsParticipated: raidsParticipated,
    );
  }
}