
class Crystal {
  final String id;
  final String userId;
  final int blueCrystals;
  final int greenCrystals;
  final int goldCrystals;
  final int rainbowCrystals;
  final DateTime updatedAt;

  Crystal({
    required this.id,
    required this.userId,
    this.blueCrystals = 0,
    this.greenCrystals = 0,
    this.goldCrystals = 0,
    this.rainbowCrystals = 0,
    required this.updatedAt,
  });

  factory Crystal.fromJson(Map<String, dynamic> json) => Crystal(
        id: json['id'],
        userId: json['user_id'],
        blueCrystals: json['blue_crystals'] ?? 0,
        greenCrystals: json['green_crystals'] ?? 0,
        goldCrystals: json['gold_crystals'] ?? 0,
        rainbowCrystals: json['rainbow_crystals'] ?? 0,
        updatedAt: DateTime.parse(json['updated_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'blue_crystals': blueCrystals,
        'green_crystals': greenCrystals,
        'gold_crystals': goldCrystals,
        'rainbow_crystals': rainbowCrystals,
        'updated_at': updatedAt.toIso8601String(),
      };

  Crystal copyWith({
    String? id,
    String? userId,
    int? blueCrystals,
    int? greenCrystals,
    int? goldCrystals,
    int? rainbowCrystals,
    DateTime? updatedAt,
  }) {
    return Crystal(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      blueCrystals: blueCrystals ?? this.blueCrystals,
      greenCrystals: greenCrystals ?? this.greenCrystals,
      goldCrystals: goldCrystals ?? this.goldCrystals,
      rainbowCrystals: rainbowCrystals ?? this.rainbowCrystals,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Get total crystals count
  int get totalCrystals => blueCrystals + greenCrystals + goldCrystals + rainbowCrystals;

  // Get crystal amount by type
  int getCrystalAmount(String type) {
    switch (type.toLowerCase()) {
      case 'blue':
        return blueCrystals;
      case 'green':
        return greenCrystals;
      case 'gold':
        return goldCrystals;
      case 'rainbow':
        return rainbowCrystals;
      default:
        return 0;
    }
  }

  // Check if user has enough crystals of a specific type
  bool hasEnough(String type, int amount) {
    return getCrystalAmount(type) >= amount;
  }

  // Add crystals of a specific type
  Crystal addCrystals(String type, int amount) {
    switch (type.toLowerCase()) {
      case 'blue':
        return copyWith(blueCrystals: blueCrystals + amount, updatedAt: DateTime.now());
      case 'green':
        return copyWith(greenCrystals: greenCrystals + amount, updatedAt: DateTime.now());
      case 'gold':
        return copyWith(goldCrystals: goldCrystals + amount, updatedAt: DateTime.now());
      case 'rainbow':
        return copyWith(rainbowCrystals: rainbowCrystals + amount, updatedAt: DateTime.now());
      default:
        return this;
    }
  }

  // Spend crystals of a specific type
  Crystal? spendCrystals(String type, int amount) {
    if (!hasEnough(type, amount)) return null;
    
    switch (type.toLowerCase()) {
      case 'blue':
        return copyWith(blueCrystals: blueCrystals - amount, updatedAt: DateTime.now());
      case 'green':
        return copyWith(greenCrystals: greenCrystals - amount, updatedAt: DateTime.now());
      case 'gold':
        return copyWith(goldCrystals: goldCrystals - amount, updatedAt: DateTime.now());
      case 'rainbow':
        return copyWith(rainbowCrystals: rainbowCrystals - amount, updatedAt: DateTime.now());
      default:
        return null;
    }
  }
}

class CrystalLog {
  final String id;
  final String userId;
  final String crystalType; // 'blue', 'green', 'gold', 'rainbow'
  final int amount; // Positive for earned, negative for spent
  final String source; // 'habit_complete', 'streak_bonus', 'raid_reward', 'friend_support', 'gacha_spend', 'purchase'
  final String? sourceId; // Related ID (habit_id, raid_id, etc.)
  final DateTime createdAt;

  CrystalLog({
    required this.id,
    required this.userId,
    required this.crystalType,
    required this.amount,
    required this.source,
    this.sourceId,
    required this.createdAt,
  });

  factory CrystalLog.fromJson(Map<String, dynamic> json) => CrystalLog(
        id: json['id'],
        userId: json['user_id'],
        crystalType: json['crystal_type'],
        amount: json['amount'],
        source: json['source'],
        sourceId: json['source_id'],
        createdAt: DateTime.parse(json['created_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'crystal_type': crystalType,
        'amount': amount,
        'source': source,
        'source_id': sourceId,
        'created_at': createdAt.toIso8601String(),
      };

  CrystalLog copyWith({
    String? id,
    String? userId,
    String? crystalType,
    int? amount,
    String? source,
    String? sourceId,
    DateTime? createdAt,
  }) {
    return CrystalLog(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      crystalType: crystalType ?? this.crystalType,
      amount: amount ?? this.amount,
      source: source ?? this.source,
      sourceId: sourceId ?? this.sourceId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // Check if this is an earning (positive amount) or spending (negative amount)
  bool get isEarning => amount > 0;
  bool get isSpending => amount < 0;

  // Get absolute amount
  int get absoluteAmount => amount.abs();

  // Get user-friendly source description
  String get sourceDescription {
    switch (source) {
      case 'habit_complete':
        return 'Habit Completion';
      case 'streak_bonus':
        return 'Streak Bonus';
      case 'raid_reward':
        return 'Raid Reward';
      case 'friend_support':
        return 'Friend Support';
      case 'gacha_spend':
        return 'Gacha Roll';
      case 'purchase':
        return 'Purchase';
      case 'daily_login':
        return 'Daily Login';
      case 'achievement':
        return 'Achievement Reward';
      case 'guild_reward':
        return 'Guild Reward';
      default:
        return source.replaceAll('_', ' ').split(' ')
            .map((word) => word[0].toUpperCase() + word.substring(1))
            .join(' ');
    }
  }

  // Get crystal type display name
  String get crystalTypeDisplayName {
    switch (crystalType.toLowerCase()) {
      case 'blue':
        return 'Blue Crystal';
      case 'green':
        return 'Green Crystal';
      case 'gold':
        return 'Gold Crystal';
      case 'rainbow':
        return 'Rainbow Crystal';
      default:
        return crystalType;
    }
  }
}