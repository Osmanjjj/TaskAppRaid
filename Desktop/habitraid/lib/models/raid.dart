class RaidBoss {
  final String id;
  final String name;
  final String? description;
  final String? imageUrl;
  final String difficulty;
  final int maxHp;
  final int attackPower;
  final int defense;
  final Map<String, dynamic> rewards;
  final DateTime createdAt;

  RaidBoss({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    required this.difficulty,
    required this.maxHp,
    required this.attackPower,
    required this.defense,
    required this.rewards,
    required this.createdAt,
  });

  factory RaidBoss.fromJson(Map<String, dynamic> json) {
    return RaidBoss(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      imageUrl: json['image_url'],
      difficulty: json['difficulty'],
      maxHp: json['max_hp'],
      attackPower: json['attack_power'],
      defense: json['defense'],
      rewards: json['rewards'] ?? {},
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}

class RaidBattle {
  final String id;
  final String bossId;
  final String? bossName;
  final String? imageUrl;
  final String? difficulty;
  final int totalHp;
  final int currentHp;
  final DateTime startTime;
  final DateTime endTime;
  final String status;
  final int participantCount;
  final int totalDamage;
  final DateTime createdAt;
  final DateTime updatedAt;

  RaidBattle({
    required this.id,
    required this.bossId,
    this.bossName,
    this.imageUrl,
    this.difficulty,
    required this.totalHp,
    required this.currentHp,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.participantCount,
    required this.totalDamage,
    required this.createdAt,
    required this.updatedAt,
  });

  factory RaidBattle.fromJson(Map<String, dynamic> json) {
    return RaidBattle(
      id: json['id'],
      bossId: json['boss_id'],
      bossName: json['boss_name'],
      imageUrl: json['image_url'],
      difficulty: json['difficulty'],
      totalHp: json['total_hp'],
      currentHp: json['current_hp'],
      startTime: DateTime.parse(json['start_time']),
      endTime: DateTime.parse(json['end_time']),
      status: json['status'],
      participantCount: json['participant_count'] ?? 0,
      totalDamage: json['total_damage'] ?? 0,
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  double get hpPercentage => (currentHp / totalHp * 100).clamp(0, 100);
  
  bool get isActive => status == 'active' && DateTime.now().isBefore(endTime);
  
  Duration get remainingTime {
    final now = DateTime.now();
    if (now.isAfter(endTime)) {
      return Duration.zero;
    }
    return endTime.difference(now);
  }

  String get difficultyText {
    switch (difficulty) {
      case 'easy':
        return 'かんたん';
      case 'normal':
        return 'ふつう';
      case 'hard':
        return 'むずかしい';
      case 'extreme':
        return '超難関';
      default:
        return difficulty ?? '';
    }
  }
}

class BattleParticipant {
  final String id;
  final String raidId;
  final String userId;
  final String? username;
  final int damageDealt;
  final int attackCount;
  final DateTime? lastAttackAt;
  final int? rank;
  final Map<String, dynamic>? rewards;
  final DateTime joinedAt;

  BattleParticipant({
    required this.id,
    required this.raidId,
    required this.userId,
    this.username,
    required this.damageDealt,
    required this.attackCount,
    this.lastAttackAt,
    this.rank,
    this.rewards,
    required this.joinedAt,
  });

  factory BattleParticipant.fromJson(Map<String, dynamic> json) {
    return BattleParticipant(
      id: json['id'],
      raidId: json['raid_id'],
      userId: json['user_id'],
      username: json['username'],
      damageDealt: json['damage_dealt'] ?? 0,
      attackCount: json['attack_count'] ?? 0,
      lastAttackAt: json['last_attack_at'] != null 
          ? DateTime.parse(json['last_attack_at'])
          : null,
      rank: json['rank'],
      rewards: json['rewards'],
      joinedAt: DateTime.parse(json['joined_at']),
    );
  }
}

class DamageLog {
  final String id;
  final String raidId;
  final String userId;
  final String? username;
  final int damage;
  final String? skillUsed;
  final bool criticalHit;
  final DateTime createdAt;

  DamageLog({
    required this.id,
    required this.raidId,
    required this.userId,
    this.username,
    required this.damage,
    this.skillUsed,
    required this.criticalHit,
    required this.createdAt,
  });

  factory DamageLog.fromJson(Map<String, dynamic> json) {
    return DamageLog(
      id: json['id'],
      raidId: json['raid_id'],
      userId: json['user_id'],
      username: json['username'],
      damage: json['damage'],
      skillUsed: json['skill_used'],
      criticalHit: json['critical_hit'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}