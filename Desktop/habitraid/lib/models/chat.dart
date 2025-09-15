enum ChannelType { direct, guild, global, raid }

enum UserStatus { online, idle, dnd, offline }

class Channel {
  final String id;
  final String name;
  final ChannelType type;
  final String? description;
  final String? guildId;
  final String? raidId;
  final bool isActive;
  final String? createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int? unreadCount;
  final Message? lastMessage;

  Channel({
    required this.id,
    required this.name,
    required this.type,
    this.description,
    this.guildId,
    this.raidId,
    this.isActive = true,
    this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.unreadCount,
    this.lastMessage,
  });

  factory Channel.fromJson(Map<String, dynamic> json) {
    return Channel(
      id: json['id'],
      name: json['name'],
      type: ChannelType.values.firstWhere(
        (e) => e.toString().split('.').last == json['type'],
        orElse: () => ChannelType.global,
      ),
      description: json['description'],
      guildId: json['guild_id'],
      raidId: json['raid_id'],
      isActive: json['is_active'] ?? true,
      createdBy: json['created_by'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      unreadCount: json['unread_count'],
      lastMessage: json['last_message'] != null 
          ? Message.fromJson(json['last_message'] is List 
              ? json['last_message'][0] 
              : json['last_message'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type.toString().split('.').last,
      'description': description,
      'guild_id': guildId,
      'raid_id': raidId,
      'is_active': isActive,
      'created_by': createdBy,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'unread_count': unreadCount,
      'last_message': lastMessage?.toJson(),
    };
  }
}

class Message {
  final String id;
  final String channelId;
  final String userId;
  final String content;
  final String? replyTo;
  final List<MessageAttachment> attachments;
  final Map<String, List<String>> reactions;
  final bool isEdited;
  final DateTime? editedAt;
  final bool isDeleted;
  final DateTime? deletedAt;
  final bool isSystemMessage;
  final DateTime createdAt;
  
  // 追加フィールド（JOIN用）
  final String? username;
  final String? userAvatar;

  Message({
    required this.id,
    required this.channelId,
    required this.userId,
    required this.content,
    this.replyTo,
    this.attachments = const [],
    this.reactions = const {},
    this.isEdited = false,
    this.editedAt,
    this.isDeleted = false,
    this.deletedAt,
    this.isSystemMessage = false,
    required this.createdAt,
    this.username,
    this.userAvatar,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    final attachmentsList = json['attachments'] as List? ?? [];
    final reactionsList = json['reactions'] as List? ?? [];
    
    // リアクションをMap形式に変換
    final reactionsMap = <String, List<String>>{};
    for (var reaction in reactionsList) {
      final emoji = reaction['emoji'] as String;
      final userId = reaction['user_id'] as String;
      if (!reactionsMap.containsKey(emoji)) {
        reactionsMap[emoji] = [];
      }
      reactionsMap[emoji]!.add(userId);
    }
    
    return Message(
      id: json['id'],
      channelId: json['channel_id'],
      userId: json['user_id'],
      content: json['content'],
      replyTo: json['reply_to'],
      attachments: attachmentsList
          .map((e) => MessageAttachment.fromJson(e))
          .toList(),
      reactions: reactionsMap,
      isEdited: json['is_edited'] ?? false,
      editedAt: json['edited_at'] != null 
          ? DateTime.parse(json['edited_at']) 
          : null,
      isDeleted: json['is_deleted'] ?? false,
      deletedAt: json['deleted_at'] != null 
          ? DateTime.parse(json['deleted_at']) 
          : null,
      isSystemMessage: json['is_system_message'] ?? false,
      createdAt: DateTime.parse(json['created_at']),
      username: json['user']?['username'] ?? json['username'],
      userAvatar: json['user']?['avatar_url'] ?? json['user_avatar'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'channel_id': channelId,
      'user_id': userId,
      'content': content,
      'reply_to': replyTo,
      'attachments': attachments.map((e) => e.toJson()).toList(),
      'reactions': reactions,
      'is_edited': isEdited,
      'edited_at': editedAt?.toIso8601String(),
      'is_deleted': isDeleted,
      'deleted_at': deletedAt?.toIso8601String(),
      'is_system_message': isSystemMessage,
      'created_at': createdAt.toIso8601String(),
      'username': username,
      'user_avatar': userAvatar,
    };
  }
}

class MessageAttachment {
  final String url;
  final String type;
  final String name;
  final int size;

  MessageAttachment({
    required this.url,
    required this.type,
    required this.name,
    required this.size,
  });

  factory MessageAttachment.fromJson(Map<String, dynamic> json) {
    return MessageAttachment(
      url: json['url'],
      type: json['type'],
      name: json['name'],
      size: json['size'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'url': url,
      'type': type,
      'name': name,
      'size': size,
    };
  }
}

class ChannelMember {
  final String id;
  final String channelId;
  final String userId;
  final DateTime joinedAt;
  final DateTime lastReadAt;
  final bool isMuted;

  ChannelMember({
    required this.id,
    required this.channelId,
    required this.userId,
    required this.joinedAt,
    required this.lastReadAt,
    this.isMuted = false,
  });

  factory ChannelMember.fromJson(Map<String, dynamic> json) {
    return ChannelMember(
      id: json['id'],
      channelId: json['channel_id'],
      userId: json['user_id'],
      joinedAt: DateTime.parse(json['joined_at']),
      lastReadAt: DateTime.parse(json['last_read_at']),
      isMuted: json['is_muted'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'channel_id': channelId,
      'user_id': userId,
      'joined_at': joinedAt.toIso8601String(),
      'last_read_at': lastReadAt.toIso8601String(),
      'is_muted': isMuted,
    };
  }
}

class UserPresence {
  final String userId;
  final UserStatus status;
  final DateTime lastSeen;
  final String? statusMessage;

  UserPresence({
    required this.userId,
    required this.status,
    required this.lastSeen,
    this.statusMessage,
  });

  factory UserPresence.fromJson(Map<String, dynamic> json) {
    return UserPresence(
      userId: json['user_id'],
      status: UserStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status'],
        orElse: () => UserStatus.offline,
      ),
      lastSeen: DateTime.parse(json['last_seen']),
      statusMessage: json['status_message'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'status': status.toString().split('.').last,
      'last_seen': lastSeen.toIso8601String(),
      'status_message': statusMessage,
    };
  }
}