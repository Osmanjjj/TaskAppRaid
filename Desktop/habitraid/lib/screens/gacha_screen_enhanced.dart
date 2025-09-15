import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'dart:async';
import '../main.dart';
import '../models/crystal.dart';
import '../services/gacha_service_fixed.dart' as gacha_service;
import '../theme/app_theme.dart';

class GachaScreenEnhanced extends StatefulWidget {
  const GachaScreenEnhanced({super.key});

  @override
  State<GachaScreenEnhanced> createState() => _GachaScreenEnhancedState();
}

class _GachaScreenEnhancedState extends State<GachaScreenEnhanced>
    with TickerProviderStateMixin {
  List<gacha_service.GachaPool> _gachaPools = [];
  gacha_service.GachaPool? _selectedPool;
  Crystal? _userCrystals;
  bool _isLoading = true;
  bool _isGachaInProgress = false;
  
  // アニメーションコントローラー
  late AnimationController _starController;
  late AnimationController _cardController;
  late AnimationController _glowController;
  late AnimationController _portalController;
  late AnimationController _resultController;
  
  // アニメーション
  late Animation<double> _starAnimation;
  late Animation<double> _cardAnimation;
  late Animation<double> _glowAnimation;
  late Animation<double> _portalAnimation;
  late Animation<double> _resultScale;
  late Animation<double> _resultRotation;
  
  // パーティクルエフェクト用
  final List<Particle> _particles = [];
  Timer? _particleTimer;
  
  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadData();
    // パーティクルエフェクトは最初のビルド後に開始
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startParticleEffect();
    });
  }
  
  void _initAnimations() {
    // 星のアニメーション
    _starController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat();
    
    _starAnimation = Tween<double>(
      begin: 0,
      end: 2 * math.pi,
    ).animate(_starController);
    
    // カードアニメーション
    _cardController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    _cardAnimation = CurvedAnimation(
      parent: _cardController,
      curve: Curves.elasticOut,
    );
    
    // 光のアニメーション
    _glowController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    
    _glowAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOut,
    ));
    
    // ポータルアニメーション
    _portalController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
    
    _portalAnimation = Tween<double>(
      begin: 0,
      end: 2 * math.pi,
    ).animate(_portalController);
    
    // 結果表示アニメーション
    _resultController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _resultScale = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _resultController,
      curve: Curves.elasticOut,
    ));
    
    _resultRotation = Tween<double>(
      begin: -math.pi,
      end: 0,
    ).animate(CurvedAnimation(
      parent: _resultController,
      curve: Curves.easeOutBack,
    ));
  }
  
  void _startParticleEffect() {
    _particleTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (mounted && context.mounted) {
        final size = MediaQuery.maybeOf(context)?.size;
        if (size != null) {
          setState(() {
            _particles.add(Particle(
              position: Offset(
                math.Random().nextDouble() * size.width,
                size.height,
              ),
              velocity: Offset(
                (math.Random().nextDouble() - 0.5) * 2,
                -math.Random().nextDouble() * 5 - 2,
              ),
              size: math.Random().nextDouble() * 3 + 2,
              color: Colors.purpleAccent.withOpacity(0.6),
            ));
            
            // 古いパーティクルを削除
            _particles.removeWhere((p) => p.position.dy < -50);
          });
        }
      }
    });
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
    
    // ガチャ演出開始
    await _playGachaAnimation();
    
    try {
      final result = isMulti
          ? await gacha_service.GachaService.performMultiGacha(_selectedPool!.id)
          : await gacha_service.GachaService.performSingleGacha(_selectedPool!.id);
      
      if (result != null && result.success) {
        await _showGachaResults(result.results);
        await _loadData(); // 結晶情報を更新
      } else {
        _showErrorDialog('エラー', 'ガチャの実行に失敗しました');
      }
    } catch (e) {
      print('ガチャエラー: $e');
      _showErrorDialog('エラー', e.toString());
    } finally {
      setState(() => _isGachaInProgress = false);
    }
  }
  
  Future<void> _playGachaAnimation() async {
    // 振動フィードバック
    HapticFeedback.mediumImpact();
    
    // ポータルエフェクト
    await showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black87,
      builder: (context) => _GachaPortalAnimation(
        portalAnimation: _portalAnimation,
        glowAnimation: _glowAnimation,
      ),
    );
  }
  
  Future<void> _showGachaResults(List<gacha_service.GachaResultItem> results) async {
    for (final result in results) {
      await showDialog(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black87,
        builder: (context) => _GachaResultDialog(
          result: result,
          resultScale: _resultScale,
          resultRotation: _resultRotation,
          onClose: () => Navigator.pop(context),
        ),
      );
      
      // 結果表示アニメーション
      _resultController.forward();
      await Future.delayed(const Duration(milliseconds: 300));
      _resultController.reset();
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
        backgroundColor: AppTheme.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Colors.red, width: 2),
        ),
        title: const Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red),
            SizedBox(width: 8),
            Text('結晶不足'),
          ],
        ),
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
        backgroundColor: AppTheme.cardBackground,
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
    _starController.dispose();
    _cardController.dispose();
    _glowController.dispose();
    _portalController.dispose();
    _resultController.dispose();
    _particleTimer?.cancel();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppTheme.gameBackground,
        body: const Center(
          child: CircularProgressIndicator(color: Colors.purpleAccent),
        ),
      );
    }
    
    return Scaffold(
      backgroundColor: AppTheme.gameBackground,
      appBar: AppBar(
        title: const Text(
          'ガチャ',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.purple[800],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          // 背景パーティクル
          ..._particles.map((particle) => _buildParticle(particle)),
          
          // メインコンテンツ
          Column(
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
        ],
      ),
    );
  }
  
  Widget _buildParticle(Particle particle) {
    particle.update();
    return Positioned(
      left: particle.position.dx,
      top: particle.position.dy,
      child: Container(
        width: particle.size,
        height: particle.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: particle.color,
          boxShadow: [
            BoxShadow(
              color: particle.color.withOpacity(0.5),
              blurRadius: particle.size * 2,
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildCrystalDisplay() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple[900]!, Colors.purple[700]!],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple[900]!.withOpacity(0.5),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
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
    return AnimatedBuilder(
      animation: _glowAnimation,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.black26,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withOpacity(_glowAnimation.value * 0.5),
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Text(
                emoji,
                style: TextStyle(
                  fontSize: 32,
                  shadows: [
                    Shadow(
                      color: Colors.white.withOpacity(_glowAnimation.value),
                      blurRadius: 10,
                    ),
                  ],
                ),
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
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.8),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildPoolSelector() {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _gachaPools.length,
        itemBuilder: (context, index) {
          final pool = _gachaPools[index];
          final isSelected = pool.id == _selectedPool?.id;
          
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              child: ChoiceChip(
                label: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      pool.name,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    Text(
                      '${pool.costEmoji} ${pool.singleCost}',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ],
                ),
                selected: isSelected,
                selectedColor: Colors.purple[400],
                backgroundColor: Colors.purple[800],
                labelStyle: const TextStyle(color: Colors.white),
                onSelected: (selected) {
                  if (selected) {
                    setState(() => _selectedPool = pool);
                    HapticFeedback.selectionClick();
                  }
                },
              ),
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildGachaBanner() {
    return AnimatedBuilder(
      animation: _starAnimation,
      builder: (context, child) {
        return Container(
          margin: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [
                Colors.purple[300]!.withOpacity(0.3),
                Colors.purple[900]!.withOpacity(0.8),
              ],
              radius: 1.5,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.purpleAccent,
              width: 3,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.purple[700]!.withOpacity(0.5),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // 回転する星
              ...List.generate(6, (index) {
                final angle = (2 * math.pi / 6) * index + _starAnimation.value;
                return Transform(
                  transform: Matrix4.identity()
                    ..translate(
                      100 * math.cos(angle),
                      100 * math.sin(angle),
                    ),
                  child: Icon(
                    Icons.star,
                    color: Colors.yellow[600]!.withOpacity(0.7),
                    size: 30,
                  ),
                );
              }),
              
              // センターコンテンツ
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '✨',
                    style: TextStyle(
                      fontSize: 80,
                      shadows: [
                        Shadow(
                          color: Colors.purpleAccent,
                          blurRadius: 30,
                        ),
                      ],
                    ),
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
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withOpacity(0.8),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildGachaButtons() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: _buildAnimatedButton(
              label: '単発ガチャ',
              cost: '${_selectedPool?.costEmoji ?? '💎'} ${_selectedPool?.singleCost ?? 5}',
              onPressed: _isGachaInProgress ? null : () => _performGacha(isMulti: false),
              color: Colors.blue,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildAnimatedButton(
              label: '10連ガチャ',
              cost: '${_selectedPool?.costEmoji ?? '💎'} ${_selectedPool?.multiCost ?? 45}',
              onPressed: _isGachaInProgress ? null : () => _performGacha(isMulti: true),
              color: Colors.purple,
              isSpecial: true,
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildAnimatedButton({
    required String label,
    required String cost,
    required VoidCallback? onPressed,
    required Color color,
    bool isSpecial = false,
  }) {
    return AnimatedBuilder(
      animation: _glowAnimation,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              if (isSpecial)
                BoxShadow(
                  color: color.withOpacity(_glowAnimation.value * 0.5),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
            ],
          ),
          child: ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: isSpecial ? Colors.yellow : Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            child: Column(
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  cost,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// パーティクルクラス
class Particle {
  Offset position;
  Offset velocity;
  double size;
  Color color;
  
  Particle({
    required this.position,
    required this.velocity,
    required this.size,
    required this.color,
  });
  
  void update() {
    position = position + velocity;
    velocity = Offset(velocity.dx * 0.98, velocity.dy + 0.1);
  }
}

// ガチャポータルアニメーション
class _GachaPortalAnimation extends StatefulWidget {
  final Animation<double> portalAnimation;
  final Animation<double> glowAnimation;
  
  const _GachaPortalAnimation({
    required this.portalAnimation,
    required this.glowAnimation,
  });
  
  @override
  State<_GachaPortalAnimation> createState() => _GachaPortalAnimationState();
}

class _GachaPortalAnimationState extends State<_GachaPortalAnimation> {
  @override
  void initState() {
    super.initState();
    // 2秒後に自動的に閉じる
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([widget.portalAnimation, widget.glowAnimation]),
      builder: (context, child) {
        return Center(
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Colors.purpleAccent.withOpacity(widget.glowAnimation.value),
                  Colors.deepPurple.withOpacity(0.8),
                  Colors.black.withOpacity(0.9),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.purpleAccent.withOpacity(widget.glowAnimation.value),
                  blurRadius: 50,
                  spreadRadius: 20,
                ),
              ],
            ),
            child: Transform.rotate(
              angle: widget.portalAnimation.value,
              child: CustomPaint(
                painter: PortalPainter(
                  rotation: widget.portalAnimation.value,
                  glow: widget.glowAnimation.value,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ポータル描画
class PortalPainter extends CustomPainter {
  final double rotation;
  final double glow;
  
  PortalPainter({required this.rotation, required this.glow});
  
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    
    // スパイラル描画
    final paint = Paint()
      ..color = Colors.white.withOpacity(glow * 0.5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    
    for (int i = 0; i < 6; i++) {
      final angle = (2 * math.pi / 6) * i + rotation;
      final path = Path();
      
      for (double t = 0; t < 2 * math.pi; t += 0.1) {
        final r = radius * (1 - t / (2 * math.pi)) * 0.8;
        final x = center.dx + r * math.cos(t + angle);
        final y = center.dy + r * math.sin(t + angle);
        
        if (t == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      
      canvas.drawPath(path, paint);
    }
  }
  
  @override
  bool shouldRepaint(PortalPainter oldDelegate) {
    return oldDelegate.rotation != rotation || oldDelegate.glow != glow;
  }
}

// ガチャ結果ダイアログ（強化版）
class _GachaResultDialog extends StatefulWidget {
  final gacha_service.GachaResultItem result;
  final Animation<double> resultScale;
  final Animation<double> resultRotation;
  final VoidCallback onClose;
  
  const _GachaResultDialog({
    required this.result,
    required this.resultScale,
    required this.resultRotation,
    required this.onClose,
  });
  
  @override
  State<_GachaResultDialog> createState() => _GachaResultDialogState();
}

class _GachaResultDialogState extends State<_GachaResultDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnimation;
  
  @override
  void initState() {
    super.initState();
    
    _shimmerController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
    
    _shimmerAnimation = Tween<double>(
      begin: -1,
      end: 2,
    ).animate(_shimmerController);
    
    // 振動フィードバック
    HapticFeedback.heavyImpact();
  }
  
  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final character = widget.result.character;
    final rarityColor = Color(character.rarityColor);
    
    return Dialog(
      backgroundColor: Colors.transparent,
      child: AnimatedBuilder(
        animation: Listenable.merge([widget.resultScale, widget.resultRotation]),
        builder: (context, child) {
          return Transform(
            transform: Matrix4.identity()
              ..scale(widget.resultScale.value)
              ..rotateY(widget.resultRotation.value),
            alignment: Alignment.center,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppTheme.cardBackground,
                    rarityColor.withOpacity(0.3),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: rarityColor,
                  width: 3,
                ),
                boxShadow: [
                  BoxShadow(
                    color: rarityColor.withOpacity(0.5),
                    blurRadius: 30,
                    spreadRadius: 10,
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
                        horizontal: 20,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Colors.red, Colors.orange],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withOpacity(0.5),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: const Text(
                        'NEW!',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  
                  const SizedBox(height: 16),
                  
                  // レアリティ星（アニメーション付き）
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      character.rarityStars,
                      (index) => TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: Duration(milliseconds: 200 + index * 100),
                        builder: (context, value, child) {
                          return Transform.scale(
                            scale: value,
                            child: Icon(
                              Icons.star,
                              color: rarityColor,
                              size: 28,
                              shadows: [
                                Shadow(
                                  color: rarityColor,
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // キャラクターアイコン（輝きエフェクト付き）
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      // 背景の輝き
                      Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              rarityColor.withOpacity(0.3),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      
                      // キャラクターアイコン
                      Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          color: rarityColor.withOpacity(0.2),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: rarityColor,
                            width: 3,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            character.elementEmoji,
                            style: const TextStyle(fontSize: 60),
                          ),
                        ),
                      ),
                      
                      // シマーエフェクト
                      AnimatedBuilder(
                        animation: _shimmerAnimation,
                        builder: (context, child) {
                          return Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment(-1 + _shimmerAnimation.value, -1),
                                end: Alignment(1 + _shimmerAnimation.value, 1),
                                colors: [
                                  Colors.transparent,
                                  Colors.white.withOpacity(0.3),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // キャラクター名
                  Text(
                    character.name,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      shadows: [
                        Shadow(
                          color: rarityColor,
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),
                  
                  // レアリティ
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    decoration: BoxDecoration(
                      color: rarityColor.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: rarityColor),
                    ),
                    child: Text(
                      character.rarity,
                      style: TextStyle(
                        fontSize: 16,
                        color: rarityColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // ステータス
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatItem('HP', character.baseHp, Colors.red),
                      _buildStatItem('ATK', character.baseAttack, Colors.orange),
                      _buildStatItem('DEF', character.baseDefense, Colors.blue),
                    ],
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // 閉じるボタン
                  ElevatedButton(
                    onPressed: widget.onClose,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: rarityColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 40,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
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
                ],
              ),
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildStatItem(String label, int value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withOpacity(0.7),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value.toString(),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}