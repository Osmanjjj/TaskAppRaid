import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import '../main.dart';
import '../models/character.dart';
import '../models/crystal.dart';
import '../services/gacha_service_fixed.dart' as gacha_service;
import '../widgets/premium_gacha_animation.dart';
import '../theme/game_theme.dart';

class GachaScreen extends StatefulWidget {
  const GachaScreen({super.key});

  @override
  State<GachaScreen> createState() => _GachaScreenState();
}

class _GachaScreenState extends State<GachaScreen>
    with TickerProviderStateMixin {
  List<gacha_service.GachaPool> _gachaPools = [];
  gacha_service.GachaPool? _selectedPool;
  Crystal? _userCrystals;
  bool _isLoading = true;
  bool _isGachaInProgress = false;
  
  // アニメーション
  late AnimationController _cardFlipController;
  late AnimationController _glowController;
  late Animation<double> _cardFlipAnimation;
  late Animation<double> _glowAnimation;
  
  @override
  void initState() {
    super.initState();
    _initAnimations();
    _checkAuthAndLoadData();
  }
  
  Future<void> _checkAuthAndLoadData() async {
    // ログイン状態を確認
    final user = supabase.auth.currentUser;
    if (user == null) {
      print('ユーザーがログインしていません。テストユーザーで自動ログインを試みます。');
      _showDebugMessage('ログイン中...');
      
      try {
        // テスト用のユーザーでログイン
        await supabase.auth.signInWithPassword(
          email: 'test@example.com',
          password: 'testpassword123',
        );
        print('テストユーザーでログイン成功');
        _showDebugMessage('ログイン成功');
      } catch (e) {
        print('自動ログイン失敗: $e');
        
        // 新規ユーザーを作成
        try {
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          await supabase.auth.signUp(
            email: 'test_$timestamp@example.com',
            password: 'testpassword123',
          );
          print('新規テストユーザー作成成功');
          _showDebugMessage('新規ユーザー作成');
        } catch (signUpError) {
          print('新規ユーザー作成失敗: $signUpError');
          _showErrorDialog('ログインエラー', 'ログインに失敗しました\n$signUpError');
        }
      }
    } else {
      print('ユーザーログイン済み: ${user.email}');
    }
    
    // データを読み込み
    await _loadData();
  }
  
  void _initAnimations() {
    _cardFlipController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _glowController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
    
    _cardFlipAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _cardFlipController,
      curve: Curves.easeInOut,
    ));
    
    _glowAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOut,
    ));
  }
  
  Future<void> _loadData() async {
    try {
      setState(() => _isLoading = true);
      
      // ガチャプール取得
      List<gacha_service.GachaPool> pools = await gacha_service.GachaService.getGachaPools();
      
      // プールが取得できない場合はエラー
      if (pools.isEmpty) {
        print('警告: ガチャプールが空です。');
        _showErrorDialog('データエラー', 'ガチャプールが取得できませんでした。');
      }
      
      // ユーザーの結晶取得
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        print('結晶データ取得中: userId=$userId');
        var crystalData = await supabase
            .from('crystals')
            .select()
            .eq('user_id', userId)
            .maybeSingle();
        
        // 結晶データがない場合は作成
        if (crystalData == null) {
          print('結晶データが存在しないため作成します');
          try {
            await supabase.from('crystals').insert({
              'user_id': userId,
              'blue_crystals': 100,
              'rainbow_crystals': 10,
              'green_crystals': 0,
              'gold_crystals': 0,
            });
            
            // 再取得
            crystalData = await supabase
                .from('crystals')
                .select()
                .eq('user_id', userId)
                .maybeSingle();
          } catch (e) {
            print('結晶データ作成エラー: $e');
          }
        }
        
        if (crystalData != null) {
          _userCrystals = Crystal.fromJson(crystalData as Map<String, dynamic>);
          print('結晶データ: 青=${_userCrystals?.blueCrystals}, 虹=${_userCrystals?.rainbowCrystals}');
        }
      } else {
        print('警告: ユーザーIDがnull');
      }
      
      setState(() {
        _gachaPools = pools;
        if (pools.isNotEmpty) {
          _selectedPool = pools[0];
          print('選択されたプール: ${_selectedPool?.name} (ID: ${_selectedPool?.id})');
        } else {
          print('警告: ガチャプールが空です');
        }
        _isLoading = false;
      });
    } catch (e) {
      print('データ読み込みエラー: $e');
      print('エラー詳細: ${e.toString()}');
      
      // エラーが発生した場合
      setState(() {
        _gachaPools = [];
        _selectedPool = null;
        _isLoading = false;
      });
      _showErrorDialog('読み込みエラー', 'データの読み込みに失敗しました: $e');
    }
  }
  
  Future<void> _performSingleGacha() async {
    print('=== 単発ガチャ実行開始 ===');
    print('_selectedPool: $_selectedPool');
    print('_selectedPool?.id: ${_selectedPool?.id}');
    print('_selectedPool?.name: ${_selectedPool?.name}');
    print('_isGachaInProgress: $_isGachaInProgress');
    print('現在のユーザー: ${supabase.auth.currentUser?.email}');
    
    // デバッグ用アラート表示
    _showDebugMessage('ガチャ開始: ${_selectedPool?.name ?? "不明"}');
    
    // ログインチェック
    if (supabase.auth.currentUser == null) {
      print('エラー: ユーザーがログインしていません');
      _showErrorDialog('ログインエラー', 'ログインが必要です。アプリを再起動してください。');
      await _checkAuthAndLoadData();
      return;
    }
    
    if (_selectedPool == null) {
      print('エラー: ガチャプールが選択されていません');
      _showErrorDialog('エラー', 'ガチャプールが選択されていません');
      return;
    }
    
    if (_isGachaInProgress) {
      print('警告: すでにガチャ実行中です');
      _showDebugMessage('既にガチャ実行中です');
      return;
    }
    
    // 結晶チェック
    final requiredCrystals = _selectedPool!.singleCost;
    final costType = _selectedPool!.costType;
    
    if (!_hasEnoughCrystals(requiredCrystals, costType)) {
      _showInsufficientCrystalsDialog();
      return;
    }
    
    setState(() => _isGachaInProgress = true);
    
    try {
      print('ガチャサービス呼び出し前: poolId=${_selectedPool!.id}');
      _showDebugMessage('ガチャ実行中...');
      
      // poolIdを直接使用
      String poolId = _selectedPool!.id;
      print('使用するプールID: $poolId');
      
      // ガチャ実行
      final result = await gacha_service.GachaService.performSingleGacha(poolId);
      
      if (result != null && result.success) {
        _showDebugMessage('ガチャ成功！');
        await _showGachaResult(result.results);
        await _loadData(); // 結晶情報を更新
      } else {
        _showErrorDialog('エラー', 'ガチャ結果の取得に失敗しました');
      }
    } catch (e, stackTrace) {
      print('ガチャ実行エラー: $e');
      print('スタックトレース: $stackTrace');
      
      String errorMessage = 'エラーが発生しました';
      String detailedError = e.toString();
      final errorStr = e.toString();
      
      if (errorStr.contains('結晶が不足')) {
        errorMessage = '結晶が不足しています';
      } else if (errorStr.contains('ログイン')) {
        errorMessage = 'ログインが必要です';
      } else if (errorStr.contains('プール')) {
        errorMessage = 'ガチャプールエラー';
      } else if (errorStr.contains('null')) {
        errorMessage = 'データ取得エラー';
      } else {
        errorMessage = errorStr.replaceAll('Exception:', '').trim();
        if (errorMessage.length > 100) {
          errorMessage = errorMessage.substring(0, 100) + '...';
        }
      }
      
      // エラーダイアログを表示
      _showErrorDialog(
        'ガチャエラー',
        '$errorMessage\n\n詳細:\n$detailedError',
      );
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    } finally {
      setState(() => _isGachaInProgress = false);
    }
  }
  
  Future<void> _performMultiGacha() async {
    if (_selectedPool == null || _isGachaInProgress) return;
    
    // 結晶チェック
    final requiredCrystals = _selectedPool!.multiCost;
    final costType = _selectedPool!.costType;
    
    if (!_hasEnoughCrystals(requiredCrystals, costType)) {
      _showInsufficientCrystalsDialog();
      return;
    }
    
    setState(() => _isGachaInProgress = true);
    
    try {
      final result = await gacha_service.GachaService.performMultiGacha(_selectedPool!.id);
      
      if (result != null && result.success) {
        await _showGachaResult(result.results);
        await _loadData(); // 結晶情報を更新
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('エラー: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isGachaInProgress = false);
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
        title: const Text('結晶が不足しています'),
        content: const Text('習慣を達成して結晶を集めましょう！'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  
  Future<void> _showGachaResult(List<gacha_service.GachaResultItem> results) async {
    print('ガチャ結果表示: ${results.length}個のアイテム');
    
    if (results.isEmpty) {
      print('警告: ガチャ結果が空です');
      _showErrorDialog('エラー', 'ガチャ結果が取得できませんでした');
      return;
    }
    
    HapticFeedback.heavyImpact();
    
    for (final result in results) {
      print('アイテム表示: ${result.character.name} (${result.character.rarity})');
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => _GachaResultDialog(
          result: result,
          onClose: () => Navigator.pop(context),
        ),
      );
    }
  }
  
  void _showDebugMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('[DEBUG] $message'),
        backgroundColor: Colors.blue,
        duration: const Duration(seconds: 2),
      ),
    );
  }
  
  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(message),
        ),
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
    _cardFlipController.dispose();
    _glowController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('ガチャ'),
          backgroundColor: Colors.purple[700],
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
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
        Text(
          emoji,
          style: const TextStyle(fontSize: 32),
        ),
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
              onSelected: (selected) {
                if (selected) {
                  setState(() => _selectedPool = pool);
                }
              },
              selectedColor: Colors.purple,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.black,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildGachaBanner() {
    if (_selectedPool == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('ガチャプールがありません'),
            const SizedBox(height: 20),
            Text(
              'プール数: ${_gachaPools.length}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            if (_gachaPools.isNotEmpty)
              Text(
                'プール名: ${_gachaPools.map((p) => p.name).join(', ')}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _loadData,
              child: const Text('再読み込み'),
            ),
          ],
        ),
      );
    }
    
    return AnimatedBuilder(
      animation: _glowAnimation,
      builder: (context, child) {
        return Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.purple.withOpacity(_glowAnimation.value * 0.5),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(
              children: [
                // 背景
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.purple[300]!,
                        Colors.purple[600]!,
                      ],
                    ),
                  ),
                ),
                
                // コンテンツ
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // ガチャアイコン
                      Transform.rotate(
                        angle: math.sin(_glowAnimation.value * math.pi * 2) * 0.1,
                        child: Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.purple.withOpacity(0.5),
                                blurRadius: 20,
                                spreadRadius: 10,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.card_giftcard,
                            size: 80,
                            color: Colors.purple,
                          ),
                        ),
                      ),
                      
                      const SizedBox(height: 30),
                      
                      Text(
                        _selectedPool!.name,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      
                      if (_selectedPool!.description != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _selectedPool!.description!,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                      
                      const SizedBox(height: 20),
                      
                      // レート表示
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'SSR: 2% | SR: 8% | R: 30% | N: 60%',
                          style: TextStyle(
                            color: Colors.white,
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
        );
      },
    );
  }
  
  Widget _buildGachaButtons() {
    if (_selectedPool == null) return const SizedBox();
    
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // 単発ガチャ
          Expanded(
            child: ElevatedButton(
              onPressed: _isGachaInProgress ? null : _performSingleGacha,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple[600],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '単発ガチャ',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_selectedPool!.costEmoji} ${_selectedPool!.singleCost}',
                    style: const TextStyle(fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(width: 16),
          
          // 10連ガチャ
          Expanded(
            child: ElevatedButton(
              onPressed: _isGachaInProgress ? null : _performMultiGacha,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    '10連ガチャ',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_selectedPool!.costEmoji} ${_selectedPool!.multiCost}',
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          '10%OFF',
                          style: TextStyle(fontSize: 10),
                        ),
                      ),
                    ],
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

// ガチャ結果表示ダイアログ
class _GachaResultDialog extends StatefulWidget {
  final gacha_service.GachaResultItem result;
  final VoidCallback onClose;
  
  const _GachaResultDialog({
    required this.result,
    required this.onClose,
  });
  
  @override
  State<_GachaResultDialog> createState() => _GachaResultDialogState();
}

class _GachaResultDialogState extends State<_GachaResultDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotateAnimation;
  
  @override
  void initState() {
    super.initState();
    
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    ));
    
    _rotateAnimation = Tween<double>(
      begin: 0,
      end: math.pi * 2,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
    
    _controller.forward();
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final character = widget.result.character;
    
    return Dialog(
      backgroundColor: Colors.transparent,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Transform.rotate(
              angle: _rotateAnimation.value,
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
                    if (widget.result.isNew)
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
                    
                    // 説明
                    if (character.description != null)
                      Text(
                        character.description!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    
                    const SizedBox(height: 20),
                    
                    // ステータス
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStatItem('HP', character.baseHp),
                        _buildStatItem('攻撃', character.baseAttack),
                        _buildStatItem('防御', character.baseDefense),
                      ],
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // OKボタン
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: widget.onClose,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(character.rarityColor),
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
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildStatItem(String label, int value) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value.toString(),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}