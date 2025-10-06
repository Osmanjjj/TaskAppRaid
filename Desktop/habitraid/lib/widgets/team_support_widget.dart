import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math' as math;
import '../services/team_support_service.dart';
import '../services/sound_manager.dart';
import '../theme/game_theme.dart';

class TeamSupportWidget extends StatefulWidget {
  const TeamSupportWidget({Key? key}) : super(key: key);

  @override
  State<TeamSupportWidget> createState() => _TeamSupportWidgetState();
}

class _TeamSupportWidgetState extends State<TeamSupportWidget>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _supportSentController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _supportSentAnimation;
  
  String? _selectedMemberId;
  SupportType _selectedSupportType = SupportType.heal;
  
  @override
  void initState() {
    super.initState();
    _initializeAnimations();
  }
  
  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
    
    _supportSentController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    
    _supportSentAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _supportSentController,
      curve: Curves.elasticOut,
    ));
  }
  
  @override
  void dispose() {
    _pulseController.dispose();
    _supportSentController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Consumer<TeamSupportService>(
      builder: (context, teamService, child) {
        if (!teamService.isInTeam) {
          return _buildNoTeamState();
        }
        
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                GameTheme.darkPurple.withOpacity(0.9),
                Colors.black.withOpacity(0.9),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: GameTheme.primaryGold.withOpacity(0.3),
              width: 2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(teamService),
              const SizedBox(height: 16),
              _buildTeamMembersList(teamService),
              const SizedBox(height: 16),
              _buildSupportActions(teamService),
              const SizedBox(height: 16),
              _buildSupportStats(teamService),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildNoTeamState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.grey.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.group_off,
            size: 48,
            color: Colors.grey.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'チームに参加していません',
            style: TextStyle(
              color: Colors.grey.withOpacity(0.7),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'ギルドに参加してチーム機能を利用しましょう',
            style: TextStyle(
              color: Colors.grey.withOpacity(0.5),
              fontSize: 12,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
  
  Widget _buildHeader(TeamSupportService teamService) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(
              Icons.groups,
              color: GameTheme.primaryGold,
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              'チームサポート',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        if (teamService.hasActiveShield)
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: Colors.lightBlue,
                      width: 2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shield,
                        color: Colors.lightBlue,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'シールド',
                        style: TextStyle(
                          color: Colors.lightBlue,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
  
  Widget _buildTeamMembersList(TeamSupportService teamService) {
    return Container(
      height: 100,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: teamService.teamMembers.length,
        itemBuilder: (context, index) {
          final member = teamService.teamMembers[index];
          final isSelected = member.userId == _selectedMemberId;
          final hpPercentage = member.currentHp / member.maxHp;
          
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedMemberId = isSelected ? null : member.userId;
              });
              soundManager.playSE('tap');
            },
            child: Container(
              width: 80,
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? GameTheme.primaryGold.withOpacity(0.3)
                    : Colors.black.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? GameTheme.primaryGold
                      : Colors.grey.withOpacity(0.3),
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // アバターまたはアイコン
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _getHealthColor(hpPercentage),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        member.displayName.substring(0, 1).toUpperCase(),
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  // 名前
                  Text(
                    member.displayName.length > 8
                        ? '${member.displayName.substring(0, 6)}...'
                        : member.displayName,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 10,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  // HPバー
                  Container(
                    height: 4,
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: hpPercentage,
                      child: Container(
                        decoration: BoxDecoration(
                          color: _getHealthColor(hpPercentage),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildSupportActions(TeamSupportService teamService) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'サポートタイプ',
          style: TextStyle(
            color: Colors.white.withOpacity(0.7),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildSupportButton(
              icon: Icons.favorite,
              label: '回復',
              color: Colors.green,
              type: SupportType.heal,
              isSelected: _selectedSupportType == SupportType.heal,
            ),
            _buildSupportButton(
              icon: Icons.shield,
              label: 'シールド',
              color: Colors.blue,
              type: SupportType.shield,
              isSelected: _selectedSupportType == SupportType.shield,
            ),
            _buildSupportButton(
              icon: Icons.flash_on,
              label: '攻撃UP',
              color: Colors.red,
              type: SupportType.attackBoost,
              isSelected: _selectedSupportType == SupportType.attackBoost,
            ),
            _buildSupportButton(
              icon: Icons.security,
              label: '防御UP',
              color: Colors.purple,
              type: SupportType.defenseBoost,
              isSelected: _selectedSupportType == SupportType.defenseBoost,
            ),
          ],
        ),
        const SizedBox(height: 16),
        // 送信ボタン
        AnimatedBuilder(
          animation: _supportSentAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: 1.0 + (_supportSentAnimation.value * 0.1),
              child: GestureDetector(
                onTap: teamService.canSendSupport && _selectedMemberId != null
                    ? () => _sendSupport(teamService)
                    : null,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: teamService.canSendSupport && _selectedMemberId != null
                          ? [
                              GameTheme.primaryGold,
                              GameTheme.primaryGold.withOpacity(0.7),
                            ]
                          : [
                              Colors.grey.withOpacity(0.5),
                              Colors.grey.withOpacity(0.3),
                            ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: teamService.canSendSupport && _selectedMemberId != null
                        ? [
                            BoxShadow(
                              color: GameTheme.primaryGold.withOpacity(0.5),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      !teamService.canSendSupport
                          ? 'クールダウン中'
                          : _selectedMemberId == null
                              ? 'メンバーを選択'
                              : 'サポート送信',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
  
  Widget _buildSupportButton({
    required IconData icon,
    required String label,
    required Color color,
    required SupportType type,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedSupportType = type;
        });
        soundManager.playSE('tap');
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(0.3)
              : Colors.black.withOpacity(0.3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey.withOpacity(0.3),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? color : Colors.grey,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : Colors.grey,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSupportStats(TeamSupportService teamService) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: GameTheme.primaryGold.withOpacity(0.2),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            icon: Icons.arrow_upward,
            label: '送信',
            value: teamService.supportPointsSent.toString(),
            color: Colors.orange,
          ),
          _buildStatItem(
            icon: Icons.arrow_downward,
            label: '受信',
            value: teamService.supportPointsReceived.toString(),
            color: Colors.green,
          ),
          _buildStatItem(
            icon: Icons.people,
            label: 'チーム',
            value: teamService.teamMembers.length.toString(),
            color: GameTheme.primaryGold,
          ),
        ],
      ),
    );
  }
  
  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: color,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withOpacity(0.5),
            fontSize: 10,
          ),
        ),
      ],
    );
  }
  
  Color _getHealthColor(double percentage) {
    if (percentage > 0.7) return Colors.green;
    if (percentage > 0.3) return Colors.orange;
    return Colors.red;
  }
  
  void _sendSupport(TeamSupportService teamService) async {
    if (_selectedMemberId == null) return;
    
    await teamService.sendSupport(_selectedMemberId!, _selectedSupportType);
    
    // アニメーション再生
    _supportSentController.forward().then((_) {
      _supportSentController.reverse();
    });
    
    // 選択解除
    setState(() {
      _selectedMemberId = null;
    });
  }
}