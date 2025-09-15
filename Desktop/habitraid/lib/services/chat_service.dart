import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/chat.dart';
import '../main.dart';

class ChatService {
  static final ChatService _instance = ChatService._internal();
  factory ChatService() => _instance;
  ChatService._internal();

  final _messagesController = StreamController<List<Message>>.broadcast();
  final _channelsController = StreamController<List<Channel>>.broadcast();
  final _presenceController = StreamController<Map<String, UserPresence>>.broadcast();
  
  StreamSubscription? _messageSubscription;
  StreamSubscription? _channelSubscription;
  StreamSubscription? _presenceSubscription;

  Stream<List<Message>> get messagesStream => _messagesController.stream;
  Stream<List<Channel>> get channelsStream => _channelsController.stream;
  Stream<Map<String, UserPresence>> get presenceStream => _presenceController.stream;

  // 初期化
  Future<void> initialize() async {
    await _subscribeToChannels();
    await _subscribeToPresence();
  }

  // チャンネル一覧取得
  Future<List<Channel>> getChannels() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // グローバルチャンネル
      final globalChannels = await supabase
          .from('channels')
          .select('''
            *,
            last_message:messages(
              id,
              content,
              user_id,
              created_at,
              username:users(username)
            )
          ''')
          .eq('type', 'global')
          .order('created_at', ascending: false);

      // ユーザーが参加しているチャンネル
      final memberChannels = await supabase
          .from('channel_members')
          .select('''
            channels(
              *,
              last_message:messages(
                id,
                content,
                user_id,
                created_at,
                username:users(username)
              )
            )
          ''')
          .eq('user_id', userId);

      // ギルドチャンネル
      final guildChannels = await supabase
          .from('guild_members')
          .select('''
            guilds(
              channels(
                *,
                last_message:messages(
                  id,
                  content,
                  user_id,
                  created_at,
                  username:users(username)
                )
              )
            )
          ''')
          .eq('user_id', userId);

      final List<Channel> channels = [];
      
      // チャンネルを結合
      for (var item in globalChannels) {
        channels.add(Channel.fromJson(item));
      }
      
      for (var item in memberChannels) {
        if (item['channels'] != null) {
          channels.add(Channel.fromJson(item['channels']));
        }
      }
      
      for (var item in guildChannels) {
        if (item['guilds']?['channels'] != null) {
          for (var channel in item['guilds']['channels']) {
            channels.add(Channel.fromJson(channel));
          }
        }
      }

      // 未読数を取得
      for (var channel in channels) {
        final unreadCount = await _getUnreadCount(channel.id);
        // channels内のオブジェクトを更新（immutableなので新しいオブジェクトを作成）
      }

      _channelsController.add(channels);
      return channels;
    } catch (e) {
      print('Error getting channels: $e');
      return [];
    }
  }

  // メッセージ取得
  Future<List<Message>> getMessages(String channelId, {int limit = 50}) async {
    try {
      final response = await supabase
          .from('messages')
          .select('''
            *,
            user:users(id, username, avatar_url),
            reactions:message_reactions(emoji, user_id)
          ''')
          .eq('channel_id', channelId)
          .eq('is_deleted', false)
          .order('created_at', ascending: false)
          .limit(limit);

      final messages = (response as List)
          .map((item) {
            final message = Message.fromJson(item);
            return message;
          })
          .toList();

      return messages.reversed.toList();
    } catch (e) {
      print('Error getting messages: $e');
      return [];
    }
  }

  // メッセージ送信
  Future<Message?> sendMessage({
    required String channelId,
    required String content,
    String? replyTo,
    List<MessageAttachment>? attachments,
  }) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await supabase
          .from('messages')
          .insert({
            'channel_id': channelId,
            'user_id': userId,
            'content': content,
            'reply_to': replyTo,
            'attachments': attachments?.map((a) => a.toJson()).toList() ?? [],
          })
          .select('''
            *,
            user:users(id, username, avatar_url)
          ''')
          .single();

      return Message.fromJson(response);
    } catch (e) {
      print('Error sending message: $e');
      return null;
    }
  }

  // メッセージ編集
  Future<bool> editMessage(String messageId, String newContent) async {
    try {
      await supabase
          .from('messages')
          .update({
            'content': newContent,
            'is_edited': true,
            'edited_at': DateTime.now().toIso8601String(),
          })
          .eq('id', messageId)
          .eq('user_id', supabase.auth.currentUser!.id);
      
      return true;
    } catch (e) {
      print('Error editing message: $e');
      return false;
    }
  }

  // メッセージ削除
  Future<bool> deleteMessage(String messageId) async {
    try {
      await supabase
          .from('messages')
          .update({
            'is_deleted': true,
            'deleted_at': DateTime.now().toIso8601String(),
          })
          .eq('id', messageId)
          .eq('user_id', supabase.auth.currentUser!.id);
      
      return true;
    } catch (e) {
      print('Error deleting message: $e');
      return false;
    }
  }

  // リアクション追加/削除
  Future<bool> toggleReaction(String messageId, String emoji) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // 既存のリアクションを確認
      final existing = await supabase
          .from('message_reactions')
          .select()
          .eq('message_id', messageId)
          .eq('user_id', userId)
          .eq('emoji', emoji)
          .maybeSingle();

      if (existing != null) {
        // 削除
        await supabase
            .from('message_reactions')
            .delete()
            .eq('id', existing['id']);
      } else {
        // 追加
        await supabase
            .from('message_reactions')
            .insert({
              'message_id': messageId,
              'user_id': userId,
              'emoji': emoji,
            });
      }

      return true;
    } catch (e) {
      print('Error toggling reaction: $e');
      return false;
    }
  }

  // ダイレクトメッセージチャンネル作成/取得
  Future<String?> getOrCreateDMChannel(String otherUserId) async {
    try {
      final response = await supabase
          .rpc('create_or_get_dm_channel', params: {
            'other_user_id': otherUserId,
          });
      
      return response as String;
    } catch (e) {
      print('Error creating DM channel: $e');
      return null;
    }
  }

  // 既読更新
  Future<void> markAsRead(String channelId) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      await supabase
          .from('channel_members')
          .update({
            'last_read_at': DateTime.now().toIso8601String(),
          })
          .eq('channel_id', channelId)
          .eq('user_id', userId);
    } catch (e) {
      print('Error marking as read: $e');
    }
  }

  // プレゼンス更新
  Future<void> updatePresence(UserStatus status, {String? statusMessage}) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      await supabase
          .from('user_presence')
          .upsert({
            'user_id': userId,
            'status': status.toString().split('.').last,
            'last_seen': DateTime.now().toIso8601String(),
            'status_message': statusMessage,
          });
    } catch (e) {
      print('Error updating presence: $e');
    }
  }

  // リアルタイムサブスクリプション
  Future<void> subscribeToChannel(String channelId) async {
    _messageSubscription?.cancel();
    
    _messageSubscription = supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('channel_id', channelId)
        .listen((List<Map<String, dynamic>> data) async {
          final messages = await getMessages(channelId);
          _messagesController.add(messages);
        });
  }

  // チャンネルのサブスクリプション
  Future<void> _subscribeToChannels() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;

    _channelSubscription = supabase
        .from('channels')
        .stream(primaryKey: ['id'])
        .listen((List<Map<String, dynamic>> data) async {
          final channels = await getChannels();
          _channelsController.add(channels);
        });
  }

  // プレゼンスのサブスクリプション
  Future<void> _subscribeToPresence() async {
    _presenceSubscription = supabase
        .from('user_presence')
        .stream(primaryKey: ['user_id'])
        .listen((List<Map<String, dynamic>> data) {
          final presenceMap = <String, UserPresence>{};
          for (var item in data) {
            presenceMap[item['user_id']] = UserPresence.fromJson(item);
          }
          _presenceController.add(presenceMap);
        });
  }

  // 未読数取得
  Future<int> _getUnreadCount(String channelId) async {
    try {
      final response = await supabase
          .rpc('get_unread_count', params: {
            'p_channel_id': channelId,
          });
      
      return response as int? ?? 0;
    } catch (e) {
      print('Error getting unread count: $e');
      return 0;
    }
  }

  // クリーンアップ
  void dispose() {
    _messageSubscription?.cancel();
    _channelSubscription?.cancel();
    _presenceSubscription?.cancel();
    _messagesController.close();
    _channelsController.close();
    _presenceController.close();
  }
}