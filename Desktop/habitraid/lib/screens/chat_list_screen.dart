import 'package:flutter/material.dart';
import '../models/chat.dart';
import '../services/chat_service.dart';
import 'chat_screen.dart';
import 'enhanced_chat_screen.dart';
import 'package:intl/intl.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final ChatService _chatService = ChatService();
  List<Channel> _channels = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadChannels();
    _subscribeToChannels();
  }

  Future<void> _loadChannels() async {
    setState(() => _isLoading = true);
    final channels = await _chatService.getChannels();
    setState(() {
      _channels = channels;
      _isLoading = false;
    });
  }

  void _subscribeToChannels() {
    _chatService.channelsStream.listen((channels) {
      if (mounted) {
        setState(() {
          _channels = channels;
        });
      }
    });
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 7) {
      return DateFormat('MM/dd').format(dateTime);
    } else if (difference.inDays > 0) {
      return '${difference.inDays}日前';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}時間前';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}分前';
    } else {
      return '今';
    }
  }

  Widget _buildChannelTile(Channel channel) {
    final hasUnread = (channel.unreadCount ?? 0) > 0;
    
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: _getChannelColor(channel.type),
        child: Icon(
          _getChannelIcon(channel.type),
          color: Colors.white,
        ),
      ),
      title: Text(
        channel.name,
        style: TextStyle(
          fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: channel.lastMessage != null
          ? Text(
              channel.lastMessage!.content,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: hasUnread ? Colors.black87 : Colors.grey,
              ),
            )
          : const Text('メッセージがありません'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (channel.lastMessage != null)
            Text(
              _formatTime(channel.lastMessage!.createdAt),
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          if (hasUnread)
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${channel.unreadCount}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EnhancedChatScreen(channelId: channel.id, channelName: channel.name),
          ),
        );
      },
    );
  }

  Color _getChannelColor(ChannelType type) {
    switch (type) {
      case ChannelType.global:
        return Colors.blue;
      case ChannelType.guild:
        return Colors.green;
      case ChannelType.direct:
        return Colors.purple;
      case ChannelType.raid:
        return Colors.red;
    }
  }

  IconData _getChannelIcon(ChannelType type) {
    switch (type) {
      case ChannelType.global:
        return Icons.public;
      case ChannelType.guild:
        return Icons.groups;
      case ChannelType.direct:
        return Icons.person;
      case ChannelType.raid:
        return Icons.shield;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('チャット'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _channels.isEmpty
              ? const Center(
                  child: Text('チャンネルがありません'),
                )
              : RefreshIndicator(
                  onRefresh: _loadChannels,
                  child: ListView.separated(
                    itemCount: _channels.length,
                    separatorBuilder: (context, index) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      return _buildChannelTile(_channels[index]);
                    },
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // 新しいチャンネルやDMを作成するダイアログを表示
          _showCreateChannelDialog();
        },
        child: const Icon(Icons.add_comment),
      ),
    );
  }

  void _showCreateChannelDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('新しいチャット'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.person),
                title: const Text('ダイレクトメッセージ'),
                onTap: () {
                  Navigator.pop(context);
                  // ユーザー選択画面へ遷移
                },
              ),
              ListTile(
                leading: const Icon(Icons.groups),
                title: const Text('ギルドチャット'),
                subtitle: const Text('ギルド画面から参加してください'),
                onTap: () {
                  Navigator.pop(context);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('キャンセル'),
            ),
          ],
        );
      },
    );
  }
}