import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import '../main.dart';
import '../models/crystal.dart';
import '../services/gacha_service_fixed.dart' as gacha_service;
import '../theme/app_theme.dart';

class GachaScreenSimple extends StatefulWidget {
  const GachaScreenSimple({super.key});

  @override
  State<GachaScreenSimple> createState() => _GachaScreenSimpleState();
}

class _GachaScreenSimpleState extends State<GachaScreenSimple>
    with SingleTickerProviderStateMixin {
  List<gacha_service.GachaPool> _gachaPools = [];
  gacha_service.GachaPool? _selectedPool;
  Crystal? _userCrystals;
  bool _isLoading = true;
  bool _isGachaInProgress = false;
  
  // シンプルなアニメーション
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotationAnimation;
  
  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadData();
  }
  
  void _initAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));
    
    _rotationAnimation = Tween<double>(
      begin: 0,
      end: 2 * math.pi,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }
  
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      // 認証確認
      final user = supabase.auth.currentUser;
      if (user == null) {
        await _autoLogin();
      }
      
      // ガチャプールを取得
      final pools = await gacha_service.GachaService.getGachaPools();
      
      // 結晶情報を取得
      final crystalResponse = await supabase
          .from('crystals')
          .select()
          .eq('user_id', supabase.auth.currentUser!.id)
          .maybeSingle();
      
      setState(() {
        _gachaPools = pools;
        if (pools.isNotEmpty) {
          _selectedPool = pools.first;
        }
        
        if (crystalResponse != null) {
          _userCrystals = Crystal.fromJson(crystalResponse);
        } else {
          // 初期結晶を作成
          _userCrystals = Crystal(
            id: '',
            userId: supabase.auth.currentUser!.id,
            blueCrystals: 100,
            greenCrystals: 10,
            goldCrystals: 5,
            rainbowCrystals: 1,
            updatedAt: DateTime.now(),
          );
        }
        
        _isLoading = false;
      });
    } catch (e) {
      print('データ読み込みエラー: $e');
      setState(() => _isLoading = false);
    }
  }
  
  Future<void> _autoLogin() async {
    try {
      await supabase.auth.signInWithPassword(
        email: 'test@example.com',
        password: 'testpassword123',
      );
    } catch (e) {
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      await supabase.auth.signUp(
        email: 'test_$timestamp@example.com',
        password: 'testpassword123',
      );
    }
  }
  
  Future<void> _performGacha({bool isMulti = false}) async {
    if (_selectedPool == null || _isGachaInProgress) return;
    
    // 結晶チェック
    final requiredCrystals = isMulti ? _selectedPool!.multiCost : _selectedPool!.singleCost;
    final costType = _selectedPool!.costType;
    
    if (!_hasEnoughCrystals(requiredCrystals, costType)) {
      _showInsufficientCrystalsDialog();
      return;
    }
    
    setState(() => _isGachaInProgress = true);
    HapticFeedback.mediumImpact();
    
    // シンプルなローディング表示
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: Colors.purple),
                SizedBox(height: 16),
                Text('ガチャを実行中...', style: TextStyle(fontSize: 16)),
              ],
            ),
          ),
        ),
      ),
    );
    
    try {
      // ガチャ実行
      await Future.delayed(const Duration(seconds: 1)); // 演出のための待機
      
      final result = isMulti
          ? await gacha_service.GachaService.performMultiGacha(_selectedPool!.id)
          : await gacha_service.GachaService.performSingleGacha(_selectedPool!.id);
      
      // ローディングダイアログを閉じる
      if (mounted) {
        Navigator.pop(context);
      }
      
      if (result != null && result.success) {
        await _showGachaResults(result.results);
        await _loadData(); // 結晶情報を更新
      } else {
        _showErrorDialog('エラー', 'ガチャの実行に失敗しました');
      }
    } catch (e) {
      // エラー時もダイアログを閉じる
      if (mounted) {
        Navigator.pop(context);
      }
      print('ガチャエラー: $e');
      _showErrorDialog('エラー', e.toString());
    } finally {
      setState(() => _isGachaInProgress = false);
    }
  }
  
  Future<void> _showGachaResults(List<gacha_service.GachaResultItem> results) async {
    for (final result in results) {
      _animationController.forward();
      
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => _GachaResultDialog(
          result: result,
          scaleAnimation: _scaleAnimation,
          rotationAnimation: _rotationAnimation,
          onClose: () {
            Navigator.pop(context);
            _animationController.reset();
          },
        ),
      );
    }
  }
  
  bool _hasEnoughCrystals(int required, String type) {
    if (_userCrystals == null) return false;
    
    switch (type) {
      case 'blue_crystal':
        return _userCrystals!.blueCrystals >= required;
      case 'rainbow_crystal':
        return _userCrystals!.rainbowCrystals >= required;
      default:
        return false;
    }
  }
  
  void _showInsufficientCrystalsDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('結晶不足'),
        content: const Text('結晶が不足しています。\n習慣を達成して結晶を集めましょう！'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  
  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  
  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.purple[50],
        appBar: AppBar(
          title: const Text('ガチャ'),
          backgroundColor: Colors.purple[700],
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    
    return Scaffold(
      backgroundColor: Colors.purple[50],
      appBar: AppBar(
        title: const Text('ガチャ'),
        backgroundColor: Colors.purple[700],
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // 結晶表示
          _buildCrystalDisplay(),
          
          // ガチャプール選択
          if (_gachaPools.isNotEmpty)
            _buildPoolSelector(),
          
          // ガチャバナー
          Expanded(
            child: _buildGachaBanner(),
          ),
          
          // ガチャボタン
          _buildGachaButtons(),
        ],
      ),
    );
  }
  
  Widget _buildCrystalDisplay() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple[700]!, Colors.purple[500]!],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildCrystalItem('💎', _userCrystals?.blueCrystals ?? 0, '青結晶'),
          _buildCrystalItem('🌈', _userCrystals?.rainbowCrystals ?? 0, '虹結晶'),
        ],
      ),
    );
  }
  
  Widget _buildCrystalItem(String emoji, int count, String label) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 32)),
        Text(
          count.toString(),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }
  
  Widget _buildPoolSelector() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _gachaPools.length,
        itemBuilder: (context, index) {
          final pool = _gachaPools[index];
          final isSelected = pool.id == _selectedPool?.id;
          
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(pool.name),
              selected: isSelected,
              selectedColor: Colors.purple[300],
              onSelected: (selected) {
                if (selected) {
                  setState(() => _selectedPool = pool);
                }
              },
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildGachaBanner() {
    return Container(
      margin: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.purple[300]!, Colors.purple[600]!],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '✨',
              style: TextStyle(fontSize: 80),
            ),
            const SizedBox(height: 20),
            Text(
              _selectedPool?.name ?? 'ガチャ',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            if (_selectedPool?.description != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _selectedPool!.description!,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildGachaButtons() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton(
              onPressed: _isGachaInProgress ? null : () => _performGacha(isMulti: false),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Column(
                children: [
                  const Text('単発ガチャ', style: TextStyle(fontSize: 16)),
                  Text(
                    '${_selectedPool?.costEmoji ?? '💎'} ${_selectedPool?.singleCost ?? 5}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
              onPressed: _isGachaInProgress ? null : () => _performGacha(isMulti: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Column(
                children: [
                  const Text('10連ガチャ', style: TextStyle(fontSize: 16)),
                  Text(
                    '${_selectedPool?.costEmoji ?? '💎'} ${_selectedPool?.multiCost ?? 45}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ガチャ結果ダイアログ
class _GachaResultDialog extends StatelessWidget {
  final gacha_service.GachaResultItem result;
  final Animation<double> scaleAnimation;
  final Animation<double> rotationAnimation;
  final VoidCallback onClose;
  
  const _GachaResultDialog({
    required this.result,
    required this.scaleAnimation,
    required this.rotationAnimation,
    required this.onClose,
  });
  
  @override
  Widget build(BuildContext context) {
    final character = result.character;
    
    return Dialog(
      backgroundColor: Colors.transparent,
      child: AnimatedBuilder(
        animation: scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: scaleAnimation.value,
            child: Transform.rotate(
              angle: rotationAnimation.value * (1 - scaleAnimation.value),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Color(character.rarityColor),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Color(character.rarityColor).withOpacity(0.5),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // NEW表示
                    if (result.isNew)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'NEW!',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    
                    const SizedBox(height: 10),
                    
                    // レアリティ星
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        character.rarityStars,
                        (index) => Icon(
                          Icons.star,
                          color: Color(character.rarityColor),
                          size: 24,
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 10),
                    
                    // キャラクターアイコン
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: Color(character.rarityColor).withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          character.elementEmoji,
                          style: const TextStyle(fontSize: 60),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // キャラクター名
                    Text(
                      character.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    
                    // レアリティ
                    Text(
                      character.rarity,
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(character.rarityColor),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    
                    const SizedBox(height: 10),
                    
                    // ステータス
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStat('HP', character.baseHp),
                        _buildStat('ATK', character.baseAttack),
                        _buildStat('DEF', character.baseDefense),
                      ],
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // 閉じるボタン
                    ElevatedButton(
                      onPressed: onClose,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(character.rarityColor),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildStat(String label, int value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        Text(
          value.toString(),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}