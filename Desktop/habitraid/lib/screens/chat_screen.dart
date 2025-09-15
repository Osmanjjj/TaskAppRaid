import 'package:flutter/material.dart';
import 'dart:async';
import '../models/chat.dart';
import '../services/chat_service.dart';
import '../main.dart';
import 'package:intl/intl.dart';

class ChatScreen extends StatefulWidget {
  final Channel channel;

  const ChatScreen({super.key, required this.channel});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatService _chatService = ChatService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  List<Message> _messages = [];
  bool _isLoading = true;
  String? _replyToMessageId;
  Message? _replyToMessage;
  final Map<String, UserPresence> _userPresence = {};

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _subscribeToMessages();
    _subscribeToPresence();
    _markAsRead();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    setState(() => _isLoading = true);
    final messages = await _chatService.getMessages(widget.channel.id);
    setState(() {
      _messages = messages;
      _isLoading = false;
    });
    _scrollToBottom();
  }

  void _subscribeToMessages() {
    _chatService.subscribeToChannel(widget.channel.id);
    _chatService.messagesStream.listen((messages) {
      if (mounted) {
        setState(() {
          _messages = messages;
        });
        _scrollToBottom();
        _markAsRead();
      }
    });
  }

  void _subscribeToPresence() {
    _chatService.presenceStream.listen((presence) {
      if (mounted) {
        setState(() {
          _userPresence.clear();
          _userPresence.addAll(presence);
        });
      }
    });
  }

  Future<void> _markAsRead() async {
    await _chatService.markAsRead(widget.channel.id);
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      Future.delayed(const Duration(milliseconds: 100), () {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      });
    }
  }

  Future<void> _sendMessage() async {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;

    _messageController.clear();
    
    await _chatService.sendMessage(
      channelId: widget.channel.id,
      content: content,
      replyTo: _replyToMessageId,
    );

    setState(() {
      _replyToMessageId = null;
      _replyToMessage = null;
    });
  }

  void _setReplyTo(Message message) {
    setState(() {
      _replyToMessageId = message.id;
      _replyToMessage = message;
    });
  }

  void _cancelReply() {
    setState(() {
      _replyToMessageId = null;
      _replyToMessage = null;
    });
  }

  Future<void> _toggleReaction(String messageId, String emoji) async {
    await _chatService.toggleReaction(messageId, emoji);
    _loadMessages(); // リロードして反映
  }

  Future<void> _deleteMessage(String messageId) async {
    final success = await _chatService.deleteMessage(messageId);
    if (success) {
      _loadMessages();
    }
  }

  Widget _buildMessage(Message message) {
    final isMe = message.userId == supabase.auth.currentUser?.id;
    final presence = _userPresence[message.userId];
    
    return GestureDetector(
      onLongPress: () => _showMessageOptions(message),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe) ...[
              Stack(
                children: [
                  CircleAvatar(
                    backgroundImage: message.userAvatar != null
                        ? NetworkImage(message.userAvatar!)
                        : null,
                    child: message.userAvatar == null
                        ? Text(message.username?.substring(0, 1).toUpperCase() ?? '?')
                        : null,
                  ),
                  if (presence?.status == UserStatus.online)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Column(
                crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  if (!isMe && message.username != null)
                    Text(
                      message.username!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  Container(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.7,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isMe
                          ? Theme.of(context).primaryColor
                          : Colors.grey[300],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (message.replyTo != null && _messages.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.all(8),
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: Colors.black12,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '返信先: ${_messages.firstWhere((m) => m.id == message.replyTo, orElse: () => message).content}',
                              style: const TextStyle(fontSize: 12),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        Text(
                          message.content,
                          style: TextStyle(
                            color: isMe ? Colors.white : Colors.black87,
                          ),
                        ),
                        if (message.isEdited)
                          Text(
                            '(編集済み)',
                            style: TextStyle(
                              fontSize: 10,
                              color: isMe ? Colors.white70 : Colors.grey,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('HH:mm').format(message.createdAt),
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                  if (message.reactions.isNotEmpty)
                    Wrap(
                      spacing: 4,
                      children: message.reactions.entries.map((entry) {
                        final hasReacted = entry.value.contains(supabase.auth.currentUser?.id);
                        return ActionChip(
                          label: Text('${entry.key} ${entry.value.length}'),
                          backgroundColor: hasReacted ? Colors.blue[100] : Colors.grey[200],
                          onPressed: () => _toggleReaction(message.id, entry.key),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMessageOptions(Message message) {
    final isMe = message.userId == supabase.auth.currentUser?.id;
    
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.reply),
                title: const Text('返信'),
                onTap: () {
                  Navigator.pop(context);
                  _setReplyTo(message);
                },
              ),
              ListTile(
                leading: const Icon(Icons.emoji_emotions),
                title: const Text('リアクション'),
                onTap: () {
                  Navigator.pop(context);
                  _showReactionPicker(message);
                },
              ),
              if (isMe) ...[
                ListTile(
                  leading: const Icon(Icons.edit),
                  title: const Text('編集'),
                  onTap: () {
                    Navigator.pop(context);
                    _showEditDialog(message);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete),
                  title: const Text('削除'),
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

  void _showReactionPicker(Message message) {
    final emojis = ['👍', '❤️', '😂', '😮', '😢', '🎉'];
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('リアクションを選択'),
          content: Wrap(
            spacing: 16,
            children: emojis.map((emoji) {
              return GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  _toggleReaction(message.id, emoji);
                },
                child: Text(emoji, style: const TextStyle(fontSize: 32)),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  void _showEditDialog(Message message) {
    final controller = TextEditingController(text: message.content);
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('メッセージを編集'),
          content: TextField(
            controller: controller,
            maxLines: null,
            decoration: const InputDecoration(
              hintText: 'メッセージを入力...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('キャンセル'),
            ),
            ElevatedButton(
              onPressed: () async {
                await _chatService.editMessage(message.id, controller.text);
                Navigator.pop(context);
                _loadMessages();
              },
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.channel.name),
            if (widget.channel.type == ChannelType.direct)
              StreamBuilder<Map<String, UserPresence>>(
                stream: _chatService.presenceStream,
                builder: (context, snapshot) {
                  final presence = snapshot.data;
                  if (presence != null && presence.isNotEmpty) {
                    final otherUserPresence = presence.values.firstWhere(
                      (p) => p.userId != supabase.auth.currentUser?.id,
                      orElse: () => UserPresence(
                        userId: '',
                        status: UserStatus.offline,
                        lastSeen: DateTime.now(),
                      ),
                    );
                    return Text(
                      otherUserPresence.status == UserStatus.online
                          ? 'オンライン'
                          : '最終ログイン: ${DateFormat('MM/dd HH:mm').format(otherUserPresence.lastSeen)}',
                      style: const TextStyle(fontSize: 12),
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    controller: _scrollController,
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      return _buildMessage(_messages[index]);
                    },
                  ),
          ),
          if (_replyToMessage != null)
            Container(
              padding: const EdgeInsets.all(8),
              color: Colors.grey[200],
              child: Row(
                children: [
                  const Icon(Icons.reply, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '返信: ${_replyToMessage!.content}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: _cancelReply,
                  ),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: const Offset(0, -1),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'メッセージを入力...',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 16),
                    ),
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: _sendMessage,
                  color: Theme.of(context).primaryColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}