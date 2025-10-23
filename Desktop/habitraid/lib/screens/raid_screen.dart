import 'package:flutter/material.dart';
import '../models/raid.dart';
import '../models/raid_boss.dart';
import '../services/raid_scheduler.dart';
import '../widgets/raid_battle_widget.dart';
import '../widgets/epic_raid_boss_widget.dart';
import '../widgets/simple_boss_visual.dart';
import '../theme/game_theme.dart';
import '../services/defeat_penalty_service.dart';
import 'raid_battle_screen.dart';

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
      // 今日のボスを取得
      final todaysBoss = RaidScheduler.getTodaysBoss();
      final isRaidActive = RaidScheduler.isRaidActive();
      
      // アクティブなレイドバトルを作成
      final activeRaids = <RaidBattle>[];
      if (isRaidActive) {
        activeRaids.add(RaidBattle(
          id: '1',
          bossId: todaysBoss.id,
          bossName: todaysBoss.name,
          difficulty: todaysBoss.difficulty,
          totalHp: todaysBoss.hp,
          currentHp: todaysBoss.currentHp,
          startTime: DateTime.now().subtract(const Duration(minutes: 30)),
          endTime: DateTime.now().add(const Duration(minutes: 90)),
          status: 'active',
          participantCount: 45,
          totalDamage: todaysBoss.hp - todaysBoss.currentHp,
          createdAt: DateTime.now().subtract(const Duration(hours: 1)),
          updatedAt: DateTime.now(),
        ));
      }
      
      // 過去のレイドバトル（履歴用のサンプルデータ）
      final completedRaids = [
        RaidBattle(
          id: '2',
          bossId: SlimeKing.create().id,
          bossName: SlimeKing.create().name,
          difficulty: 'easy',
          totalHp: 10000,
          currentHp: 0,
          startTime: DateTime.now().subtract(const Duration(days: 1, hours: 20)),
          endTime: DateTime.now().subtract(const Duration(days: 1, hours: 18)),
          status: 'completed',
          participantCount: 120,
          totalDamage: 10000,
          createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 20)),
          updatedAt: DateTime.now().subtract(const Duration(days: 1, hours: 18)),
        ),
        RaidBattle(
          id: '3',
          bossId: FireGuardian.create().id,
          bossName: FireGuardian.create().name,
          difficulty: 'normal',
          totalHp: 15000,
          currentHp: 0,
          startTime: DateTime.now().subtract(const Duration(days: 2, hours: 20)),
          endTime: DateTime.now().subtract(const Duration(days: 2, hours: 18)),
          status: 'completed',
          participantCount: 89,
          totalDamage: 15000,
          createdAt: DateTime.now().subtract(const Duration(days: 2, hours: 20)),
          updatedAt: DateTime.now().subtract(const Duration(days: 2, hours: 18)),
        ),
      ];
      
      if (mounted) {
        setState(() {
          _activeRaids = activeRaids;
          _completedRaids = completedRaids;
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
      backgroundColor: GameTheme.darkBackground,
      appBar: AppBar(
        title: const Text(
          'RAID BATTLE',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
        backgroundColor: Colors.red.shade900,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: GameTheme.primaryGold,
          tabs: const [
            Tab(text: 'ACTIVE', icon: Icon(Icons.flash_on)),
            Tab(text: 'HISTORY', icon: Icon(Icons.history)),
          ],
        ),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: GameTheme.primaryGold,
              ),
            )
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
      color: GameTheme.primaryGold,
      child: Column(
        children: [
          // ヘッダー情報
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.red.shade900.withOpacity(0.8),
                  GameTheme.darkPurple,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border(
                bottom: BorderSide(
                  color: GameTheme.primaryGold.withOpacity(0.3),
                  width: 2,
                ),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildHeaderStat('ACTIVE', _activeRaids.length.toString(), Colors.red),
                    _buildHeaderStat('JOINABLE', _activeRaids.length.toString(), Colors.green),
                    _buildHeaderStat('TODAY\'S KILLS', '2', GameTheme.primaryGold),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: GameTheme.primaryGold.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: GameTheme.primaryGold.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info, color: GameTheme.primaryGold, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'レイドバトルは毎日20:00-22:00に開催',
                          style: TextStyle(
                            color: GameTheme.primaryGold,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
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
            child: _activeRaids.isEmpty
                ? Center(
                    child: Text(
                      'アクティブなレイドがありません',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 16,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _activeRaids.length,
                    itemBuilder: (context, index) {
                      final raid = _activeRaids[index];
                      return _buildRaidCard(raid);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedRaidsTab() {
    return RefreshIndicator(
      onRefresh: _loadRaidData,
      color: GameTheme.primaryGold,
      child: _completedRaids.isEmpty
          ? Center(
              child: Text(
                '完了したレイドがありません',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 16,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _completedRaids.length,
              itemBuilder: (context, index) {
                final raid = _completedRaids[index];
                return _buildRaidCard(raid);
              },
            ),
    );
  }

  Widget _buildRaidCard(RaidBattle raid) {
    final hpPercentage = raid.currentHp / raid.totalHp;
    final difficultyColor = _getDifficultyColor(raid.difficulty ?? 'normal');
    
    return GestureDetector(
      onTap: () => _onRaidTap(raid),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              GameTheme.darkPurple.withOpacity(0.9),
              Colors.black.withOpacity(0.9),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: difficultyColor.withOpacity(0.5),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: difficultyColor.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            // ヘッダー
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: difficultyColor.withOpacity(0.2),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  topRight: Radius.circular(14),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        _getDifficultyIcon(raid.difficulty ?? 'normal'),
                        color: difficultyColor,
                        size: 24,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        raid.bossName ?? 'Unknown Boss',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: difficultyColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      (raid.difficulty ?? 'normal').toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // ボディ
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // HPバー
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'HP',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            '${raid.currentHp} / ${raid.totalHp}',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Stack(
                        children: [
                          Container(
                            height: 20,
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            height: 20,
                            width: MediaQuery.of(context).size.width * hpPercentage * 0.85,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: hpPercentage > 0.5
                                    ? [Colors.green, Colors.lightGreen]
                                    : hpPercentage > 0.2
                                        ? [Colors.orange, Colors.yellow]
                                        : [Colors.red, Colors.orange],
                              ),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: [
                                BoxShadow(
                                  color: hpPercentage > 0.5
                                      ? Colors.green
                                      : hpPercentage > 0.2
                                          ? Colors.orange
                                          : Colors.red,
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // 統計
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildRaidStat(Icons.people, '${raid.participantCount}'),
                      _buildRaidStat(Icons.flash_on, '${raid.totalDamage}'),
                      _buildRaidStat(
                        Icons.timer,
                        raid.status == 'active'
                            ? _formatDuration(raid.remainingTime)
                            : '終了',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRaidStat(IconData icon, String value) {
    return Row(
      children: [
        Icon(
          icon,
          color: GameTheme.primaryGold.withOpacity(0.7),
          size: 16,
        ),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            color: Colors.white.withOpacity(0.9),
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'legendary':
        return const Color(0xFFFFD700);
      case 'epic':
        return const Color(0xFF9B59B6);
      case 'hard':
        return const Color(0xFFE74C3C);
      case 'normal':
        return const Color(0xFF3498DB);
      case 'easy':
        return const Color(0xFF2ECC71);
      default:
        return Colors.grey;
    }
  }

  IconData _getDifficultyIcon(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'legendary':
        return Icons.whatshot;
      case 'epic':
        return Icons.star;
      case 'hard':
        return Icons.bolt;
      case 'normal':
        return Icons.shield;
      case 'easy':
        return Icons.eco;
      default:
        return Icons.help;
    }
  }

  String _formatDuration(Duration duration) {
    if (duration.isNegative) return '終了';
    if (duration.inHours > 0) {
      return '${duration.inHours}時間${duration.inMinutes % 60}分';
    }
    return '${duration.inMinutes}分';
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
            shadows: [
              Shadow(
                color: color.withOpacity(0.5),
                blurRadius: 10,
              ),
            ],
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color.withOpacity(0.8),
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  void _onRaidTap(RaidBattle raid) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _RaidDetailDialog(raid: raid), // Temporary replacement
      ),
    );
  }
}
// 簡易的なRaidDetailDialogクラスを追加
class _RaidDetailDialog extends StatelessWidget {
  final RaidBattle raid;
  
  const _RaidDetailDialog({Key? key, required this.raid}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    final hpPercentage = raid.currentHp / raid.totalHp;
    final difficultyColor = _getDifficultyColor(raid.difficulty ?? 'normal');
    
    return Scaffold(
      backgroundColor: GameTheme.darkBackground,
      appBar: AppBar(
        title: Text(raid.bossName ?? 'レイド詳細'),
        backgroundColor: Colors.red.shade900,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              GameTheme.darkPurple.withOpacity(0.9),
              Colors.black.withOpacity(0.9),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // ボス画像エリア
              Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      difficultyColor.withOpacity(0.3),
                      Colors.transparent,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Icon(
                    _getDifficultyIcon(raid.difficulty ?? 'normal'),
                    size: 100,
                    color: difficultyColor,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              // ボス名と難易度
              Text(
                raid.bossName ?? 'Unknown Boss',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: difficultyColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  (raid.difficulty ?? 'normal').toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              // HPバー
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: GameTheme.primaryGold.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'HP',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '${raid.currentHp} / ${raid.totalHp}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: hpPercentage,
                        minHeight: 25,
                        backgroundColor: Colors.black.withOpacity(0.5),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          hpPercentage > 0.5
                              ? Colors.green
                              : hpPercentage > 0.2
                                  ? Colors.orange
                                  : Colors.red,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${(hpPercentage * 100).toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: GameTheme.primaryGold,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              
              // 統計情報
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildStatCard(Icons.people, '参加者', '${raid.participantCount}'),
                  _buildStatCard(Icons.flash_on, '総ダメージ', '${raid.totalDamage}'),
                  _buildStatCard(
                    Icons.timer,
                    '残り時間',
                    raid.status == 'active'
                        ? _formatDuration(raid.remainingTime)
                        : '終了',
                  ),
                ],
              ),
              const SizedBox(height: 32),
              
              // アクションボタン
              if (raid.status == 'active')
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 0),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () async {
                        // TODO: レイドバトル参加処理
                        // 確認ダイアログを表示
                        final result = await showDialog<bool>(
                          context: context,
                          builder: (BuildContext context) {
                            return AlertDialog(
                              backgroundColor: GameTheme.darkBackground,
                              title: const Text(
                                'レイドバトルに参加',
                                style: TextStyle(color: Colors.white),
                              ),
                              content: Text(
                                '${raid.bossName}のレイドバトルに参加しますか？',
                                style: const TextStyle(color: Colors.white70),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text(
                                    'キャンセル',
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: Text(
                                    '参加する',
                                    style: TextStyle(color: GameTheme.primaryGold),
                                  ),
                                ),
                              ],
                            );
                          },
                        );
                        
                        if (result == true && context.mounted) {
                          // 敗北ペナルティサービスを確認
                          final penaltyService = DefeatPenaltyService();
                          await penaltyService.initialize();
                          
                          if (!penaltyService.canBattle) {
                            // クールダウン中
                            final option = await penaltyService.checkRevivalOptions();
                            final cooldown = penaltyService.remainingCooldown;
                            
                            if (context.mounted) {
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  backgroundColor: GameTheme.darkBackground,
                                  title: const Text(
                                    '⏰ クールダウン中',
                                    style: TextStyle(color: Colors.orange, fontSize: 20),
                                  ),
                                  content: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.timer_off,
                                        size: 60,
                                        color: Colors.orange,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        '次の戦闘まで: ${cooldown.inMinutes}分${cooldown.inSeconds % 60}秒',
                                        style: const TextStyle(color: Colors.white),
                                        textAlign: TextAlign.center,
                                      ),
                                      if (option != null && option.type == RevivalType.freeToken && penaltyService.reviveTokens > 0) ...[
                                        const SizedBox(height: 16),
                                        ElevatedButton.icon(
                                          onPressed: () async {
                                            final success = await penaltyService.performRevival(RevivalType.freeToken);
                                            if (success && context.mounted) {
                                              Navigator.of(context).pop();
                                              // バトル画面に遷移
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) => RaidBattleScreen(raid: raid),
                                                ),
                                              );
                                            }
                                          },
                                          icon: const Icon(Icons.favorite),
                                          label: Text('無料復活 (残り${penaltyService.reviveTokens}回)'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.green,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: Text(
                                        '戻る',
                                        style: const TextStyle(color: Colors.grey),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }
                          } else {
                            // バトル画面に遷移
                            if (context.mounted) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => RaidBattleScreen(raid: raid),
                                ),
                              );
                            }
                          }
                          
                          penaltyService.dispose();
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.flash_on, size: 20, color: Colors.white),
                            SizedBox(width: 8),
                            Text(
                              'バトルに参加',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              
              if (raid.status != 'active')
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Text(
                      'このレイドは終了しました',
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildStatCard(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: GameTheme.primaryGold.withOpacity(0.2),
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: GameTheme.primaryGold,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.6),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
  
  Color _getDifficultyColor(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'legendary':
        return const Color(0xFFFFD700);
      case 'epic':
        return const Color(0xFF9B59B6);
      case 'hard':
        return const Color(0xFFE74C3C);
      case 'normal':
        return const Color(0xFF3498DB);
      case 'easy':
        return const Color(0xFF2ECC71);
      default:
        return Colors.grey;
    }
  }

  IconData _getDifficultyIcon(String difficulty) {
    switch (difficulty.toLowerCase()) {
      case 'legendary':
        return Icons.whatshot;
      case 'epic':
        return Icons.star;
      case 'hard':
        return Icons.bolt;
      case 'normal':
        return Icons.shield;
      case 'easy':
        return Icons.eco;
      default:
        return Icons.help;
    }
  }

  String _formatDuration(Duration duration) {
    if (duration.isNegative) return '終了';
    if (duration.inHours > 0) {
      return '${duration.inHours}時間${duration.inMinutes % 60}分';
    }
    return '${duration.inMinutes}分';
  }
}
