
class GuildQuestReward {
  final String type; // 'crystal', 'experience', 'item'
  final String? subType; // crystal type, item id, etc.
  final int amount;

  GuildQuestReward({
    required this.type,
    this.subType,
    required this.amount,
  });

  factory GuildQuestReward.fromJson(Map<String, dynamic> json) => GuildQuestReward(
        type: json['type'],
        subType: json['subType'],
        amount: json['amount'],
      );

  Map<String, dynamic> toJson() => {
        'type': type,
        'subType': subType,
        'amount': amount,
      };
}

class Guild {
  final String id;
  final String name;
  final String? description;
  final String? iconUrl;
  final String leaderId;
  final int maxMembers;
  final int memberCount;
  final int level;
  final int experience;
  final bool isPublic;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Related objects (not from database directly)
  final Map<String, dynamic>? leader;
  final List<GuildMember>? members;
  final List<GuildQuest>? activeQuests;

  Guild({
    required this.id,
    required this.name,
    this.description,
    this.iconUrl,
    required this.leaderId,
    this.maxMembers = 30,
    this.memberCount = 1,
    this.level = 1,
    this.experience = 0,
    this.isPublic = true,
    required this.createdAt,
    required this.updatedAt,
    this.leader,
    this.members,
    this.activeQuests,
  });

  factory Guild.fromJson(Map<String, dynamic> json) => Guild(
        id: json['id'],
        name: json['name'],
        description: json['description'],
        iconUrl: json['icon_url'],
        leaderId: json['leader_id'],
        maxMembers: json['max_members'] ?? 30,
        memberCount: json['member_count'] ?? 1,
        level: json['level'] ?? 1,
        experience: json['experience'] ?? 0,
        isPublic: json['is_public'] ?? true,
        createdAt: DateTime.parse(json['created_at']),
        updatedAt: DateTime.parse(json['updated_at']),
        leader: json['leader'],
        members: json['members'] != null
            ? (json['members'] as List)
                .map((member) => GuildMember.fromJson(member))
                .toList()
            : null,
        activeQuests: json['active_quests'] != null
            ? (json['active_quests'] as List)
                .map((quest) => GuildQuest.fromJson(quest))
                .toList()
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'icon_url': iconUrl,
        'leader_id': leaderId,
        'max_members': maxMembers,
        'member_count': memberCount,
        'level': level,
        'experience': experience,
        'is_public': isPublic,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt.toIso8601String(),
      };

  Guild copyWith({
    String? id,
    String? name,
    String? description,
    String? iconUrl,
    String? leaderId,
    int? maxMembers,
    int? memberCount,
    int? level,
    int? experience,
    bool? isPublic,
    DateTime? createdAt,
    DateTime? updatedAt,
    Map<String, dynamic>? leader,
    List<GuildMember>? members,
    List<GuildQuest>? activeQuests,
  }) {
    return Guild(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      iconUrl: iconUrl ?? this.iconUrl,
      leaderId: leaderId ?? this.leaderId,
      maxMembers: maxMembers ?? this.maxMembers,
      memberCount: memberCount ?? this.memberCount,
      level: level ?? this.level,
      experience: experience ?? this.experience,
      isPublic: isPublic ?? this.isPublic,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      leader: leader ?? this.leader,
      members: members ?? this.members,
      activeQuests: activeQuests ?? this.activeQuests,
    );
  }

  // Check if guild has space for more members
  bool get hasSpace => memberCount < maxMembers;

  // Get leader display name
  String get leaderDisplayName =>
      leader?['username'] ?? leader?['email'] ?? 'Unknown Leader';

  // Calculate experience needed for next level
  int get experienceNeededForNextLevel => (level * 1000) - experience;
}

class GuildMember {
  final String id;
  final String guildId;
  final String userId;
  final String role; // 'leader', 'officer', 'member'
  final int contributionPoints;
  final DateTime joinedAt;

  // Related objects (not from database directly)
  final Map<String, dynamic>? user;
  final Guild? guild;

  GuildMember({
    required this.id,
    required this.guildId,
    required this.userId,
    this.role = 'member',
    this.contributionPoints = 0,
    required this.joinedAt,
    this.user,
    this.guild,
  });

  factory GuildMember.fromJson(Map<String, dynamic> json) => GuildMember(
        id: json['id'],
        guildId: json['guild_id'],
        userId: json['user_id'],
        role: json['role'] ?? 'member',
        contributionPoints: json['contribution_points'] ?? 0,
        joinedAt: DateTime.parse(json['joined_at']),
        user: json['user'],
        guild: json['guild'] != null ? Guild.fromJson(json['guild']) : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'guild_id': guildId,
        'user_id': userId,
        'role': role,
        'contribution_points': contributionPoints,
        'joined_at': joinedAt.toIso8601String(),
      };

  GuildMember copyWith({
    String? id,
    String? guildId,
    String? userId,
    String? role,
    int? contributionPoints,
    DateTime? joinedAt,
    Map<String, dynamic>? user,
    Guild? guild,
  }) {
    return GuildMember(
      id: id ?? this.id,
      guildId: guildId ?? this.guildId,
      userId: userId ?? this.userId,
      role: role ?? this.role,
      contributionPoints: contributionPoints ?? this.contributionPoints,
      joinedAt: joinedAt ?? this.joinedAt,
      user: user ?? this.user,
      guild: guild ?? this.guild,
    );
  }

  // Check role permissions
  bool get isLeader => role == 'leader';
  bool get isOfficer => role == 'officer';
  bool get isMember => role == 'member';
  bool get canManageMembers => isLeader || isOfficer;
  bool get canEditGuild => isLeader;

  // Get user display name
  String get userDisplayName =>
      user?['username'] ?? user?['email'] ?? 'Unknown User';

  // Get role display name
  String get roleDisplayName {
    switch (role) {
      case 'leader':
        return 'Leader';
      case 'officer':
        return 'Officer';
      case 'member':
        return 'Member';
      default:
        return role.replaceAll('_', ' ').split(' ')
            .map((word) => word[0].toUpperCase() + word.substring(1))
            .join(' ');
    }
  }
}

class GuildQuest {
  final String id;
  final String guildId;
  final String title;
  final String? description;
  final String targetType; // 'habit_complete', 'total_points', 'raid_damage'
  final int targetValue;
  final int currentValue;
  final List<GuildQuestReward> rewards;
  final DateTime startDate;
  final DateTime endDate;
  final String status; // 'active', 'completed', 'failed'
  final DateTime createdAt;

  // Related objects (not from database directly)
  final Guild? guild;

  GuildQuest({
    required this.id,
    required this.guildId,
    required this.title,
    this.description,
    required this.targetType,
    required this.targetValue,
    this.currentValue = 0,
    required this.rewards,
    required this.startDate,
    required this.endDate,
    this.status = 'active',
    required this.createdAt,
    this.guild,
  });

  factory GuildQuest.fromJson(Map<String, dynamic> json) {
    List<GuildQuestReward> rewardsList = [];
    
    if (json['rewards'] != null) {
      if (json['rewards'] is List) {
        rewardsList = (json['rewards'] as List)
            .map((reward) => GuildQuestReward.fromJson(reward))
            .toList();
      }
    }

    return GuildQuest(
      id: json['id'],
      guildId: json['guild_id'],
      title: json['title'],
      description: json['description'],
      targetType: json['target_type'],
      targetValue: json['target_value'],
      currentValue: json['current_value'] ?? 0,
      rewards: rewardsList,
      startDate: DateTime.parse(json['start_date']),
      endDate: DateTime.parse(json['end_date']),
      status: json['status'] ?? 'active',
      createdAt: DateTime.parse(json['created_at']),
      guild: json['guild'] != null ? Guild.fromJson(json['guild']) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'guild_id': guildId,
        'title': title,
        'description': description,
        'target_type': targetType,
        'target_value': targetValue,
        'current_value': currentValue,
        'rewards': rewards.map((reward) => reward.toJson()).toList(),
        'start_date': startDate.toIso8601String(),
        'end_date': endDate.toIso8601String(),
        'status': status,
        'created_at': createdAt.toIso8601String(),
      };

  GuildQuest copyWith({
    String? id,
    String? guildId,
    String? title,
    String? description,
    String? targetType,
    int? targetValue,
    int? currentValue,
    List<GuildQuestReward>? rewards,
    DateTime? startDate,
    DateTime? endDate,
    String? status,
    DateTime? createdAt,
    Guild? guild,
  }) {
    return GuildQuest(
      id: id ?? this.id,
      guildId: guildId ?? this.guildId,
      title: title ?? this.title,
      description: description ?? this.description,
      targetType: targetType ?? this.targetType,
      targetValue: targetValue ?? this.targetValue,
      currentValue: currentValue ?? this.currentValue,
      rewards: rewards ?? this.rewards,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      guild: guild ?? this.guild,
    );
  }

  // Calculate progress percentage
  double get progressPercentage => 
      targetValue > 0 ? (currentValue / targetValue).clamp(0.0, 1.0) : 0.0;

  // Check if quest is completed
  bool get isCompleted => status == 'completed' || currentValue >= targetValue;

  // Check if quest has failed
  bool get hasFailed => status == 'failed';

  // Check if quest is active
  bool get isActive => status == 'active';

  // Calculate remaining time
  Duration get remainingTime {
    final now = DateTime.now();
    if (now.isAfter(endDate)) return Duration.zero;
    return endDate.difference(now);
  }

  // Check if quest has expired
  bool get hasExpired => DateTime.now().isAfter(endDate);

  // Get target type display name
  String get targetTypeDisplayName {
    switch (targetType) {
      case 'habit_complete':
        return 'Habit Completions';
      case 'total_points':
        return 'Total Points';
      case 'raid_damage':
        return 'Raid Damage';
      default:
        return targetType.replaceAll('_', ' ').split(' ')
            .map((word) => word[0].toUpperCase() + word.substring(1))
            .join(' ');
    }
  }
}