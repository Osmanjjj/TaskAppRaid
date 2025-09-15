import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/friend_service.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Friend> _friends = [];
  List<FriendRequest> _pendingRequests = [];
  List<FriendRequest> _sentRequests = [];
  String? _myFriendCode;
  bool _isLoading = true;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      final results = await Future.wait([
        FriendService.getFriendsList(),
        FriendService.getPendingRequests(),
        FriendService.getSentRequests(),
        FriendService.getOrCreateFriendCode(),
      ]);
      
      setState(() {
        _friends = results[0] as List<Friend>;
        _pendingRequests = results[1] as List<FriendRequest>;
        _sentRequests = results[2] as List<FriendRequest>;
        _myFriendCode = results[3] as String?;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('データの読み込みに失敗しました: $e')),
        );
      }
    }
  }
  
  Future<void> _sendSupport(String friendId) async {
    final success = await FriendService.sendFriendSupport(friendId);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('応援を送りました！+2 💎')),
      );
      _loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('本日の応援上限に達しています')),
      );
    }
  }
  
  Future<void> _acceptRequest(String requestId) async {
    final success = await FriendService.acceptFriendRequest(requestId);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('フレンドリクエストを承認しました！+10 💎')),
      );
      _loadData();
    }
  }
  
  Future<void> _rejectRequest(String requestId) async {
    final success = await FriendService.rejectFriendRequest(requestId);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('フレンドリクエストを拒否しました')),
      );
      _loadData();
    }
  }
  
  Future<void> _removeFriend(String friendId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('フレンド削除'),
        content: const Text('このフレンドを削除してもよろしいですか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('削除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      final success = await FriendService.removeFriend(friendId);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('フレンドを削除しました')),
        );
        _loadData();
      }
    }
  }
  
  void _showAddFriendDialog() {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('フレンド追加'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('フレンドコードを入力してください'),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'フレンドコード',
                hintText: 'XXXXXXXX',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.characters,
              maxLength: 8,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () async {
              final code = controller.text.trim();
              if (code.length != 8) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('フレンドコードは8文字です')),
                );
                return;
              }
              
              Navigator.pop(context);
              
              // ユーザーを検索
              final user = await FriendService.findUserByFriendCode(code);
              if (user == null) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('ユーザーが見つかりません')),
                  );
                }
                return;
              }
              
              // フレンドリクエストを送信
              final success = await FriendService.sendFriendRequest(
                user['user_id'],
                message: 'フレンドになりましょう！',
              );
              
              if (success) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${user['username']}にリクエストを送信しました')),
                  );
                  _loadData();
                }
              } else {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('既にリクエスト済みまたはフレンドです')),
                  );
                }
              }
            },
            child: const Text('送信'),
          ),
        ],
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('フレンド'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: 'フレンド (${_friends.length})'),
            Tab(text: 'リクエスト (${_pendingRequests.length})'),
            const Tab(text: 'マイコード'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                // フレンドリスト
                _buildFriendsList(),
                // リクエスト
                _buildRequestsList(),
                // マイコード
                _buildMyCode(),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddFriendDialog,
        child: const Icon(Icons.person_add),
      ),
    );
  }
  
  Widget _buildFriendsList() {
    if (_friends.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.people_outline, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('フレンドがいません', style: TextStyle(fontSize: 18)),
            SizedBox(height: 8),
            Text('フレンドコードを共有して追加しましょう！'),
          ],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: _friends.length,
      itemBuilder: (context, index) {
        final friend = _friends[index];
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundImage: friend.avatarUrl != null
                  ? NetworkImage(friend.avatarUrl!)
                  : null,
              child: friend.avatarUrl == null
                  ? Text(friend.username[0].toUpperCase())
                  : null,
            ),
            title: Row(
              children: [
                Text(friend.username),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Lv.${friend.level}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
                if (friend.isOnline) ...[
                  const SizedBox(width: 8),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
            subtitle: Text(friend.lastActiveText),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!friend.dailySupportSent)
                  IconButton(
                    icon: const Icon(Icons.favorite, color: Colors.pink),
                    onPressed: () => _sendSupport(friend.friendId),
                    tooltip: '応援を送る',
                  )
                else
                  const Icon(Icons.check_circle, color: Colors.green),
                PopupMenuButton(
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'remove',
                      child: Text('フレンド削除'),
                    ),
                  ],
                  onSelected: (value) {
                    if (value == 'remove') {
                      _removeFriend(friend.friendId);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
  
  Widget _buildRequestsList() {
    if (_pendingRequests.isEmpty && _sentRequests.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.mail_outline, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('リクエストはありません', style: TextStyle(fontSize: 18)),
          ],
        ),
      );
    }
    
    return ListView(
      padding: const EdgeInsets.all(8),
      children: [
        if (_pendingRequests.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Text('受信', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          ..._pendingRequests.map((request) => Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundImage: request.senderAvatar != null
                    ? NetworkImage(request.senderAvatar!)
                    : null,
                child: request.senderAvatar == null
                    ? Text(request.senderName[0].toUpperCase())
                    : null,
              ),
              title: Text(request.senderName),
              subtitle: Text(request.message ?? 'フレンドリクエスト'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.check, color: Colors.green),
                    onPressed: () => _acceptRequest(request.id),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () => _rejectRequest(request.id),
                  ),
                ],
              ),
            ),
          )),
        ],
        if (_sentRequests.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Text('送信済み', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          ..._sentRequests.map((request) => Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundImage: request.receiverAvatar != null
                    ? NetworkImage(request.receiverAvatar!)
                    : null,
                child: request.receiverAvatar == null
                    ? Text(request.receiverName[0].toUpperCase())
                    : null,
              ),
              title: Text(request.receiverName),
              subtitle: const Text('承認待ち'),
            ),
          )),
        ],
      ],
    );
  }
  
  Widget _buildMyCode() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.qr_code, size: 64, color: Colors.blue),
            const SizedBox(height: 24),
            const Text(
              'あなたのフレンドコード',
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(context).primaryColor,
                  width: 2,
                ),
              ),
              child: Text(
                _myFriendCode ?? '--------',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilledButton.icon(
                  onPressed: _myFriendCode != null
                      ? () {
                          Clipboard.setData(ClipboardData(text: _myFriendCode!));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('コピーしました')),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.copy),
                  label: const Text('コピー'),
                ),
                const SizedBox(width: 16),
                OutlinedButton.icon(
                  onPressed: _loadData,
                  icon: const Icon(Icons.refresh),
                  label: const Text('更新'),
                ),
              ],
            ),
            const SizedBox(height: 32),
            const Text(
              'このコードを友達に共有して\nフレンドになりましょう！',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}