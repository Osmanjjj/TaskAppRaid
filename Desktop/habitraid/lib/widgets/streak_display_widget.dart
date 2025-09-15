import 'package:flutter/material.dart';
import '../models/habit.dart';

class StreakDisplayWidget extends StatelessWidget {
  final Habit habit;
  final bool showDetails;

  const StreakDisplayWidget({
    super.key,
    required this.habit,
    this.showDetails = false,
  });

  @override
  Widget build(BuildContext context) {
    if (habit.currentStreak == 0 && !showDetails) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: _getStreakGradient(habit.currentStreak),
        borderRadius: BorderRadius.circular(20),
        boxShadow: habit.currentStreak > 0
            ? [
                BoxShadow(
                  color: _getStreakColor(habit.currentStreak).withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getStreakIcon(habit.currentStreak),
            color: Colors.white,
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(
            '${habit.currentStreak}日',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          if (showDetails && habit.longestStreak > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '最長: ${habit.longestStreak}日',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  LinearGradient _getStreakGradient(int streakCount) {
    if (streakCount >= 100) {
      // 虹色グラデーション（100日以上）
      return const LinearGradient(
        colors: [
          Color(0xFFFF6B6B),
          Color(0xFFFECA57),
          Color(0xFF48DBF8),
          Color(0xFF0ABDE3),
        ],
      );
    } else if (streakCount >= 30) {
      // 金色グラデーション（30日以上）
      return const LinearGradient(
        colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
      );
    } else if (streakCount >= 7) {
      // 銀色グラデーション（7日以上）
      return const LinearGradient(
        colors: [Color(0xFFC0C0C0), Color(0xFF808080)],
      );
    } else if (streakCount > 0) {
      // 銅色グラデーション（1-6日）
      return const LinearGradient(
        colors: [Color(0xFFCD7F32), Color(0xFF8B4513)],
      );
    }
    // デフォルト（0日）
    return const LinearGradient(
      colors: [Color(0xFF9E9E9E), Color(0xFF616161)],
    );
  }

  Color _getStreakColor(int streakCount) {
    if (streakCount >= 100) {
      return const Color(0xFFFF6B6B);
    } else if (streakCount >= 30) {
      return const Color(0xFFFFD700);
    } else if (streakCount >= 7) {
      return const Color(0xFFC0C0C0);
    } else if (streakCount > 0) {
      return const Color(0xFFCD7F32);
    }
    return const Color(0xFF9E9E9E);
  }

  IconData _getStreakIcon(int streakCount) {
    if (streakCount >= 100) {
      return Icons.local_fire_department; // 炎アイコン
    } else if (streakCount >= 30) {
      return Icons.star; // 星アイコン
    } else if (streakCount >= 7) {
      return Icons.trending_up; // 上昇アイコン
    }
    return Icons.linear_scale; // デフォルト
  }
}

class StreakBonusIndicator extends StatelessWidget {
  final int streakCount;
  final int basePoints;

  const StreakBonusIndicator({
    super.key,
    required this.streakCount,
    required this.basePoints,
  });

  @override
  Widget build(BuildContext context) {
    final bonus = _calculateBonus();
    if (bonus == 1.0) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.green.withOpacity(0.1),
        border: Border.all(color: Colors.green, width: 1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.trending_up,
            color: Colors.green,
            size: 14,
          ),
          const SizedBox(width: 4),
          Text(
            'x$bonus',
            style: const TextStyle(
              color: Colors.green,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '+${((basePoints * bonus) - basePoints).round()}pt',
            style: TextStyle(
              color: Colors.green.shade700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  double _calculateBonus() {
    if (streakCount >= 100) {
      return 3.0;
    } else if (streakCount >= 30) {
      return 2.0;
    } else if (streakCount >= 7) {
      return 1.5;
    }
    return 1.0;
  }
}