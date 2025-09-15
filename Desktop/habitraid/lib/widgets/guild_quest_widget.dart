import 'package:flutter/material.dart';
import '../models/guild.dart';

class GuildQuestCard extends StatelessWidget {
  final GuildQuest quest;
  final VoidCallback? onTap;

  const GuildQuestCard({
    super.key,
    required this.quest,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final progress = quest.progressPercentage;
    final isCompleted = quest.isCompleted;
    final hasExpired = quest.hasExpired;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: isCompleted
                ? LinearGradient(
                    colors: [Colors.green.shade50, Colors.green.shade100],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : hasExpired
                    ? LinearGradient(
                        colors: [Colors.grey.shade50, Colors.grey.shade100],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ヘッダー
              Row(
                children: [
                  Expanded(
                    child: Text(
                      quest.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isCompleted
                                ? Colors.green.shade700
                                : hasExpired
                                    ? Colors.grey
                                    : null,
                          ),
                    ),
                  ),
                  _buildStatusChip(context),
                ],
              ),
              if (quest.description != null) ...[
                const SizedBox(height: 8),
                Text(
                  quest.description!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                ),
              ],
              const SizedBox(height: 12),

              // 進捗バー
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${quest.currentValue} / ${quest.targetValue}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      Text(
                        '${(progress * 100).toStringAsFixed(1)}%',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: _getProgressColor(progress),
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _getProgressColor(progress),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 報酬と期限
              Row(
                children: [
                  // 報酬
                  Expanded(
                    child: Row(
                      children: [
                        Icon(
                          Icons.card_giftcard,
                          size: 16,
                          color: Colors.amber.shade700,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _getRewardsText(),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  // 残り時間
                  if (!isCompleted && !hasExpired)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _getRemainingTimeColor().withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.timer,
                            size: 14,
                            color: _getRemainingTimeColor(),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _getRemainingTimeText(),
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: _getRemainingTimeColor(),
                                      fontWeight: FontWeight.w600,
                                    ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(BuildContext context) {
    Color backgroundColor;
    Color textColor;
    IconData icon;
    String label;

    if (quest.isCompleted) {
      backgroundColor = Colors.green;
      textColor = Colors.white;
      icon = Icons.check_circle;
      label = '完了';
    } else if (quest.hasExpired) {
      backgroundColor = Colors.grey;
      textColor = Colors.white;
      icon = Icons.cancel;
      label = '期限切れ';
    } else {
      backgroundColor = Colors.blue;
      textColor = Colors.white;
      icon = Icons.play_arrow;
      label = '進行中';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Color _getProgressColor(double progress) {
    if (quest.isCompleted) return Colors.green;
    if (quest.hasExpired) return Colors.grey;
    if (progress >= 0.8) return Colors.green;
    if (progress >= 0.5) return Colors.orange;
    return Colors.blue;
  }

  Color _getRemainingTimeColor() {
    final remaining = quest.remainingTime;
    if (remaining.inHours <= 1) return Colors.red;
    if (remaining.inHours <= 24) return Colors.orange;
    return Colors.grey;
  }

  String _getRemainingTimeText() {
    final remaining = quest.remainingTime;
    if (remaining.inDays > 0) {
      return '残り${remaining.inDays}日';
    } else if (remaining.inHours > 0) {
      return '残り${remaining.inHours}時間';
    } else if (remaining.inMinutes > 0) {
      return '残り${remaining.inMinutes}分';
    } else {
      return 'まもなく終了';
    }
  }

  String _getRewardsText() {
    if (quest.rewards.isEmpty) return '報酬なし';
    
    final rewardTexts = quest.rewards.map((reward) {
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
    }).toList();

    return rewardTexts.join(', ');
  }
}

class GuildQuestList extends StatelessWidget {
  final List<GuildQuest> quests;
  final Function(GuildQuest)? onQuestTap;

  const GuildQuestList({
    super.key,
    required this.quests,
    this.onQuestTap,
  });

  @override
  Widget build(BuildContext context) {
    if (quests.isEmpty) {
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

    // アクティブなクエストと完了/期限切れクエストを分ける
    final activeQuests = quests.where((q) => q.isActive && !q.hasExpired).toList();
    final completedQuests = quests.where((q) => q.isCompleted).toList();
    final expiredQuests = quests.where((q) => q.hasExpired && !q.isCompleted).toList();

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        if (activeQuests.isNotEmpty) ...[
          _buildSectionHeader(context, 'アクティブ', Icons.play_arrow, Colors.blue),
          ...activeQuests.map((quest) => GuildQuestCard(
                quest: quest,
                onTap: onQuestTap != null ? () => onQuestTap!(quest) : null,
              )),
        ],
        if (completedQuests.isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildSectionHeader(context, '完了', Icons.check_circle, Colors.green),
          ...completedQuests.map((quest) => GuildQuestCard(
                quest: quest,
                onTap: onQuestTap != null ? () => onQuestTap!(quest) : null,
              )),
        ],
        if (expiredQuests.isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildSectionHeader(context, '期限切れ', Icons.cancel, Colors.grey),
          ...expiredQuests.map((quest) => GuildQuestCard(
                quest: quest,
                onTap: onQuestTap != null ? () => onQuestTap!(quest) : null,
              )),
        ],
      ],
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }
}