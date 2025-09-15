class UserProfile {
  final String id;
  final String username;
  final String? avatarUrl;
  final String? bio;
  final int level;
  final int totalExperience;
  final int currentBp;
  final int maxBp;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.id,
    required this.username,
    this.avatarUrl,
    this.bio,
    required this.level,
    required this.totalExperience,
    required this.currentBp,
    required this.maxBp,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'],
      username: json['username'],
      avatarUrl: json['avatar_url'],
      bio: json['bio'],
      level: json['level'],
      totalExperience: json['total_experience'],
      currentBp: json['current_bp'],
      maxBp: json['max_bp'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'avatar_url': avatarUrl,
      'bio': bio,
      'level': level,
      'total_experience': totalExperience,
      'current_bp': currentBp,
      'max_bp': maxBp,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Calculate level progress percentage
  double get levelProgress {
    final currentLevelExp = _getExperienceForLevel(level);
    final nextLevelExp = _getExperienceForLevel(level + 1);
    final progress = (totalExperience - currentLevelExp) / 
                    (nextLevelExp - currentLevelExp);
    return progress.clamp(0.0, 1.0);
  }

  // Calculate required experience for a level
  int _getExperienceForLevel(int level) {
    return level * level * 100;
  }

  // Get title based on level
  String get title {
    if (level < 10) return '初心者';
    if (level < 20) return '見習い';
    if (level < 30) return '冒険者';
    if (level < 50) return '熟練者';
    if (level < 70) return '達人';
    if (level < 100) return '英雄';
    return '伝説';
  }

  UserProfile copyWith({
    String? username,
    String? avatarUrl,
    String? bio,
    int? level,
    int? totalExperience,
    int? currentBp,
    int? maxBp,
  }) {
    return UserProfile(
      id: id,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      level: level ?? this.level,
      totalExperience: totalExperience ?? this.totalExperience,
      currentBp: currentBp ?? this.currentBp,
      maxBp: maxBp ?? this.maxBp,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}