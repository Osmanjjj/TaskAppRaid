import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';

class FriendService {
  static final _supabase = supabase;
  
  // フレンドコードを生成または取得
  static Future<String?> getOrCreateFriendCode() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return null;
      
      // 既存のコードを確認
      final existing = await _supabase
          .from('friend_codes')
          .select('code')
          .eq('user_id', userId)
          .maybeSingle();
      
      if (existing != null && existing['code'] != null) {
        return existing['code'];
      }
      
      // 新しいコードを生成
      final result = await _supabase.rpc('generate_friend_code');
      if (result == null) return null;
      
      // コードを保存
      await _supabase.from('friend_codes').insert({
        'user_id': userId,
        'code': result,
      });
      
      return result;
    } catch (e) {
      print('フレンドコード生成エラー: $e');
      return null;
    }
  }
  
  // フレンドコードでユーザーを検索
  static Future<Map<String, dynamic>?> findUserByFriendCode(String code) async {
    try {
      final result = await _supabase.rpc(
        'find_user_by_friend_code',
        params: {'p_code': code.toUpperCase()},
      );
      
      if (result != null && result.isNotEmpty) {
        return result[0];
      }
      return null;
    } catch (e) {
      print('ユーザー検索エラー: $e');
      return null;
    }
  }
  
  // フレンドリクエストを送信
  static Future<bool> sendFriendRequest(String receiverId, {String? message}) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;
      
      final result = await _supabase.rpc(
        'send_friend_request',
        params: {
          'p_sender_id': userId,
          'p_receiver_id': receiverId,
          if (message != null) 'p_message': message,
        },
      );
      
      return result != null && result['success'] == true;
    } catch (e) {
      print('フレンドリクエスト送信エラー: $e');
      return false;
    }
  }
  
  // フレンドリクエストを承認
  static Future<bool> acceptFriendRequest(String requestId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;
      
      final result = await _supabase.rpc(
        'accept_friend_request',
        params: {
          'p_request_id': requestId,
          'p_user_id': userId,
        },
      );
      
      return result != null && result['success'] == true;
    } catch (e) {
      print('フレンドリクエスト承認エラー: $e');
      return false;
    }
  }
  
  // フレンドリクエストを拒否
  static Future<bool> rejectFriendRequest(String requestId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;
      
      final result = await _supabase.rpc(
        'reject_friend_request',
        params: {
          'p_request_id': requestId,
          'p_user_id': userId,
        },
      );
      
      return result != null && result['success'] == true;
    } catch (e) {
      print('フレンドリクエスト拒否エラー: $e');
      return false;
    }
  }
  
  // フレンドリストを取得
  static Future<List<Friend>> getFriendsList() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return [];
      
      final result = await _supabase.rpc(
        'get_friends_list',
        params: {'p_user_id': userId},
      );
      
      if (result == null || result is! List) return [];
      
      return result.map((data) => Friend.fromJson(data)).toList();
    } catch (e) {
      print('フレンドリスト取得エラー: $e');
      return [];
    }
  }
  
  // 保留中のフレンドリクエストを取得
  static Future<List<FriendRequest>> getPendingRequests() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return [];
      
      final response = await _supabase
          .from('friend_requests')
          .select('''
            *,
            sender:sender_id(username, avatar_url),
            receiver:receiver_id(username, avatar_url)
          ''')
          .eq('receiver_id', userId)
          .eq('status', 'pending')
          .order('created_at', ascending: false);
      
      if (response == null || response is! List) return [];
      
      return response.map((data) => FriendRequest.fromJson(data)).toList();
    } catch (e) {
      print('フレンドリクエスト取得エラー: $e');
      return [];
    }
  }
  
  // 送信済みのフレンドリクエストを取得
  static Future<List<FriendRequest>> getSentRequests() async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return [];
      
      final response = await _supabase
          .from('friend_requests')
          .select('''
            *,
            sender:sender_id(username, avatar_url),
            receiver:receiver_id(username, avatar_url)
          ''')
          .eq('sender_id', userId)
          .eq('status', 'pending')
          .order('created_at', ascending: false);
      
      if (response == null || response is! List) return [];
      
      return response.map((data) => FriendRequest.fromJson(data)).toList();
    } catch (e) {
      print('送信済みリクエスト取得エラー: $e');
      return [];
    }
  }
  
  // フレンドサポートを送信
  static Future<bool> sendFriendSupport(String friendId, {String? habitId, String? message}) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;
      
      final result = await _supabase.rpc(
        'send_friend_support',
        params: {
          'p_supporter_id': userId,
          'p_supported_id': friendId,
          if (habitId != null) 'p_habit_id': habitId,
          if (message != null) 'p_message': message,
        },
      );
      
      return result != null && result['success'] == true;
    } catch (e) {
      print('フレンドサポート送信エラー: $e');
      return false;
    }
  }
  
  // フレンドを削除
  static Future<bool> removeFriend(String friendId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return false;
      
      await _supabase
          .from('friendships')
          .delete()
          .match({'user_id': userId, 'friend_id': friendId});
      
      await _supabase
          .from('friendships')
          .delete()
          .match({'user_id': friendId, 'friend_id': userId});
      
      return true;
    } catch (e) {
      print('フレンド削除エラー: $e');
      return false;
    }
  }
}

// フレンドモデル
class Friend {
  final String friendId;
  final String username;
  final String? avatarUrl;
  final int level;
  final DateTime? lastActive;
  final DateTime? friendshipDate;
  final bool dailySupportSent;
  
  Friend({
    required this.friendId,
    required this.username,
    this.avatarUrl,
    required this.level,
    this.lastActive,
    this.friendshipDate,
    required this.dailySupportSent,
  });
  
  factory Friend.fromJson(Map<String, dynamic> json) {
    return Friend(
      friendId: json['friend_id'] ?? '',
      username: json['username'] ?? 'Unknown',
      avatarUrl: json['avatar_url'],
      level: json['level'] ?? 1,
      lastActive: json['last_active'] != null 
          ? DateTime.parse(json['last_active']) 
          : null,
      friendshipDate: json['friendship_date'] != null 
          ? DateTime.parse(json['friendship_date']) 
          : null,
      dailySupportSent: json['daily_support_sent'] ?? false,
    );
  }
  
  bool get isOnline {
    if (lastActive == null) return false;
    return DateTime.now().difference(lastActive!).inMinutes < 5;
  }
  
  String get lastActiveText {
    if (lastActive == null) return 'オフライン';
    
    final diff = DateTime.now().difference(lastActive!);
    if (diff.inMinutes < 1) return 'オンライン';
    if (diff.inMinutes < 60) return '${diff.inMinutes}分前';
    if (diff.inHours < 24) return '${diff.inHours}時間前';
    if (diff.inDays < 7) return '${diff.inDays}日前';
    return 'オフライン';
  }
}

// フレンドリクエストモデル
class FriendRequest {
  final String id;
  final String senderId;
  final String receiverId;
  final String? message;
  final String status;
  final DateTime createdAt;
  final Map<String, dynamic>? sender;
  final Map<String, dynamic>? receiver;
  
  FriendRequest({
    required this.id,
    required this.senderId,
    required this.receiverId,
    this.message,
    required this.status,
    required this.createdAt,
    this.sender,
    this.receiver,
  });
  
  factory FriendRequest.fromJson(Map<String, dynamic> json) {
    return FriendRequest(
      id: json['id'] ?? '',
      senderId: json['sender_id'] ?? '',
      receiverId: json['receiver_id'] ?? '',
      message: json['message'],
      status: json['status'] ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      sender: json['sender'],
      receiver: json['receiver'],
    );
  }
  
  String get senderName => sender?['username'] ?? 'Unknown';
  String? get senderAvatar => sender?['avatar_url'];
  String get receiverName => receiver?['username'] ?? 'Unknown';
  String? get receiverAvatar => receiver?['avatar_url'];
}

// フレンドサポートモデル
class FriendSupport {
  final String id;
  final String supporterId;
  final String supportedId;
  final String? habitId;
  final String supportType;
  final String? message;
  final int rewardCrystals;
  final DateTime createdAt;
  
  FriendSupport({
    required this.id,
    required this.supporterId,
    required this.supportedId,
    this.habitId,
    required this.supportType,
    this.message,
    required this.rewardCrystals,
    required this.createdAt,
  });
  
  factory FriendSupport.fromJson(Map<String, dynamic> json) {
    return FriendSupport(
      id: json['id'] ?? '',
      supporterId: json['supporter_id'] ?? '',
      supportedId: json['supported_id'] ?? '',
      habitId: json['habit_id'],
      supportType: json['support_type'] ?? 'cheer',
      message: json['message'],
      rewardCrystals: json['reward_crystals'] ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
  }
}