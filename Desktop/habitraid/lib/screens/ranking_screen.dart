import 'package:flutter/material.dart';
import '../services/ranking_service.dart';
import '../models/ranking.dart';

class RankingScreen extends StatefulWidget {
  const RankingScreen({super.key});

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  late TabController _periodController;
  
  List<RankingEntry> _totalRankings = [];
  List<RankingEntry> _weeklyRankings = [];
  List<RankingEntry> _monthlyRankings = [];
  List<RankingEntry> _raidRankings = [];
  List<GuildRanking> _guildRankings = [];
  List<RankingEntry> _streakRankings = [];
  
  bool _isLoading = true;
  RankingEntry? _myRanking;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _periodController = TabController(length: 3, vsync: this);
    _loadRankings();
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    _periodController.dispose();
    super.dispose();
  }
  
  Future<void> _loadRankings() async {
    setState(() => _isLoading = true);
    
    try {
      // 総合ランキング
      final totalRankings = await RankingService.getTotalPointsRanking();
      final myTotalRanking = await RankingService.getMyRanking('total');
      
      // 週間ランキング
      final weeklyRankings = await RankingService.getWeeklyRanking();
      
      // 月間ランキング  
      final monthlyRankings = await RankingService.getMonthlyRanking();
      
      // レイドランキング
      final raidRankings = await RankingService.getRaidDamageRanking();
      
      // ギルドランキング
      final guildRankings = await RankingService.getGuildRanking();
      
      // ストリークランキング
      final streakRankings = await RankingService.getStreakRanking();
      
      if (mounted) {
        setState(() {
          _totalRankings = totalRankings;
          _myRanking = myTotalRanking;
          _weeklyRankings = weeklyRankings;
          _monthlyRankings = monthlyRankings;
          _raidRankings = raidRankings;
          _guildRankings = guildRankings;
          _streakRankings = streakRankings;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('ランキング読み込みエラー: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ランキング'),
        backgroundColor: Colors.amber,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: '総合', icon: Icon(Icons.star, size: 18)),
            Tab(text: '期間', icon: Icon(Icons.calendar_today, size: 18)),
            Tab(text: 'レイド', icon: Icon(Icons.flash_on, size: 18)),
            Tab(text: 'ギルド', icon: Icon(Icons.group, size: 18)),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTotalRankingView(),
                _buildPeriodRankingView(),
                _buildRaidRankingView(),
                _buildGuildRankingView(),
              ],
            ),
    );
  }
  
  Widget _buildTotalRankingView() {
    return Column(
      children: [
        if (_myRanking != null) _buildMyRankingCard(_myRanking!),
        Expanded(
          child: _buildRankingList(_totalRankings),
        ),
      ],
    );
  }
  
  Widget _buildPeriodRankingView() {
    return Column(
      children: [
        Container(
          color: Colors.grey[100],
          child: TabBar(
            controller: _periodController,
            labelColor: Colors.amber,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.amber,
            tabs: const [
              Tab(text: '週間'),
              Tab(text: '月間'),
              Tab(text: 'ストリーク'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _periodController,
            children: [
              _buildRankingList(_weeklyRankings),
              _buildRankingList(_monthlyRankings),
              _buildStreakRankingList(_streakRankings),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildRaidRankingView() {
    return _buildRaidRankingList(_raidRankings);
  }
  
  Widget _buildGuildRankingView() {
    return _buildGuildRankingList(_guildRankings);
  }
  
  Widget _buildMyRankingCard(RankingEntry myRanking) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.amber[300]!, Colors.amber[500]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.amber.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white,
            child: Text(
              '${myRanking.rank}',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.amber,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'あなたのランキング',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  myRanking.username,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${myRanking.totalPoints} pts',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Lv.${myRanking.level}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildRankingList(List<RankingEntry> rankings) {
    if (rankings.isEmpty) {
      return const Center(
        child: Text('ランキングデータがありません'),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: rankings.length,
      itemBuilder: (context, index) {
        final entry = rankings[index];
        return _buildRankingItem(entry, index);
      },
    );
  }
  
  Widget _buildRankingItem(RankingEntry entry, int index) {
    final isTopThree = entry.rank <= 3;
    final rankColor = _getRankColor(entry.rank);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isTopThree 
            ? Border.all(color: rankColor, width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: isTopThree ? rankColor.withOpacity(0.2) : Colors.grey[100],
            shape: BoxShape.circle,
            border: isTopThree
                ? Border.all(color: rankColor, width: 2)
                : null,
          ),
          child: Center(
            child: isTopThree
                ? _getRankIcon(entry.rank)
                : Text(
                    '${entry.rank}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        title: Text(
          entry.username,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Text(
          'Lv.${entry.level}',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${entry.totalPoints}',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isTopThree ? rankColor : Colors.black87,
              ),
            ),
            Text(
              'ポイント',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildRaidRankingList(List<RankingEntry> rankings) {
    if (rankings.isEmpty) {
      return const Center(
        child: Text('レイドランキングデータがありません'),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: rankings.length,
      itemBuilder: (context, index) {
        final entry = rankings[index];
        return _buildRaidRankingItem(entry);
      },
    );
  }
  
  Widget _buildRaidRankingItem(RankingEntry entry) {
    final isTopThree = entry.rank <= 3;
    final rankColor = _getRankColor(entry.rank);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isTopThree 
            ? Border.all(color: rankColor, width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: isTopThree ? rankColor.withOpacity(0.2) : Colors.grey[100],
            shape: BoxShape.circle,
            border: isTopThree
                ? Border.all(color: rankColor, width: 2)
                : null,
          ),
          child: Center(
            child: isTopThree
                ? _getRankIcon(entry.rank)
                : Text(
                    '${entry.rank}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        title: Text(
          entry.username,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Text(
          '参加レイド: ${entry.raidsParticipated ?? 0}回',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _formatDamage(entry.totalDamage ?? 0),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isTopThree ? rankColor : Colors.red,
              ),
            ),
            Text(
              'ダメージ',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildStreakRankingList(List<RankingEntry> rankings) {
    if (rankings.isEmpty) {
      return const Center(
        child: Text('ストリークランキングデータがありません'),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: rankings.length,
      itemBuilder: (context, index) {
        final entry = rankings[index];
        return _buildStreakRankingItem(entry);
      },
    );
  }
  
  Widget _buildStreakRankingItem(RankingEntry entry) {
    final isTopThree = entry.rank <= 3;
    final rankColor = _getRankColor(entry.rank);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isTopThree 
            ? Border.all(color: rankColor, width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: isTopThree ? rankColor.withOpacity(0.2) : Colors.grey[100],
            shape: BoxShape.circle,
            border: isTopThree
                ? Border.all(color: rankColor, width: 2)
                : null,
          ),
          child: Center(
            child: isTopThree
                ? _getRankIcon(entry.rank)
                : Text(
                    '${entry.rank}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        title: Text(
          entry.username,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Text(
          '習慣数: ${entry.habitsWithStreaks ?? 0}個',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 14,
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_fire_department,
                  color: _getStreakColor(entry.maxStreak ?? 0),
                  size: 20,
                ),
                const SizedBox(width: 4),
                Text(
                  '${entry.maxStreak ?? 0}日',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _getStreakColor(entry.maxStreak ?? 0),
                  ),
                ),
              ],
            ),
            Text(
              '連続記録',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildGuildRankingList(List<GuildRanking> rankings) {
    if (rankings.isEmpty) {
      return const Center(
        child: Text('ギルドランキングデータがありません'),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: rankings.length,
      itemBuilder: (context, index) {
        final guild = rankings[index];
        return _buildGuildRankingItem(guild);
      },
    );
  }
  
  Widget _buildGuildRankingItem(GuildRanking guild) {
    final isTopThree = guild.rank <= 3;
    final rankColor = _getRankColor(guild.rank);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isTopThree 
            ? Border.all(color: rankColor, width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: isTopThree ? rankColor.withOpacity(0.2) : Colors.grey[100],
            shape: BoxShape.circle,
            border: isTopThree
                ? Border.all(color: rankColor, width: 2)
                : null,
          ),
          child: Center(
            child: isTopThree
                ? _getRankIcon(guild.rank)
                : Text(
                    '${guild.rank}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        title: Text(
          guild.name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (guild.description != null && guild.description!.isNotEmpty)
              Text(
                guild.description!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
            Text(
              'メンバー: ${guild.memberCount}人',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${guild.totalPoints}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isTopThree ? rankColor : Colors.black87,
              ),
            ),
            Text(
              '平均: ${guild.averagePoints}',
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        isThreeLine: guild.description != null && guild.description!.isNotEmpty,
      ),
    );
  }
  
  Color _getRankColor(int rank) {
    switch (rank) {
      case 1:
        return Colors.amber;
      case 2:
        return Colors.grey[400]!;
      case 3:
        return Colors.orange[700]!;
      default:
        return Colors.grey;
    }
  }
  
  Widget _getRankIcon(int rank) {
    switch (rank) {
      case 1:
        return const Icon(
          Icons.emoji_events,
          color: Colors.amber,
          size: 28,
        );
      case 2:
        return Icon(
          Icons.emoji_events,
          color: Colors.grey[400],
          size: 26,
        );
      case 3:
        return Icon(
          Icons.emoji_events,
          color: Colors.orange[700],
          size: 24,
        );
      default:
        return Text(
          '$rank',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        );
    }
  }
  
  Color _getStreakColor(int streak) {
    if (streak < 3) return Colors.grey;
    if (streak < 7) return Colors.orange;
    if (streak < 14) return Colors.red;
    if (streak < 30) return Colors.purple;
    return Colors.blue;
  }
  
  String _formatDamage(int damage) {
    if (damage >= 1000000) {
      return '${(damage / 1000000).toStringAsFixed(1)}M';
    } else if (damage >= 1000) {
      return '${(damage / 1000).toStringAsFixed(1)}K';
    }
    return damage.toString();
  }
}