import 'package:flutter/material.dart';
import '../models/raid.dart';
import '../widgets/raid_battle_widget.dart';

class RaidScreen extends StatefulWidget {
  const RaidScreen({super.key});

  @override
  State<RaidScreen> createState() => _RaidScreenState();
}

class _RaidScreenState extends State<RaidScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;
  List<RaidBattle> _activeRaids = [];
  List<RaidBattle> _completedRaids = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadRaidData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadRaidData() async {
    setState(() => _isLoading = true);
    
    try {
      // TODO: 実際のAPI呼び出しに置き換え
      await Future.delayed(const Duration(seconds: 1));
      
      // サンプルデータ
      final sampleRaids = [
        RaidBattle(
          id: '1',
          bossId: 'boss1',
          bossName: '古代のドラゴン',
          difficulty: 'normal',
          totalHp: 50000,
          currentHp: 35000,
          startTime: DateTime.now().subtract(const Duration(minutes: 30)),
          endTime: DateTime.now().add(const Duration(minutes: 90)),
          status: 'active',
          participantCount: 45,
          totalDamage: 15000,
          createdAt: DateTime.now().subtract(const Duration(hours: 1)),
          updatedAt: DateTime.now(),
        ),
        RaidBattle(
          id: '2',
          bossId: 'boss2',
          bossName: '氷の魔王',
          difficulty: 'hard',
          totalHp: 75000,
          currentHp: 0,
          startTime: DateTime.now().subtract(const Duration(hours: 3)),
          endTime: DateTime.now().subtract(const Duration(minutes: 30)),
          status: 'completed',
          participantCount: 82,
          totalDamage: 75000,
          createdAt: DateTime.now().subtract(const Duration(hours: 4)),
          updatedAt: DateTime.now().subtract(const Duration(minutes: 30)),
        ),
      ];
      
      if (mounted) {
        setState(() {
          _activeRaids = sampleRaids.where((r) => r.status == 'active').toList();
          _completedRaids = sampleRaids.where((r) => r.status != 'active').toList();
        });
      }
    } catch (e) {
      print('Error loading raid data: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('レイドバトル'),
        backgroundColor: Colors.red.shade700,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'アクティブ', icon: Icon(Icons.flash_on)),
            Tab(text: '履歴', icon: Icon(Icons.history)),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildActiveRaidsTab(),
                _buildCompletedRaidsTab(),
              ],
            ),
    );
  }

  Widget _buildActiveRaidsTab() {
    return RefreshIndicator(
      onRefresh: _loadRaidData,
      child: Column(
        children: [
          // ヘッダー情報
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.red.shade50, Colors.orange.shade50],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildHeaderStat('アクティブ', _activeRaids.length.toString(), Colors.red),
                    _buildHeaderStat('参加可能', _activeRaids.length.toString(), Colors.green),
                    _buildHeaderStat('今日の討伐', '2', Colors.blue),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info, color: Colors.amber.shade700, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'レイドバトルは毎日20:00-22:00に開催されます',
                          style: TextStyle(
                            color: Colors.amber.shade700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // レイドリスト
          Expanded(
            child: RaidBattleList(
              raids: _activeRaids,
              onRaidTap: _onRaidTap,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedRaidsTab() {
    return RefreshIndicator(
      onRefresh: _loadRaidData,
      child: RaidBattleList(
        raids: _completedRaids,
        onRaidTap: _onRaidTap,
      ),
    );
  }

  Widget _buildHeaderStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color.withOpacity(0.8),
          ),
        ),
      ],
    );
  }

  void _onRaidTap(RaidBattle raid) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => RaidBattleDetailScreen(raid: raid),
      ),
    );
  }
}

class RaidBattleDetailScreen extends StatefulWidget {
  final RaidBattle raid;

  const RaidBattleDetailScreen({
    super.key,
    required this.raid,
  });

  @override
  State<RaidBattleDetailScreen> createState() => _RaidBattleDetailScreenState();
}

class _RaidBattleDetailScreenState extends State<RaidBattleDetailScreen> {
  bool _isAttacking = false;
  int _battlePoints = 10;
  List<DamageLog> _recentDamage = [];

  @override
  void initState() {
    super.initState();
    _loadBattleData();
  }

  Future<void> _loadBattleData() async {
    // TODO: 実際のAPI呼び出しに置き換え
    // サンプルダメージログ
    _recentDamage = [
      DamageLog(
        id: '1',
        raidId: widget.raid.id,
        userId: 'user1',
        username: 'プレイヤー1',
        damage: 1250,
        skillUsed: '炎の剣',
        criticalHit: true,
        createdAt: DateTime.now().subtract(const Duration(seconds: 30)),
      ),
      DamageLog(
        id: '2',
        raidId: widget.raid.id,
        userId: 'user2',
        username: 'プレイヤー2',
        damage: 980,
        skillUsed: null,
        criticalHit: false,
        createdAt: DateTime.now().subtract(const Duration(minutes: 1)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isActive = widget.raid.isActive;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.raid.bossName ?? 'レイドバトル'),
        backgroundColor: Colors.red.shade700,
      ),
      body: Column(
        children: [
          // ボス情報エリア
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.red.shade100, Colors.orange.shade100],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Column(
              children: [
                // ボス画像
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.red.shade300,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.whatshot,
                    size: 64,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                
                // HP バー
                Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'HP',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        Text(
                          '${_formatNumber(widget.raid.currentHp)} / ${_formatNumber(widget.raid.totalHp)}',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: widget.raid.hpPercentage / 100,
                      minHeight: 16,
                      backgroundColor: Colors.grey.shade300,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        widget.raid.hpPercentage > 50 ? Colors.green : 
                        widget.raid.hpPercentage > 20 ? Colors.orange : Colors.red,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // 統計
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatColumn('参加者', widget.raid.participantCount.toString()),
                    _buildStatColumn('総ダメージ', _formatNumber(widget.raid.totalDamage)),
                    _buildStatColumn('残り時間', _formatDuration(widget.raid.remainingTime)),
                  ],
                ),
              ],
            ),
          ),
          
          // バトルポイント選択
          if (isActive) ...[
            Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'バトルポイントを選択',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Slider(
                          value: _battlePoints.toDouble(),
                          min: 1,
                          max: 50,
                          divisions: 49,
                          label: '$_battlePoints BP',
                          onChanged: (value) {
                            setState(() {
                              _battlePoints = value.round();
                            });
                          },
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Text(
                          '$_battlePoints BP',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: Colors.blue.shade700,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // 攻撃ボタン
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                child: BattleActionButton(
                  label: '攻撃',
                  icon: Icons.flash_on,
                  isLoading: _isAttacking,
                  onPressed: _attack,
                  color: Colors.red,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          
          // ダメージログ
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(8),
                        topRight: Radius.circular(8),
                      ),
                    ),
                    child: Text(
                      'ダメージログ',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(8),
                      itemCount: _recentDamage.length,
                      itemBuilder: (context, index) {
                        final damage = _recentDamage[index];
                        return _buildDamageLogItem(damage);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildDamageLogItem(DamageLog damage) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: damage.criticalHit ? Colors.orange.shade50 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: damage.criticalHit ? Colors.orange.shade200 : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              damage.username ?? 'Unknown',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          if (damage.skillUsed != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                damage.skillUsed!,
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.blue.shade700,
                ),
              ),
            ),
          const SizedBox(width: 8),
          Text(
            _formatNumber(damage.damage),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: damage.criticalHit ? Colors.orange.shade700 : Colors.grey.shade700,
            ),
          ),
          if (damage.criticalHit)
            Icon(
              Icons.star,
              size: 16,
              color: Colors.orange.shade700,
            ),
        ],
      ),
    );
  }

  Future<void> _attack() async {
    if (_isAttacking) return;
    
    setState(() => _isAttacking = true);
    
    try {
      // TODO: 実際のAPI呼び出しに置き換え
      await Future.delayed(const Duration(seconds: 1));
      
      // サンプルダメージ計算
      final damage = _battlePoints * 50 + (DateTime.now().millisecondsSinceEpoch % 100);
      final isCritical = DateTime.now().millisecondsSinceEpoch % 5 == 0;
      
      // ダメージログに追加
      setState(() {
        _recentDamage.insert(0, DamageLog(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          raidId: widget.raid.id,
          userId: 'current_user',
          username: 'あなた',
          damage: isCritical ? (damage * 1.5).round() : damage,
          skillUsed: isCritical ? '会心の一撃' : null,
          criticalHit: isCritical,
          createdAt: DateTime.now(),
        ));
      });
      
      // 成功メッセージ
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${isCritical ? damage * 1.5 : damage}ダメージ！${isCritical ? '会心の一撃!' : ''}'),
          backgroundColor: isCritical ? Colors.orange : Colors.green,
        ),
      );
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('攻撃に失敗しました: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isAttacking = false);
    }
  }

  String _formatNumber(int number) {
    if (number >= 1000000) {
      return '${(number / 1000000).toStringAsFixed(1)}M';
    } else if (number >= 1000) {
      return '${(number / 1000).toStringAsFixed(1)}K';
    }
    return number.toString();
  }

  String _formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}:${(duration.inMinutes % 60).toString().padLeft(2, '0')}';
    } else {
      return '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';
    }
  }
}