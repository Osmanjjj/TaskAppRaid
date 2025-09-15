
class SubscriptionFeatures {
  final bool? adFree;
  final double? crystalBonus;
  final bool? unlimitedHabits;
  final bool? detailedStats;
  final bool? createGuild;
  final bool? customQuests;
  final bool? specialStamps;
  final bool? exclusiveCharacter;
  final bool? specialSkills;
  final bool? eventPriority;
  final bool? backupData;
  final bool? prioritySupport;

  SubscriptionFeatures({
    this.adFree,
    this.crystalBonus,
    this.unlimitedHabits,
    this.detailedStats,
    this.createGuild,
    this.customQuests,
    this.specialStamps,
    this.exclusiveCharacter,
    this.specialSkills,
    this.eventPriority,
    this.backupData,
    this.prioritySupport,
  });

  factory SubscriptionFeatures.fromJson(Map<String, dynamic> json) => SubscriptionFeatures(
        adFree: json['ad_free'],
        crystalBonus: json['crystal_bonus']?.toDouble(),
        unlimitedHabits: json['unlimited_habits'],
        detailedStats: json['detailed_stats'],
        createGuild: json['create_guild'],
        customQuests: json['custom_quests'],
        specialStamps: json['special_stamps'],
        exclusiveCharacter: json['exclusive_character'],
        specialSkills: json['special_skills'],
        eventPriority: json['event_priority'],
        backupData: json['backup_data'],
        prioritySupport: json['priority_support'],
      );

  Map<String, dynamic> toJson() => {
        'ad_free': adFree,
        'crystal_bonus': crystalBonus,
        'unlimited_habits': unlimitedHabits,
        'detailed_stats': detailedStats,
        'create_guild': createGuild,
        'custom_quests': customQuests,
        'special_stamps': specialStamps,
        'exclusive_character': exclusiveCharacter,
        'special_skills': specialSkills,
        'event_priority': eventPriority,
        'backup_data': backupData,
        'priority_support': prioritySupport,
      };

  // Get list of enabled features
  List<String> get enabledFeatures {
    final features = <String>[];
    
    if (adFree == true) features.add('Ad Free Experience');
    if (crystalBonus != null && crystalBonus! > 1.0) {
      features.add('${(crystalBonus! * 100).toInt()}% Crystal Bonus');
    }
    if (unlimitedHabits == true) features.add('Unlimited Habits');
    if (detailedStats == true) features.add('Detailed Statistics');
    if (createGuild == true) features.add('Create Guilds');
    if (customQuests == true) features.add('Custom Quests');
    if (specialStamps == true) features.add('Special Stamps');
    if (exclusiveCharacter == true) features.add('Exclusive Characters');
    if (specialSkills == true) features.add('Special Skills');
    if (eventPriority == true) features.add('Event Priority');
    if (backupData == true) features.add('Data Backup');
    if (prioritySupport == true) features.add('Priority Support');
    
    return features;
  }
}

class SubscriptionPlan {
  final String id;
  final String name;
  final String type; // 'basic_premium', 'guild_premium', 'battle_pass'
  final int price; // Price in yen
  final SubscriptionFeatures features;
  final bool isActive;

  SubscriptionPlan({
    required this.id,
    required this.name,
    required this.type,
    required this.price,
    required this.features,
    this.isActive = true,
  });

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    SubscriptionFeatures features;
    if (json['features'] is Map) {
      features = SubscriptionFeatures.fromJson(
        Map<String, dynamic>.from(json['features']),
      );
    } else {
      features = SubscriptionFeatures();
    }

    return SubscriptionPlan(
      id: json['id'],
      name: json['name'],
      type: json['type'],
      price: json['price'],
      features: features,
      isActive: json['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'price': price,
        'features': features.toJson(),
        'is_active': isActive,
      };

  SubscriptionPlan copyWith({
    String? id,
    String? name,
    String? type,
    int? price,
    SubscriptionFeatures? features,
    bool? isActive,
  }) {
    return SubscriptionPlan(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      price: price ?? this.price,
      features: features ?? this.features,
      isActive: isActive ?? this.isActive,
    );
  }

  // Format price as currency
  String get formattedPrice => '¥${price.toString()}';

  // Get monthly price display
  String get monthlyPriceDisplay => '$formattedPrice/月';

  // Get plan type display name
  String get typeDisplayName {
    switch (type) {
      case 'basic_premium':
        return 'Basic Premium';
      case 'guild_premium':
        return 'Guild Premium';
      case 'battle_pass':
        return 'Battle Pass';
      default:
        return type.replaceAll('_', ' ').split(' ')
            .map((word) => word[0].toUpperCase() + word.substring(1))
            .join(' ');
    }
  }

  // Get plan description based on type
  String get description {
    switch (type) {
      case 'basic_premium':
        return 'Enhanced experience with ad-free gameplay and crystal bonuses';
      case 'guild_premium':
        return 'Create and manage guilds with custom features';
      case 'battle_pass':
        return 'Exclusive characters and battle content access';
      default:
        return 'Premium subscription plan';
    }
  }

  // Check if plan offers specific feature
  bool hasFeature(String feature) {
    switch (feature.toLowerCase()) {
      case 'ad_free':
        return features.adFree == true;
      case 'crystal_bonus':
        return features.crystalBonus != null && features.crystalBonus! > 1.0;
      case 'unlimited_habits':
        return features.unlimitedHabits == true;
      case 'detailed_stats':
        return features.detailedStats == true;
      case 'create_guild':
        return features.createGuild == true;
      case 'custom_quests':
        return features.customQuests == true;
      case 'special_stamps':
        return features.specialStamps == true;
      case 'exclusive_character':
        return features.exclusiveCharacter == true;
      case 'special_skills':
        return features.specialSkills == true;
      case 'event_priority':
        return features.eventPriority == true;
      case 'backup_data':
        return features.backupData == true;
      case 'priority_support':
        return features.prioritySupport == true;
      default:
        return false;
    }
  }
}

class UserSubscription {
  final String id;
  final String userId;
  final String planId;
  final String status; // 'active', 'cancelled', 'expired'
  final DateTime startDate;
  final DateTime endDate;
  final bool autoRenew;
  final DateTime createdAt;

  // Related objects (not from database directly)
  final SubscriptionPlan? plan;

  UserSubscription({
    required this.id,
    required this.userId,
    required this.planId,
    this.status = 'active',
    required this.startDate,
    required this.endDate,
    this.autoRenew = true,
    required this.createdAt,
    this.plan,
  });

  factory UserSubscription.fromJson(Map<String, dynamic> json) =>
      UserSubscription(
        id: json['id'],
        userId: json['user_id'],
        planId: json['plan_id'],
        status: json['status'] ?? 'active',
        startDate: DateTime.parse(json['start_date']),
        endDate: DateTime.parse(json['end_date']),
        autoRenew: json['auto_renew'] ?? true,
        createdAt: DateTime.parse(json['created_at']),
        plan: json['plan'] != null
            ? SubscriptionPlan.fromJson(json['plan'])
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'plan_id': planId,
        'status': status,
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'auto_renew': autoRenew,
        'created_at': createdAt.toIso8601String(),
      };

  UserSubscription copyWith({
    String? id,
    String? userId,
    String? planId,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
    bool? autoRenew,
    DateTime? createdAt,
    SubscriptionPlan? plan,
  }) {
    return UserSubscription(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      planId: planId ?? this.planId,
      status: status ?? this.status,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      autoRenew: autoRenew ?? this.autoRenew,
      createdAt: createdAt ?? this.createdAt,
      plan: plan ?? this.plan,
    );
  }

  // Check subscription status
  bool get isActive => status == 'active' && !hasExpired;
  bool get isCancelled => status == 'cancelled';
  bool get isExpired => status == 'expired' || hasExpired;

  // Check if subscription has expired based on current date
  bool get hasExpired => DateTime.now().isAfter(endDate);

  // Calculate remaining time
  Duration get remainingTime {
    final now = DateTime.now();
    if (now.isAfter(endDate)) return Duration.zero;
    return endDate.difference(now);
  }

  // Format remaining time
  String get formattedRemainingTime {
    final remaining = remainingTime;
    
    if (remaining.isNegative || remaining == Duration.zero) {
      return 'Expired';
    }
    
    if (remaining.inDays > 0) {
      return '${remaining.inDays} days remaining';
    } else if (remaining.inHours > 0) {
      return '${remaining.inHours} hours remaining';
    } else {
      return '${remaining.inMinutes} minutes remaining';
    }
  }

  // Check if renewal is approaching (within 7 days)
  bool get isRenewalApproaching {
    final now = DateTime.now();
    final renewalThreshold = endDate.subtract(Duration(days: 7));
    return now.isAfter(renewalThreshold) && now.isBefore(endDate);
  }

  // Get plan name
  String get planName => plan?.name ?? 'Unknown Plan';

  // Get plan type
  String get planType => plan?.type ?? '';

  // Check if user has specific feature
  bool hasFeature(String feature) {
    if (!isActive) return false;
    return plan?.hasFeature(feature) ?? false;
  }

  // Get crystal bonus multiplier
  double get crystalBonusMultiplier {
    if (!isActive) return 1.0;
    return plan?.features.crystalBonus ?? 1.0;
  }

  // Get subscription period in days
  int get subscriptionPeriodDays => endDate.difference(startDate).inDays;

  // Get days since subscription started
  int get daysSinceStart => DateTime.now().difference(startDate).inDays;

  // Calculate usage percentage
  double get usagePercentage {
    final totalDays = subscriptionPeriodDays;
    final usedDays = daysSinceStart;
    
    if (totalDays <= 0) return 0.0;
    return (usedDays / totalDays).clamp(0.0, 1.0);
  }
}