import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart';
import '../models/habit.dart';
import '../models/user.dart';
import '../models/crystal.dart';
import '../models/character.dart';
import '../widgets/pixel_character_widget.dart';
import '../widgets/rpg_pixel_characters.dart';
import '../widgets/premium_character_widget.dart';
import '../widgets/level_up_animation.dart';
import '../utils/level_calculator.dart';
import '../services/streak_service.dart';
import '../widgets/habit_completion_animation.dart';
import '../services/monster_attack_service.dart';
import '../services/bp_service.dart';
import '../widgets/player_status_widget.dart';
import '../widgets/battle_damage_effect.dart';
import '../widgets/ai_analysis_button.dart';
import 'package:provider/provider.dart';
import 'habits/habits_list_screen.dart';
import 'battle/battle_points_screen.dart';
import 'mvp_gacha_screen.dart';
import 'character_detail_screen.dart';
import 'character/character_screen.dart';
import 'guild_screen.dart';
import 'raid_screen.dart';
import 'ranking_screen.dart';
import 'chat_list_screen.dart';
import 'enhanced_chat_screen.dart';
import 'character_collection_screen.dart';
import 'analytics_dashboard_screen.dart';
import 'settings_screen.dart';
import 'profile_screen.dart';
import 'inventory_screen.dart';
import 'friends_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  User? _currentUser;
  List<Habit> _todayHabits = [];
  Crystal? _userCrystals;
  UserCharacter? _mainCharacter;
  bool _isLoading = true;
  Set<String> _completedHabitIds = {};  // 今日完了した習慣のIDを記録
  Map<String, int> _habitStreaks = {};  // 各習慣のストリーク数
  late MonsterAttackService _monsterAttackService;

  @override
  void initState() {
    super.initState();
    _monsterAttackService = MonsterAttackService();
    _monsterAttackService.initialize();
    _loadUserData();
    _loadCompletedHabits();
    _loadStreaks();
    _loadMainCharacter();
    _loadActiveCharacter();
  }

  String _getCharacterClass(String characterId) {
    switch (characterId) {
      case 'char_001':
      case 'char_004':
      case 'char_005':
        return 'Warrior';
      case 'char_002':
        return 'Mage';
      case 'char_003':
        return 'Rogue';
      default:
        return 'Warrior';
    }
  }

  int _getRarityValue(String? rarity) {
    switch (rarity) {
      case 'SSR':
        return 5;
      case 'SR':
        return 4;
      case 'R':
        return 3;
      case 'N':
        return 2;
      default:
        return 3;
    }
  }

  String _getCharacterElement(String characterId) {
    switch (characterId) {
      case 'char_001':
        return 'fire';
      case 'char_002':
        return 'water';
      case 'char_003':
        return 'wind';
      case 'char_004':
        return 'light';
      case 'char_005':
        return 'dark';
      default:
        return 'neutral';
    }
  }

  Future<void> _loadActiveCharacter() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      // アクティブキャラクターIDを取得
      final settingsResponse = await supabase
          .from('user_settings')
          .select('active_character_id')
          .eq('user_id', userId)
          .maybeSingle();

      String activeCharacterId = settingsResponse?['active_character_id'] ?? 'char_001';
      
      // キャラクター情報を取得
      final characterResponse = await supabase
          .from('user_characters')
          .select()
          .eq('user_id', userId)
          .eq('character_id', activeCharacterId)
          .maybeSingle();

      if (characterResponse != null && mounted) {
        setState(() {
          _mainCharacter = UserCharacter(
            id: characterResponse['id'] ?? '',
            userId: userId,
            characterId: characterResponse['character_id'],
            name: characterResponse['character_name'],
            rarity: _getRarityValue(characterResponse['rarity']),
            level: characterResponse['level'] ?? 1,
            experience: characterResponse['experience'] ?? 0,
            attack: 50,
            defense: 30,
            hp: 100,
            element: _getCharacterElement(characterResponse['character_id']),
            isMain: true,
            obtainedAt: characterResponse['obtained_at'] != null 
                ? DateTime.parse(characterResponse['obtained_at'])
                : DateTime.now(),
          );
        });
      }
    } catch (e) {
      print('アクティブキャラクター読み込みエラー: $e');
    }
  }

  Future<void> _loadMainCharacter() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      final response = await supabase
          .rpc('get_user_characters', params: {'p_user_id': userId});
      
      if (response != null && response is List && response.isNotEmpty) {
        // メインキャラクターを探す
        final mainChar = response.firstWhere(
          (char) => char['is_main'] == true,
          orElse: () => response.first,
        );
        
        if (mounted) {
          setState(() {
            _mainCharacter = UserCharacter.fromJson(mainChar);
          });
        }
      }
    } catch (e) {
      print('メインキャラクター読み込みエラー: $e');
    }
  }

  Future<void> _loadStreaks() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      final streaks = <String, int>{};
      for (final habit in _todayHabits) {
        final streak = await StreakService.getHabitStreak(habit.id, userId);
        streaks[habit.id] = streak;
      }
      
      if (mounted) {
        setState(() {
          _habitStreaks = streaks;
        });
      }
    } catch (e) {
      print('ストリーク読み込みエラー: $e');
    }
  }

  Future<void> _loadCompletedHabits() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      
      // 今日の開始時刻を取得（00:00:00）
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);
      
      // 今日完了した習慣のログを取得
      final logs = await supabase
          .from('habit_logs')
          .select('habit_id')
          .eq('user_id', userId)
          .gte('completed_at', todayStart.toIso8601String());
      
      if (logs != null && logs is List) {
        setState(() {
          _completedHabitIds = logs.map<String>((log) => log['habit_id'] as String).toSet();
        });
        print('今日完了した習慣: ${_completedHabitIds.length}件');
      }
    } catch (e) {
      print('完了習慣の読み込みエラー: $e');
    }
  }

  Future<void> _loadUserData() async {
    if (!mounted) return;
    
    setState(() => _isLoading = true);
    
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) {
        print('ユーザーIDが見つかりません');
        setState(() => _isLoading = false);
        return;
      }
      
      print('ユーザーID: $userId のデータを読み込み中...');

      // ユーザー情報を取得または作成
      try {
        var userResponse = await supabase
            .from('users')
            .select()
            .eq('id', userId)
            .maybeSingle();
        
        if (userResponse == null) {
          // ユーザーデータが存在しない場合は作成
          print('ユーザーデータが存在しないため、新規作成します');
          final username = supabase.auth.currentUser?.email?.split('@')[0] ?? 'user';
          
          await supabase.from('users').insert({
            'id': userId,
            'username': username,
            'level': 1,
            'experience': 0,
            'total_points': 0,
            'current_stamina': 100,
            'max_stamina': 100,
          });
          
          // 再度取得
          userResponse = await supabase
              .from('users')
              .select()
              .eq('id', userId)
              .maybeSingle();
        }
        
        if (userResponse != null) {
          setState(() {
            _currentUser = User.fromJson(userResponse as Map<String, dynamic>);
          });
          print('ユーザー情報: ${_currentUser?.username}, Lv.${_currentUser?.level}, ${_currentUser?.totalPoints}pts');
          print('経験値詳細: experience=${_currentUser?.experience}, 現在のレベル内経験値=${LevelCalculator.getCurrentLevelExp(_currentUser?.experience ?? 0)}');
        }
      } catch (e) {
        print('ユーザー情報取得エラー: $e');
      }

      // 習慣を取得（習慣管理画面と全く同じクエリ）
      try {
        final habitsResponse = await supabase
            .from('habits')
            .select()
            .eq('user_id', userId)
            .order('created_at', ascending: false);
        
        print('習慣データ取得結果: $habitsResponse');
        
        if (habitsResponse != null && habitsResponse is List) {
          setState(() {
            _todayHabits = habitsResponse
                .map((e) => Habit.fromJson(e))
                .toList();
          });
          
          print('${_todayHabits.length}件の習慣を読み込みました');
          for (var habit in _todayHabits) {
            print('- ${habit.title} (${habit.id})');
          }
        } else {
          print('習慣データが空です');
          setState(() {
            _todayHabits = [];
          });
        }
      } catch (e) {
        print('習慣取得エラー: $e');
        setState(() {
          _todayHabits = [];
        });
      }

      // 結晶情報を取得または初期化
      try {
        var crystalResponse = await supabase
            .from('crystals')
            .select()
            .eq('user_id', userId)
            .maybeSingle();
        
        if (crystalResponse == null) {
          // 結晶データが存在しない場合は初期データを作成
          print('結晶データが存在しないため、初期化します');
          await supabase.from('crystals').insert({
            'user_id': userId,
            'blue_crystals': 10,  // 初期ボーナスとして10個付与
            'green_crystals': 0,
            'gold_crystals': 0,
            'rainbow_crystals': 0,
            'created_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          });
          
          // 再取得
          crystalResponse = await supabase
              .from('crystals')
              .select()
              .eq('user_id', userId)
              .maybeSingle();
        }
        
        if (crystalResponse != null) {
          setState(() {
            _userCrystals = Crystal.fromJson(crystalResponse as Map<String, dynamic>);
          });
          print('結晶データ: 青=${_userCrystals?.blueCrystals}, 緑=${_userCrystals?.greenCrystals}');
        }
      } catch (e) {
        print('結晶情報取得エラー: $e');
      }

    } catch (e) {
      print('データ読み込みエラー: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Widget _buildStatusCard() {
    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [Colors.blue[700]!, Colors.blue[500]!],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // キャラクター表示
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CharacterDetailScreen(),
                      ),
                    );
                  },
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: _mainCharacter != null
                          ? _getRarityColor(_mainCharacter!.rarity).withOpacity(0.2)
                          : Colors.grey.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _mainCharacter != null
                            ? _getRarityColor(_mainCharacter!.rarity)
                            : Colors.grey,
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: _mainCharacter != null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _mainCharacter!.name.substring(0, 1),
                                  style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: _getRarityColor(_mainCharacter!.rarity),
                                  ),
                                ),
                                Text(
                                  'Lv.${_mainCharacter!.level}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            )
                          : const Icon(
                              Icons.person,
                              size: 40,
                              color: Colors.white54,
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            _currentUser?.username ?? 'ユーザー',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          if (_mainCharacter != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: _getRarityColor(_mainCharacter!.rarity).withOpacity(0.3),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _mainCharacter!.name,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.yellow, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            'Lv.${_currentUser?.level ?? 1}',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Icon(Icons.local_fire_department, color: Colors.orange, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '${_currentUser?.totalPoints ?? 0} pts',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              '結晶',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildCrystalBadge('💎', _userCrystals?.blueCrystals ?? 0, Colors.blue[300]!),
                _buildCrystalBadge('💚', _userCrystals?.greenCrystals ?? 0, Colors.green[300]!),
                _buildCrystalBadge('⭐', _userCrystals?.goldCrystals ?? 0, Colors.yellow[600]!),
                _buildCrystalBadge('🌈', _userCrystals?.rainbowCrystals ?? 0, Colors.purple[300]!),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCrystalBadge(String emoji, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 4),
          Text(
            count.toString(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayHabits() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // プレイヤーステータスウィジェット
        const PlayerStatusWidget(),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '今日の習慣',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${_todayHabits.length}件のタスク',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const HabitsListScreen(),
                    ),
                  ).then((_) => _loadUserData());
                },
                icon: const Icon(Icons.add),
                label: const Text('追加'),
              ),
            ],
          ),
        ),
        if (_todayHabits.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.task_alt, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    '習慣を追加して\n冒険を始めよう！',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ..._todayHabits.map((habit) => _buildHabitCardWithCompleteButton(habit)).toList(),
      ],
    );
  }

  // ★★★ ここが重要！完了ボタン付きの習慣カード ★★★
  Widget _buildHabitCardWithCompleteButton(Habit habit) {
    final isCompleted = _completedHabitIds.contains(habit.id);
    final streak = _habitStreaks[habit.id] ?? 0;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // アイコン
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: _getDifficultyColor(habit.difficulty).withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    habit.icon ?? '🎯',
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              
              // タイトルと報酬
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _getDifficultyColor(habit.difficulty).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _getDifficultyText(habit.difficulty),
                            style: TextStyle(
                              color: _getDifficultyColor(habit.difficulty),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '+${_getPointsForDifficulty(habit.difficulty)} pts',
                          style: TextStyle(
                            color: Colors.orange[700],
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text('💎+1', style: TextStyle(fontSize: 12)),
                        if (streak > 0) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getStreakColor(streak).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.local_fire_department,
                                  size: 12,
                                  color: _getStreakColor(streak),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '$streak日',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: _getStreakColor(streak),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              
              // ★★★ 完了ボタンとAI分析ボタン ★★★
              Column(
                children: [
                  SizedBox(
                    width: 80,
                    height: 40,
                    child: ElevatedButton(
                      onPressed: isCompleted ? null : () {
                        print('完了ボタンが押されました: ${habit.title}');
                        _completeHabit(habit);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isCompleted ? Colors.grey : Colors.green,
                        foregroundColor: Colors.white,
                        elevation: isCompleted ? 1 : 3,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: EdgeInsets.zero,
                      ),
                      child: Text(
                        isCompleted ? '完了済' : '完了',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // AI分析ボタン（小さめのアイコンボタン）
                  GestureDetector(
                    onTap: () {
                      _showAIAnalysis(habit, streak);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.purple.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.auto_awesome,
                            size: 14,
                            color: Colors.purple.shade300,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'AI分析',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.purple.shade300,
                            ),
                          ),
                        ],
                      ),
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

  Future<void> _completeHabit(Habit habit) async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) {
        print('ユーザーIDが見つかりません');
        return;
      }

      print('\n=== 習慣完了処理開始: ${habit.title} ===');
      
      // 既に今日完了しているかチェック
      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day);
      
      final existingLog = await supabase
          .from('habit_logs')
          .select()
          .eq('habit_id', habit.id)
          .eq('user_id', userId)
          .gte('completed_at', todayStart.toIso8601String())
          .maybeSingle();
      
      if (existingLog != null) {
        print('この習慣は今日既に完了しています');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('この習慣は今日既に完了しています'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // ポイント計算（ストリークボーナス付き）
      int basePoints = _getPointsForDifficulty(habit.difficulty);
      
      // BP計算と付与
      final isOnTime = true; // TODO: 実際の時刻判定を実装
      final currentStreak = _habitStreaks[habit.id] ?? 0;
      final bpGained = BPService.calculateBP(
        difficulty: habit.difficulty,
        isOnTime: isOnTime,
        streakDays: currentStreak,
      );
      
      // BP付与
      final bpService = BPService();
      await bpService.addBP(bpGained);
      print('BP獲得: +$bpGained');
      
      // ストリークボーナスを含めた完了処理
      final result = await StreakService.completeHabitWithStreak(
        habitId: habit.id,
        userId: userId,
        basePoints: basePoints,
      );
      
      if (!result['success']) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result['message']),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }
      
      final points = result['points'] as int;
      final newStreak = result['streak'] as int;
      final multiplier = result['multiplier'] as double;
      final streakRewards = result['rewards'] as Map<String, int>;
      
      print('獲得ポイント: $points (基本: $basePoints, 倍率: $multiplier)');
      print('ストリーク: $newStreak日連続');

      // ストリークボーナス処理はすでにStreakServiceで実行済み
      print('ストリークボーナス処理完了');

      // 結晶を獲得
      try {
        final crystalResponse = await supabase
            .from('crystals')
            .select()
            .eq('user_id', userId)
            .maybeSingle();
        
        if (crystalResponse != null) {
          // 既存の結晶データを更新
          final currentBlue = crystalResponse['blue_crystals'] ?? 0;
          await supabase
              .from('crystals')
              .update({
                'blue_crystals': currentBlue + 1,
                'updated_at': DateTime.now().toIso8601String(),
              })
              .eq('user_id', userId);
          print('結晶を更新: 青結晶 $currentBlue → ${currentBlue + 1}');
        } else {
          // 結晶データが存在しない場合は新規作成
          await supabase.from('crystals').insert({
            'user_id': userId,
            'blue_crystals': 1,
            'green_crystals': 0,
            'gold_crystals': 0,
            'rainbow_crystals': 0,
          });
          print('結晶データを新規作成: 青結晶 1個');
        }
      } catch (e) {
        print('結晶更新エラー: $e');
        // エラーの詳細を表示
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('結晶の更新に失敗しました: $e'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
      
      // 完了アニメーション表示（削除 - 後で統合した形で表示）
      
      // ユーザーの経験値とポイントを更新
      int oldLevel = 1;
      int newLevel = 1;
      
      print('\n=== ポイント更新処理開始 ===');
      print('追加ポイント: $points');
      
      try {
        // まず現在のデータを取得
        print('1. 現在のユーザーデータを取得中...');
        final beforeData = await supabase
            .from('users')
            .select('*')
            .eq('id', userId)
            .maybeSingle();
        
        if (beforeData == null) {
          print('  → ユーザーデータが存在しません。作成します。');
          
          // ユーザーデータを作成
          final insertResult = await supabase.from('users').insert({
            'id': userId,
            'username': supabase.auth.currentUser?.email?.split('@')[0] ?? 'user',
            'level': 1,
            'experience': points,
            'total_points': points,
            'current_stamina': 100,
            'max_stamina': 100,
          }).select();
          
          print('  → ユーザーデータ作成完了: $insertResult');
          newLevel = LevelCalculator.calculateLevel(points);
          
        } else {
          print('  → 現在のデータ:');
          print('     - 総ポイント: ${beforeData['total_points'] ?? 0}');
          print('     - 経験値: ${beforeData['experience'] ?? 0}');
          print('     - レベル: ${beforeData['level'] ?? 1}');
          
          // 新しい値を計算
          final currentExp = beforeData['experience'] ?? 0;
          final currentTotalPoints = beforeData['total_points'] ?? 0;
          oldLevel = beforeData['level'] ?? 1;
          
          final newExp = currentExp + points;
          final newTotalPoints = currentTotalPoints + points;
          newLevel = LevelCalculator.calculateLevel(newExp);
          
          print('\n2. 新しい値を計算:');
          print('   - 新しい総ポイント: $newTotalPoints (+$points)');
          print('   - 新しい経験値: $newExp (+$points)');
          print('   - 新しいレベル: $newLevel');
          
          // 更新を実行
          print('\n3. データベースを更新中...');
          
          // UPDATE文を直接実行
          final updateResult = await supabase
              .from('users')
              .update({
                'total_points': newTotalPoints,
                'experience': newExp,
                'level': newLevel,
                'updated_at': DateTime.now().toIso8601String(),
              })
              .eq('id', userId)
              .select();
          
          print('   → 更新結果: ${updateResult.toString()}');
          
          // 更新後のデータを確認
          print('\n4. 更新後のデータを確認:');
          final afterData = await supabase
              .from('users')
              .select('total_points, experience, level')
              .eq('id', userId)
              .single();
          
          print('   - 総ポイント: ${afterData['total_points']}');
          print('   - 経験値: ${afterData['experience']}');
          print('   - レベル: ${afterData['level']}');
          
          if (afterData['total_points'] == newTotalPoints) {
            print('   ✓ ポイント更新成功！');
          } else {
            print('   × ポイント更新失敗');
          }
        }
        
      } catch (e) {
        print('\nエラー発生: $e');
        print('エラータイプ: ${e.runtimeType}');
        
        // エラーをユーザーに通知
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('ポイント更新エラー: ${e.toString()}'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
      
      print('=== ポイント更新処理終了 ===\n');

      print('=== 習慣完了処理完了 ===\n');
      
      // モンスター攻撃システムに通知
      final isPerfect = newStreak >= 7; // 7日以上連続でパーフェクト
      await _monsterAttackService.onHabitCompleted(isPerfect: isPerfect);

      if (mounted) {
        HapticFeedback.mediumImpact();
        
        // レベルアップした場合、先にレベルアップアニメーションを表示
        final isLevelUp = newLevel > oldLevel;
        if (isLevelUp) {
          await showDialog(
            context: context,
            barrierDismissible: false,
            barrierColor: Colors.transparent,
            builder: (context) => LevelUpAnimation(
              newLevel: newLevel,
              onComplete: () {
                Navigator.of(context).pop();
              },
            ),
          );
          
          // アニメーション後に少し待機
          await Future.delayed(const Duration(milliseconds: 300));
        }
        
        // シールド獲得アニメーションを表示
        if (isPerfect) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🛡️ パーフェクト！+15シールド獲得'),
              backgroundColor: Colors.blue,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🛡️ +10シールド獲得'),
              backgroundColor: Colors.blue[700],
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          );
        }
        
        // 完了アニメーションを表示
        await showDialog(
          context: context,
          barrierDismissible: false,
          barrierColor: Colors.transparent,
          builder: (context) => HabitCompletionAnimation(
            habitName: habit.title,
            expGained: points,
            streakCount: newStreak,
            isPerfectTiming: multiplier > 1.2,
            comboCount: newStreak > 3 ? newStreak ~/ 3 : 0,
            onAnimationComplete: () {
              Navigator.of(context).pop();
              // アニメーション終了後に詳細ダイアログを表示
              Future.delayed(const Duration(milliseconds: 100), () {
                if (mounted) {
                  showDialog(
                    context: context,
                    barrierDismissible: true,
                    builder: (context) => _buildCompletionDialog(
                      habit: habit,
                      points: points,
                      newLevel: newLevel,
                      oldLevel: oldLevel,
                      streak: newStreak,
                      streakMultiplier: multiplier,
                      streakRewards: streakRewards,
                      bpGained: bpGained,
                    ),
                  );
                }
              });
            },
          ),
        );
        
        // ダイアログを閉じた後にデータをリロード
        await _loadUserData();
        await _loadCompletedHabits();
        await _loadStreaks();
      }
    } catch (e) {
      print('習慣完了エラー: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('エラーが発生しました'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildCompletionDialog({
    required Habit habit,
    required int points,
    required int newLevel,
    required int oldLevel,
    int? streak,
    double? streakMultiplier,
    Map<String, int>? streakRewards,
    int bpGained = 0,
  }) {
    final isLevelUp = newLevel > oldLevel;
    
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 完了アニメーション
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 60,
              ),
            ),
            const SizedBox(height: 20),
            
            Text(
              '習慣完了！',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.green[700],
              ),
            ),
            const SizedBox(height: 8),
            
            Text(
              habit.title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 20),
            
            // ストリーク情報
            if (streak != null && streak > 0) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: _getStreakColor(streak).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.local_fire_department,
                      color: _getStreakColor(streak),
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$streak日連続達成！',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _getStreakColor(streak),
                      ),
                    ),
                  ],
                ),
              ),
              if (streakMultiplier != null && streakMultiplier > 1.0) ...[
                const SizedBox(height: 8),
                Text(
                  'ストリークボーナス ×${streakMultiplier.toStringAsFixed(1)}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],
            
            // 獲得報酬
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Column(
                        children: [
                          const Text('⭐', style: TextStyle(fontSize: 32)),
                          Text(
                            '+$points',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                          const Text('ポイント', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                      Column(
                        children: [
                          const Text('💎', style: TextStyle(fontSize: 32)),
                          const Text(
                            '+1',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                          const Text('青結晶', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                      if (bpGained > 0)
                        Column(
                          children: [
                            const Text('⚡', style: TextStyle(fontSize: 32)),
                            Text(
                              '+$bpGained',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.yellow,
                              ),
                            ),
                            const Text('BP', style: TextStyle(fontSize: 12)),
                          ],
                        ),
                    ],
                  ),
                  if (streakRewards != null && streakRewards.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 8),
                    const Text(
                      'ストリークボーナス報酬！',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.purple,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      children: [
                        if (streakRewards['green_crystals'] != null)
                          _buildRewardChip('💚', streakRewards['green_crystals']!, '緑結晶'),
                        if (streakRewards['gold_crystals'] != null)
                          _buildRewardChip('⭐', streakRewards['gold_crystals']!, '金結晶'),
                        if (streakRewards['rainbow_crystals'] != null)
                          _buildRewardChip('🌈', streakRewards['rainbow_crystals']!, '虹結晶'),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            
            if (isLevelUp) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.star, color: Colors.amber, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'レベル$newLevelに到達！',
                    style: TextStyle(
                      color: Colors.amber[700],
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.star, color: Colors.amber, size: 20),
                ],
              ),
            ],
            
            const SizedBox(height: 24),
            
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text(
                  'OK',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  // AI分析表示用のメソッド
  void _showAIAnalysis(Habit habit, int streak) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.4,
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              '${habit.title}のAI分析',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: AIAnalysisButton(
                habitId: habit.id,
                habitData: {
                  'name': habit.title,
                  'completion_rate': _calculateCompletionRate(habit),
                  'current_streak': streak,
                  'frequency': habit.frequency,
                  'difficulty': habit.difficulty,
                  'category': habit.category ?? 'general',
                },
                onAnalysisComplete: () {
                  // 分析完了後の処理（必要に応じて）
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  // 習慣の完了率を計算
  int _calculateCompletionRate(Habit habit) {
    // 過去30日間の完了率を計算（簡易版）
    // 実際にはデータベースから取得する必要がある
    return 70; // 仮の値
  }
  
  Widget _buildRewardChip(String emoji, int count, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.purple.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 4),
          Text(
            '+$count',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.purple,
            ),
          ),
        ],
      ),
    );
  }
  
  Color _getStreakColor(int streak) {
    if (streak < 3) return Colors.grey;
    if (streak < 7) return Colors.orange;
    if (streak < 14) return Colors.red;
    if (streak < 30) return Colors.purple;
    if (streak < 60) return Colors.blue;
    if (streak < 100) return Colors.green;
    return Colors.amber;
  }
  
  double _calculateExpProgress() {
    final totalExp = _currentUser?.experience ?? 0;
    final currentLevelExp = LevelCalculator.getCurrentLevelExp(totalExp);
    final requiredExp = LevelCalculator.getRequiredExp(_currentUser?.level ?? 1);
    
    if (requiredExp == 0) return 0.0;
    return (currentLevelExp / requiredExp).clamp(0.0, 1.0);
  }

  Widget _buildQuickActions() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'クイックアクション',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 2.0,
            children: [
              _buildActionButton(
                icon: Icons.casino,
                label: 'ガチャ',
                color: Colors.purple,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const MVPGachaScreen(),
                    ),
                  );
                },
              ),
              _buildActionButton(
                icon: Icons.person,
                label: 'キャラクター',
                color: Colors.blue,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CharacterScreen(),
                    ),
                  );
                },
              ),
              _buildActionButton(
                icon: Icons.backpack,
                label: 'インベントリ',
                color: Colors.orange,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const InventoryScreen(),
                    ),
                  );
                },
              ),
              _buildActionButton(
                icon: Icons.group,
                label: 'ギルド',
                color: Colors.green,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const GuildScreen(),
                    ),
                  );
                },
              ),
              _buildActionButton(
                icon: Icons.people,
                label: 'フレンド',
                color: Colors.pink,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const FriendsScreen(),
                    ),
                  );
                },
              ),
              _buildActionButton(
                icon: Icons.flash_on,
                label: 'レイドバトル',
                color: Colors.red,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RaidScreen(),
                    ),
                  );
                },
              ),
              _buildActionButton(
                icon: Icons.analytics,
                label: '分析',
                color: Colors.teal,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AnalyticsDashboardScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCharacterSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Column(
                children: [
                  Text(
                    _mainCharacter?.name ?? 'あなたの冒険者',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_mainCharacter != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // レアリティバッジ
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _getRarityColor(_mainCharacter!.rarity).withOpacity(0.3),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: _getRarityColor(_mainCharacter!.rarity),
                            ),
                          ),
                          child: Text(
                            _getRarityText(_mainCharacter!.rarity),
                            style: TextStyle(
                              fontSize: 10,
                              color: _getRarityColor(_mainCharacter!.rarity),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // レベル表示
                        Text(
                          'Lv.${_mainCharacter!.level}',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              // メインキャラクター表示（新しいRPGスタイル）
              GestureDetector(
                onTap: () {
                  // キャラクターコレクション画面へ遷移
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const CharacterCollectionScreen(),
                    ),
                  ).then((_) {
                    // 戻ってきたらキャラクター情報を再読み込み
                    _loadActiveCharacter();
                  });
                },
                child: Stack(
                  children: [
                    RPGPixelCharacter(
                      characterId: _mainCharacter?.characterId ?? 'char_001',
                      size: 150,
                      animate: true,
                    ),
                    // 変更可能を示すアイコン
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.9),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.blue.withOpacity(0.5),
                              blurRadius: 8,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.swap_horiz,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // レベルプログレスバー
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Lv.${_currentUser?.level ?? 1}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          'Lv.${((_currentUser?.level ?? 1) + 1)}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: LevelCalculator.getCurrentLevelExp(_currentUser?.experience ?? 0) / 
                             LevelCalculator.getRequiredExp(_currentUser?.level ?? 1),
                      backgroundColor: Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                      minHeight: 8,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'EXP: ${LevelCalculator.getCurrentLevelExp(_currentUser?.experience ?? 0)}/${LevelCalculator.getRequiredExp(_currentUser?.level ?? 1)}',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // ステータスバッジ
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildStatBadge(
                    Icons.local_fire_department,
                    '${_currentUser?.totalPoints ?? 0}',
                    '総ポイント',
                    Colors.orange,
                  ),
                  _buildStatBadge(
                    Icons.check_circle,
                    '${_completedHabitIds.length}',
                    '今日の完了',
                    Colors.green,
                  ),
                  _buildStatBadge(
                    Icons.trending_up,
                    '${_todayHabits.length}',
                    '総習慣数',
                    Colors.blue,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatBadge(IconData icon, String value, String label, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getDifficultyColor(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return Colors.green;
      case 'normal':
        return Colors.orange;
      case 'hard':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getDifficultyText(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return 'かんたん';
      case 'normal':
        return 'ふつう';
      case 'hard':
        return 'むずかしい';
      default:
        return '不明';
    }
  }

  int _getPointsForDifficulty(String difficulty) {
    switch (difficulty) {
      case 'easy':
        return 80;
      case 'normal':
        return 100;
      case 'hard':
        return 150;
      default:
        return 100;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text(
          'HabitRaid',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ProfileScreen()),
              );
            },
            tooltip: 'プロフィール',
          ),
          IconButton(
            icon: const Icon(Icons.chat),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ChatListScreen()),
              );
            },
            tooltip: 'チャット',
          ),
          IconButton(
            icon: const Icon(Icons.sports_esports),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const BattlePointsScreen(),
                ),
              );
            },
            tooltip: 'バトルポイント',
          ),
          IconButton(
            icon: const Icon(Icons.leaderboard),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const RankingScreen(),
                ),
              );
            },
            tooltip: 'ランキング',
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SettingsScreen(),
                ),
              );
            },
            tooltip: '設定',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadUserData,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStatusCard(),
                    _buildCharacterSection(),
                    _buildTodayHabits(),
                    _buildQuickActions(),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.blue[700],
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() => _selectedIndex = index);
          switch (index) {
            case 0:
              break; // ホーム（現在の画面）
            case 1:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HabitsListScreen()),
              ).then((_) => _loadUserData());
              break;
            case 2:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MVPGachaScreen()),
              );
              break;
            case 3:
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const RaidScreen()),
              );
              break;
            case 4:
              // プロフィール画面（後で実装）
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'ホーム',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.check_circle),
            label: '習慣',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.casino),
            label: 'ガチャ',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.flash_on),
            label: 'レイド',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'プロフィール',
          ),
        ],
      ),
    );
  }

  Color _getRarityColor(int rarity) {
    switch (rarity) {
      case 1:
        return Colors.grey;
      case 2:
        return Colors.green;
      case 3:
        return Colors.blue;
      case 4:
        return Colors.purple;
      case 5:
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  String _getRarityText(int rarity) {
    switch (rarity) {
      case 1:
        return 'N';
      case 2:
        return 'N';
      case 3:
        return 'R';
      case 4:
        return 'SR';
      case 5:
        return 'SSR';
      default:
        return 'R';
    }
  }
}