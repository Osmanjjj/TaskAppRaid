import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import 'dart:math' as math;
import '../models/chat.dart';
import '../main.dart';
import '../theme/game_theme.dart';

// 強化されたチャット画面
class EnhancedChatScreen extends StatefulWidget {
  final String channelId;
  final String channelName;
  
  const EnhancedChatScreen({
    super.key,
    required this.channelId,
    required this.channelName,
  });

  @override
  State<EnhancedChatScreen> createState() => _EnhancedChatScreenState();
}

class _EnhancedChatScreenState extends State<EnhancedChatScreen>
    with TickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  
  // メッセージリスト
  List<Message> _messages = [];
  
  // リアルタイムサブスクリプション
  RealtimeChannel? _channel;
  
  // 入力状態
  bool _isTyping = false;
  Set<String> _typingUsers = {};
  Timer? _typingTimer;
  
  // リアクション
  final List<String> _availableReactions = ['👍', '❤️', '😂', '🔥', '🎉', '💪'];
  
  // スタンプ
  final List<String> _availableStamps = [
    'victory', 'gg', 'nice', 'thanks', 'sorry', 'hello',
    'bye', 'help', 'attack', 'defend', 'heal', 'buff',
  ];
  
  // メンション
  List<Map<String, dynamic>> _channelMembers = [];
  bool _showMentionSuggestions = false;
  String _mentionQuery = '';
  
  // アニメーション
  late AnimationController _newMessageAnimationController;
  late AnimationController _reactionAnimationController;
  
  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _loadMessages();
    _setupRealtimeSubscription();
    _loadChannelMembers();
  }
  
  void _initializeAnimations() {
    _newMessageAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _reactionAnimationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
  }
  
  Future<void> _loadMessages() async {
    try {
      final response = await supabase
          .from('chat_messages')
          .select('*, user_profiles(*)')
          .eq('channel_id', widget.channelId)
          .order('created_at', ascending: true)
          .limit(100);
      
      setState(() {
        _messages = (response as List).map((data) => Message.fromJson(data)).toList();
      });
      
      _scrollToBottom();
    } catch (e) {
      print('Error loading messages: $e');
    }
  }
  
  Future<void> _loadChannelMembers() async {
    try {
      // チャンネルメンバーを取得（簡易実装）
      final members = await supabase
          .from('channel_members')
          .select('user_profiles(*)')
          .eq('channel_id', widget.channelId);
      
      setState(() {
        _channelMembers = List<Map<String, dynamic>>.from(members);
      });
    } catch (e) {
      print('Error loading members: $e');
      // エラー時は空のリストを設定
      setState(() {
        _channelMembers = [];
      });
    }
  }
  
  void _setupRealtimeSubscription() {
    _channel = supabase.channel('chat:${widget.channelId}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'chat_messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'channel_id',
          value: widget.channelId,
        ),
        callback: (payload) {
          _handleNewMessage(payload.newRecord);
        },
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.update,
        schema: 'public',
        table: 'chat_messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'channel_id',
          value: widget.channelId,
        ),
        callback: (payload) {
          _handleMessageUpdate(payload.newRecord);
        },
      )
      ..subscribe((status, [error]) {
        if (status == RealtimeSubscribeStatus.subscribed) {
          // サブスクリプション成功
          print('Subscribed to chat channel');
        }
      });
  }
  
  void _handleNewMessage(Map<String, dynamic> payload) {
    final newMessage = Message.fromJson(payload);
    
    setState(() {
      _messages.add(newMessage);
    });
    
    _newMessageAnimationController.forward(from: 0);
    _scrollToBottom();
    
    // 音を鳴らす（自分のメッセージ以外）
    if (newMessage.userId != supabase.auth.currentUser?.id) {
      _playMessageSound();
    }
  }
  
  void _handleMessageUpdate(Map<String, dynamic> payload) {
    final updatedMessage = Message.fromJson(payload);
    
    setState(() {
      final index = _messages.indexWhere((m) => m.id == updatedMessage.id);
      if (index != -1) {
        _messages[index] = updatedMessage;
      }
    });
  }
  
  void _handlePresenceUpdate(Map<String, dynamic> payload) {
    // タイピング状態の更新（簡略化）
    // 実際のPresence実装は別途必要
  }
  
  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    
    _messageController.clear();
    _stopTyping();
    
    try {
      // メンション検出
      final mentions = _extractMentions(text);
      
      await supabase.from('chat_messages').insert({
        'channel_id': widget.channelId,
        'user_id': supabase.auth.currentUser?.id,
        'content': text,
        'message_type': 'text',
        'mentions': mentions,
        'created_at': DateTime.now().toIso8601String(),
      });
      
      // メンション通知を送信
      if (mentions.isNotEmpty) {
        _sendMentionNotifications(mentions, text);
      }
    } catch (e) {
      print('Error sending message: $e');
      // エラー時はメッセージを復元
      _messageController.text = text;
    }
  }
  
  Future<void> _sendStamp(String stampId) async {
    try {
      await supabase.from('chat_messages').insert({
        'channel_id': widget.channelId,
        'user_id': supabase.auth.currentUser?.id,
        'content': stampId,
        'message_type': 'stamp',
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('Error sending stamp: $e');
    }
  }
  
  Future<void> _addReaction(String messageId, String emoji) async {
    try {
      await supabase.from('message_reactions').upsert({
        'message_id': messageId,
        'user_id': supabase.auth.currentUser?.id,
        'emoji': emoji,
      });
      
      _reactionAnimationController.forward(from: 0);
    } catch (e) {
      print('Error adding reaction: $e');
    }
  }
  
  List<String> _extractMentions(String text) {
    final mentionPattern = RegExp(r'@(\w+)');
    final matches = mentionPattern.allMatches(text);
    return matches.map((m) => m.group(1)!).toList();
  }
  
  void _sendMentionNotifications(List<String> mentions, String message) {
    // TODO: プッシュ通知送信
  }
  
  void _startTyping() {
    if (!_isTyping) {
      _isTyping = true;
      
      // 3秒後に自動的にタイピング状態を解除
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 3), () {
        _stopTyping();
      });
    }
  }
  
  void _stopTyping() {
    if (_isTyping) {
      _isTyping = false;
      _typingTimer?.cancel();
    }
  }
  
  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
  
  void _playMessageSound() {
    // TODO: サウンド再生
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GameTheme.darkBackground,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          // チャンネル情報バー
          _buildChannelInfoBar(),
          
          // メッセージリスト
          Expanded(
            child: Stack(
              children: [
                _buildMessageList(),
                
                // メンション候補
                if (_showMentionSuggestions)
                  _buildMentionSuggestions(),
              ],
            ),
          ),
          
          // タイピングインジケータ
          if (_typingUsers.isNotEmpty)
            _buildTypingIndicator(),
          
          // 入力エリア
          _buildInputArea(),
        ],
      ),
    );
  }
  
  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: GameTheme.darkPurple,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.channelName,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          Text(
            _getChannelSubtitle(),
            style: const TextStyle(fontSize: 12, color: Colors.white70),
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.info_outline),
          onPressed: _showChannelInfo,
        ),
      ],
    );
  }
  
  String _getChannelSubtitle() {
    return 'チャット';
  }
  
  Widget _buildChannelInfoBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            GameTheme.darkPurple.withOpacity(0.5),
            Colors.transparent,
          ],
        ),
      ),
      child: Row(
        children: [
          // オンラインメンバー数
          Icon(Icons.people, size: 16, color: GameTheme.primaryGold),
          const SizedBox(width: 4),
          Text(
            '${_channelMembers.length}人',
            style: TextStyle(color: GameTheme.primaryGold, fontSize: 12),
          ),
          const SizedBox(width: 16),
          
          // チャンネルタイプ別の追加情報
        ],
      ),
    );
  }
  
  Widget _buildRaidInfo() {
    return Row(
      children: [
        const Icon(Icons.flash_on, size: 16, color: Colors.red),
        const SizedBox(width: 4),
        const Text(
          'レイド進行中',
          style: TextStyle(color: Colors.red, fontSize: 12),
        ),
      ],
    );
  }
  
  Widget _buildMessageList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        final isOwnMessage = message.userId == supabase.auth.currentUser?.id;
        
        return _buildMessageBubble(message, isOwnMessage);
      },
    );
  }
  
  Widget _buildMessageBubble(Message message, bool isOwnMessage) {
    return Align(
      alignment: isOwnMessage ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Column(
          crossAxisAlignment: isOwnMessage ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            // ユーザー名とタイムスタンプ
            if (!isOwnMessage)
              Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message.username ?? 'Unknown',
                      style: TextStyle(
                        color: GameTheme.primaryGold,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _formatTimestamp(message.createdAt),
                      style: const TextStyle(color: Colors.white30, fontSize: 10),
                    ),
                  ],
                ),
              ),
            
            // メッセージ本体
            GestureDetector(
              onLongPress: () => _showMessageOptions(message),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isOwnMessage
                        ? [GameTheme.primaryGold.withOpacity(0.8), GameTheme.primaryGold.withOpacity(0.6)]
                        : [GameTheme.darkPurple.withOpacity(0.8), GameTheme.darkPurple.withOpacity(0.6)],
                  ),
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: Radius.circular(isOwnMessage ? 16 : 4),
                    bottomRight: Radius.circular(isOwnMessage ? 4 : 16),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: _buildMessageContent(message),
              ),
            ),
            
            // リアクション
            if (message.reactions.isNotEmpty)
              _buildReactions(message),
          ],
        ),
      ),
    );
  }
  
  Widget _buildMessageContent(Message message) {
    // スタンプメッセージの判定はコンテンツで判断
    if (_availableStamps.contains(message.content)) {
      return _buildStampImage(message.content);
    }
    
    // テキストメッセージ（メンションハイライト付き）
    return RichText(
      text: TextSpan(
        children: _buildTextWithMentions(message.content),
        style: const TextStyle(color: Colors.white, fontSize: 14),
      ),
    );
  }
  
  List<TextSpan> _buildTextWithMentions(String text) {
    final spans = <TextSpan>[];
    final mentionPattern = RegExp(r'@(\w+)');
    
    int lastEnd = 0;
    for (final match in mentionPattern.allMatches(text)) {
      // メンション前のテキスト
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: text.substring(lastEnd, match.start)));
      }
      
      // メンション
      spans.add(TextSpan(
        text: match.group(0),
        style: TextStyle(
          color: Colors.cyan,
          fontWeight: FontWeight.bold,
        ),
      ));
      
      lastEnd = match.end;
    }
    
    // 残りのテキスト
    if (lastEnd < text.length) {
      spans.add(TextSpan(text: text.substring(lastEnd)));
    }
    
    return spans;
  }
  
  Widget _buildStampImage(String stampId) {
    return Image.asset(
      'assets/stamps/$stampId.png',
      width: 100,
      height: 100,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          width: 100,
          height: 100,
          color: Colors.grey.withOpacity(0.3),
          child: const Icon(Icons.image, color: Colors.white30),
        );
      },
    );
  }
  
  Widget _buildReactions(Message message) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 4,
        children: message.reactions.entries.map((entry) {
          return GestureDetector(
            onTap: () => _addReaction(message.id, entry.key),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(entry.key, style: const TextStyle(fontSize: 12)),
                  const SizedBox(width: 4),
                  Text(
                    '${entry.value.length}',
                    style: const TextStyle(color: Colors.white60, fontSize: 10),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
  
  Widget _buildTypingIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            height: 10,
            child: AnimatedBuilder(
              animation: _newMessageAnimationController,
              builder: (context, child) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(3, (index) {
                    return Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: Colors.white60.withOpacity(
                          0.3 + 0.7 * math.sin((_newMessageAnimationController.value * 2 * math.pi) + (index * 0.5)),
                        ),
                        shape: BoxShape.circle,
                      ),
                    );
                  }),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${_typingUsers.length}人が入力中...',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }
  
  Widget _buildInputArea() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        border: Border(
          top: BorderSide(color: GameTheme.primaryGold.withOpacity(0.2)),
        ),
      ),
      child: Row(
        children: [
          // スタンプボタン
          IconButton(
            icon: const Icon(Icons.emoji_emotions, color: Colors.white60),
            onPressed: _showStampPicker,
          ),
          
          // 入力フィールド
          Expanded(
            child: TextField(
              controller: _messageController,
              focusNode: _focusNode,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'メッセージを入力...',
                hintStyle: const TextStyle(color: Colors.white30),
                filled: true,
                fillColor: Colors.black.withOpacity(0.3),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              onChanged: (text) {
                _startTyping();
                
                // メンション検出
                if (text.contains('@')) {
                  setState(() {
                    _showMentionSuggestions = true;
                    _mentionQuery = text.split('@').last;
                  });
                } else {
                  setState(() {
                    _showMentionSuggestions = false;
                  });
                }
              },
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          
          // 送信ボタン
          IconButton(
            icon: Icon(
              Icons.send,
              color: _messageController.text.isNotEmpty
                  ? GameTheme.primaryGold
                  : Colors.white30,
            ),
            onPressed: _sendMessage,
          ),
        ],
      ),
    );
  }
  
  Widget _buildMentionSuggestions() {
    final suggestions = _channelMembers
        .where((member) => member['username']?.toLowerCase().contains(_mentionQuery.toLowerCase()) ?? false)
        .take(5)
        .toList();
    
    if (suggestions.isEmpty) return const SizedBox();
    
    return Positioned(
      bottom: 80,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: GameTheme.darkPurple,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: suggestions.map((member) {
            return ListTile(
              dense: true,
              leading: CircleAvatar(
                radius: 16,
                backgroundColor: GameTheme.primaryGold.withOpacity(0.3),
                child: Text(
                  member['username']?[0].toUpperCase() ?? '?',
                  style: TextStyle(color: GameTheme.primaryGold, fontSize: 12),
                ),
              ),
              title: Text(
                member['username'] ?? 'Unknown',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
              onTap: () {
                final currentText = _messageController.text;
                final lastAtIndex = currentText.lastIndexOf('@');
                _messageController.text = 
                    '${currentText.substring(0, lastAtIndex)}@${member['username']} ';
                _messageController.selection = TextSelection.fromPosition(
                  TextPosition(offset: _messageController.text.length),
                );
                setState(() {
                  _showMentionSuggestions = false;
                });
              },
            );
          }).toList(),
        ),
      ),
    );
  }
  
  void _showStampPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: GameTheme.darkPurple,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          height: 300,
          child: Column(
            children: [
              const Text(
                'スタンプを選択',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: _availableStamps.length,
                  itemBuilder: (context, index) {
                    final stamp = _availableStamps[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        _sendStamp(stamp);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            stamp.toUpperCase(),
                            style: const TextStyle(color: Colors.white60, fontSize: 10),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  
  void _showMessageOptions(Message message) {
    showModalBottomSheet(
      context: context,
      backgroundColor: GameTheme.darkPurple,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // リアクション選択
              const Text(
                'リアクション',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: _availableReactions.map((emoji) {
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      _addReaction(message.id, emoji);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 24)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              
              // その他のオプション
              if (message.userId == supabase.auth.currentUser?.id) ...[
                ListTile(
                  leading: const Icon(Icons.delete, color: Colors.red),
                  title: const Text('メッセージを削除', style: TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.pop(context);
                    _deleteMessage(message.id);
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
  
  Future<void> _deleteMessage(String messageId) async {
    try {
      await supabase.from('chat_messages').delete().eq('id', messageId);
    } catch (e) {
      print('Error deleting message: $e');
    }
  }
  
  void _showChannelInfo() {
    // チャンネル情報表示
  }
  
  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);
    
    if (diff.inMinutes < 1) {
      return '今';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes}分前';
    } else if (diff.inDays < 1) {
      return '${diff.inHours}時間前';
    } else {
      return '${diff.inDays}日前';
    }
  }
  
  @override
  void dispose() {
    _channel?.unsubscribe();
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _newMessageAnimationController.dispose();
    _reactionAnimationController.dispose();
    _typingTimer?.cancel();
    super.dispose();
  }
}