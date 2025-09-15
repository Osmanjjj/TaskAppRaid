class Achievement {
  final String id;
  final String name;
  final String? description;
  final String? category;
  final int tier;
  final String requirementType;
  final int requirementValue;
  final String? rewardType;
  final int? rewardValue;
  final Map<String, dynamic>? rewardData;
  final String? icon;
  final int sortOrder;
  final bool isHidden;
  final DateTime createdAt;

  Achievement({
    required this.id,
    required this.name,
    this.description,
    this.category,
    required this.tier,
    required this.requirementType,
    required this.requirementValue,
    this.rewardType,
    this.rewardValue,
    this.rewardData,
    this.icon,
    required this.sortOrder,
    required this.isHidden,
    required this.createdAt,
  });

  factory Achievement.fromJson(Map<String, dynamic> json) {
    return Achievement(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      category: json['category'],
      tier: json['tier'] ?? 1,
      requirementType: json['requirement_type'],
      requirementValue: json['requirement_value'] ?? 0,
      rewardType: json['reward_type'],
      rewardValue: json['reward_value'],
      rewardData: json['reward_data'],
      icon: json['icon'],
      sortOrder: json['sort_order'] ?? 0,
      isHidden: json['is_hidden'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'tier': tier,
      'requirement_type': requirementType,
      'requirement_value': requirementValue,
      'reward_type': rewardType,
      'reward_value': rewardValue,
      'reward_data': rewardData,
      'icon': icon,
      'sort_order': sortOrder,
      'is_hidden': isHidden,
      'created_at': createdAt.toIso8601String(),
    };
  }

  // Tierに応じた色を取得
  int get tierColor {
    switch (tier) {
      case 1:
        return 0xFFCD7F32; // ブロンズ
      case 2:
        return 0xFFC0C0C0; // シルバー
      case 3:
        return 0xFFFFD700; // ゴールド
      case 4:
        return 0xFFE5E4E2; // プラチナ
      case 5:
        return 0xFFB9F2FF; // ダイヤモンド
      default:
        return 0xFF808080; // グレー
    }
  }

  // Tierの名前を取得
  String get tierName {
    switch (tier) {
      case 1:
        return 'ブロンズ';
      case 2:
        return 'シルバー';
      case 3:
        return 'ゴールド';
      case 4:
        return 'プラチナ';
      case 5:
        return 'レジェンド';
      default:
        return '不明';
    }
  }

  // カテゴリーのアイコンを取得
  String get categoryIcon {
    switch (category) {
      case 'habit':
        return '📝';
      case 'character':
        return '⚔️';
      case 'gacha':
        return '🎰';
      case 'battle':
        return '⚔️';
      case 'social':
        return '👥';
      case 'special':
        return '⭐';
      default:
        return '🏆';
    }
  }
}

class UserAchievement {
  final String id;
  final String userId;
  final String achievementId;
  final int progress;
  final DateTime? completedAt;
  final DateTime? claimedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Achievement? achievement;

  UserAchievement({
    required this.id,
    required this.userId,
    required this.achievementId,
    required this.progress,
    this.completedAt,
    this.claimedAt,
    required this.createdAt,
    required this.updatedAt,
    this.achievement,
  });

  factory UserAchievement.fromJson(Map<String, dynamic> json) {
    return UserAchievement(
      id: json['id'],
      userId: json['user_id'],
      achievementId: json['achievement_id'],
      progress: json['progress'] ?? 0,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'])
          : null,
      claimedAt: json['claimed_at'] != null
          ? DateTime.parse(json['claimed_at'])
          : null,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      achievement: json['achievement'] != null
          ? Achievement.fromJson(json['achievement'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'achievement_id': achievementId,
      'progress': progress,
      'completed_at': completedAt?.toIso8601String(),
      'claimed_at': claimedAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'achievement': achievement?.toJson(),
    };
  }

  // 達成率を計算
  double get progressPercentage {
    if (achievement == null) return 0;
    final requirement = achievement!.requirementValue;
    if (requirement <= 0) return 0;
    return (progress / requirement).clamp(0.0, 1.0);
  }

  // 達成済みかどうか
  bool get isCompleted => completedAt != null;

  // 報酬受け取り済みかどうか
  bool get isClaimed => claimedAt != null;
}