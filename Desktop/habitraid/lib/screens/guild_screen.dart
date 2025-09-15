import 'package:flutter/material.dart';
import '../models/guild.dart';
import '../services/guild_service.dart';
import '../widgets/guild_quest_widget.dart';

class GuildScreen extends StatefulWidget {
  const GuildScreen({super.key});

  @override
  State<GuildScreen> createState() => _GuildScreenState();
}

class _GuildScreenState extends State<GuildScreen> with SingleTickerProviderStateMixin {
  final GuildService _guildService = GuildService();
  late TabController _tabController;
  
  Guild? _myGuild;
  List<Guild> _allGuilds = [];
  List<GuildMember> _guildMembers = [];
  List<GuildQuest> _guildQuests = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadGuildData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadGuildData() async {
    setState(() => _isLoading = true);
    
    try {
      final myGuild = await _guildService.getUserGuild();
      final allGuilds = await _guildService.getAllGuilds();
      
      if (myGuild != null) {
        final members = await _guildService.getGuildMembers(myGuild.id);
        final quests = await _guildService.getGuildQuests(myGuild.id);
        
        if (mounted) {
          setState(() {
            _myGuild = myGuild;
            _guildMembers = members;
            _guildQuests = quests;
          });
        }
      }
      
      if (mounted) {
        setState(() {
          _allGuilds = allGuilds;
        });
      }
    } catch (e) {
      print('Error loading guild data: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _createGuild() async {
    print('Creating guild dialog...');
    final nameController = TextEditingController();
    final descController = TextEditingController();
    
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ギルド作成'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'ギルド名',
                hintText: '例: 朝活の戦士たち',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: '説明',
                hintText: '例: 朝の習慣を頑張る仲間募集中！',
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('作成'),
          ),
        ],
      ),
    );
    
    print('Dialog result: $result, name: ${nameController.text}');
    
    if (result == true && nameController.text.isNotEmpty) {
      try {
        final guild = await _guildService.createGuild(
          nameController.text,
          descController.text,
        );
        
        print('Guild created: $guild');
        
        if (guild != null) {
          await _loadGuildData();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('ギルドを作成しました')),
            );
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('ギルドの作成に失敗しました'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        print('Error creating guild: $e');
        String errorMessage = 'ギルドの作成に失敗しました';
        
        if (e.toString().contains('User not logged in')) {
          errorMessage = 'ログインが必要です';
        } else if (e.toString().contains('already in a guild')) {
          errorMessage = '既にギルドに所属しています';
        } else if (e.toString().contains('violates foreign key constraint')) {
          errorMessage = 'データベースエラー: ユーザー認証に問題があります';
        } else if (e.toString().contains('permission denied')) {
          errorMessage = 'データベースエラー: 権限がありません';
        } else {
          errorMessage = 'エラー: ${e.toString()}';
        }
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    }
  }

  Future<void> _joinGuild(String guildId) async {
    final success = await _guildService.joinGuild(guildId);
    if (success) {
      _loadGuildData();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ギルドに参加しました')),
      );
    }
  }

  Future<void> _leaveGuild() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ギルドを離脱'),
        content: const Text('本当にギルドを離脱しますか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('離脱'),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      final success = await _guildService.leaveGuild();
      if (success) {
        _loadGuildData();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ギルドを離脱しました')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_myGuild != null) {
      // ギルドがある場合はタブ表示
      return Scaffold(
        appBar: AppBar(
          title: const Text('ギルド'),
          backgroundColor: Colors.green.shade700,
          bottom: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'メンバー'),
              Tab(text: 'クエスト'),
              Tab(text: 'ギルド一覧'),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                controller: _tabController,
                children: [
                  _buildMyGuildView(),
                  _buildQuestTab(),
                  _buildAllGuildsView(),
                ],
              ),
      );
    } else {
      // ギルドがない場合は通常の画面
      return Scaffold(
        appBar: AppBar(
          title: const Text('ギルド'),
          backgroundColor: Colors.green.shade700,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _buildNoGuildView(),
      );
    }
  }

  Widget _buildMyGuildView() {
    if (_myGuild == null) return const SizedBox();
    
    return RefreshIndicator(
      onRefresh: _loadGuildData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Guild Info Card
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.green.shade100,
                          child: Text(
                            _myGuild?.name.isNotEmpty == true ? _myGuild!.name[0].toUpperCase() : '?',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _myGuild!.name,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Lv.${_myGuild!.level}',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.exit_to_app),
                          onPressed: _leaveGuild,
                          color: Colors.red,
                        ),
                      ],
                    ),
                    if (_myGuild!.description != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _myGuild!.description!,
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                    ],
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: (_myGuild!.experience % 1000) / 1000,
                      backgroundColor: Colors.grey.shade300,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.green.shade600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'EXP: ${_myGuild!.experience} / ${_myGuild!.level * 1000}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            
            // Members Section
            const SizedBox(height: 20),
            Text(
              'メンバー (${_guildMembers.length}/${_myGuild?.maxMembers ?? 30})',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(
              _guildMembers.length > 5 ? 5 : _guildMembers.length,
              (index) {
                final member = _guildMembers[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: member.isLeader
                          ? Colors.amber.shade100
                          : member.isOfficer
                              ? Colors.blue.shade100
                              : Colors.grey.shade200,
                      child: Text(
                        member.userDisplayName[0].toUpperCase(),
                        style: TextStyle(
                          color: member.isLeader
                              ? Colors.amber.shade700
                              : member.isOfficer
                                  ? Colors.blue.shade700
                                  : Colors.grey.shade700,
                        ),
                      ),
                    ),
                    title: Text(member.userDisplayName),
                    subtitle: Text(member.roleDisplayName),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '貢献度',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        Text(
                          '${member.contributionPoints}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            
            // Quests Section
            if (_guildQuests.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text(
                'ギルドクエスト',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ...List.generate(
                _guildQuests.length > 3 ? 3 : _guildQuests.length,
                (index) {
                  final quest = _guildQuests[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  quest.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade100,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '報酬: ${quest.rewards.isNotEmpty ? quest.rewards.first.amount : 0}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.orange.shade700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (quest.description != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              quest.description!,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: quest.progressPercentage,
                            backgroundColor: Colors.grey.shade300,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              quest.isCompleted
                                  ? Colors.green
                                  : Colors.blue,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${quest.currentValue}/${quest.targetValue}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              Text(
                                '残り${quest.remainingTime.inHours}時間',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildQuestTab() {
    if (_guildQuests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.assignment_outlined,
                size: 64,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                '現在のクエストはありません',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.grey.shade600,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                '新しいクエストが追加されるまでお待ちください',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade500,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return GuildQuestList(
      quests: _guildQuests,
      onQuestTap: (quest) {
        // クエスト詳細ダイアログを表示
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(quest.title),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (quest.description != null) ...[
                  Text(quest.description!),
                  const SizedBox(height: 16),
                ],
                Text('進捗: ${quest.currentValue}/${quest.targetValue}'),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: quest.progressPercentage,
                  backgroundColor: Colors.grey.shade300,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    quest.isCompleted ? Colors.green : Colors.blue,
                  ),
                ),
                const SizedBox(height: 16),
                Text('報酬:'),
                ...quest.rewards.map((reward) => Padding(
                  padding: const EdgeInsets.only(left: 16, top: 4),
                  child: Text('• ${_getRewardText(reward)}'),
                )),
                const SizedBox(height: 16),
                if (!quest.isCompleted && !quest.hasExpired)
                  Text(
                    '残り時間: ${_formatRemainingTime(quest.remainingTime)}',
                    style: TextStyle(
                      color: quest.remainingTime.inHours <= 24
                          ? Colors.orange
                          : Colors.grey,
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('閉じる'),
              ),
            ],
          ),
        );
      },
    );
  }

  String _getRewardText(GuildQuestReward reward) {
    switch (reward.type) {
      case 'crystal':
        return '結晶×${reward.amount}';
      case 'experience':
        return '経験値×${reward.amount}';
      case 'item':
        return 'アイテム×${reward.amount}';
      default:
        return '${reward.type}×${reward.amount}';
    }
  }

  String _formatRemainingTime(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays}日';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}時間';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}分';
    } else {
      return 'まもなく終了';
    }
  }

  Widget _buildAllGuildsView() {
    return RefreshIndicator(
      onRefresh: _loadGuildData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _allGuilds.length,
        itemBuilder: (context, index) {
          final guild = _allGuilds[index];
          final isMine = guild.id == _myGuild?.id;
          
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.green.shade100,
                child: Text(
                  guild.name[0].toUpperCase(),
                  style: TextStyle(
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(guild.name),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (guild.description != null)
                    Text(
                      guild.description!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.people, size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(
                        '${guild.memberCount}/${guild.maxMembers}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(Icons.star, size: 16, color: Colors.amber.shade600),
                      const SizedBox(width: 4),
                      Text(
                        'Lv.${guild.level}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              trailing: isMine
                  ? const Chip(
                      label: Text('参加中'),
                      backgroundColor: Colors.green,
                      labelStyle: TextStyle(color: Colors.white),
                    )
                  : guild.hasSpace
                      ? ElevatedButton(
                          onPressed: _myGuild == null
                              ? () => _joinGuild(guild.id)
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                          child: const Text('参加'),
                        )
                      : const Chip(
                          label: Text('満員'),
                          backgroundColor: Colors.grey,
                        ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildNoGuildView() {
    return RefreshIndicator(
      onRefresh: _loadGuildData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 40),
            Icon(
              Icons.group_outlined,
              size: 100,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 20),
            const Text(
              'まだギルドに参加していません',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'ギルドに参加して仲間と一緒に目標を達成しましょう',
              style: TextStyle(
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 32),
            
            // Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: _createGuild,
                  icon: const Icon(Icons.add),
                  label: const Text('ギルド作成'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () {
                    // タブコントローラーが無い場合は、スクロールして下のギルド一覧を表示
                    // または別の画面に遷移する処理を追加可能
                  },
                  icon: const Icon(Icons.search),
                  label: const Text('ギルド探索'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 40),
            
            // Available Guilds
            const Text(
              '参加可能なギルド',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            ...List.generate(
              _allGuilds.length > 3 ? 3 : _allGuilds.length,
              (index) {
                final guild = _allGuilds[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.green.shade100,
                      child: Text(
                        guild.name[0].toUpperCase(),
                        style: TextStyle(
                          color: Colors.green.shade700,
                        ),
                      ),
                    ),
                    title: Text(guild.name),
                    subtitle: Text(
                      'メンバー: ${guild.memberCount}/${guild.maxMembers}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: guild.hasSpace
                        ? ElevatedButton(
                            onPressed: () => _joinGuild(guild.id),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                            ),
                            child: const Text('参加'),
                          )
                        : const Chip(
                            label: Text('満員'),
                            backgroundColor: Colors.grey,
                          ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}