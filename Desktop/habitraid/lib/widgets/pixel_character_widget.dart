import 'package:flutter/material.dart';
import 'dart:math' as math;

class PixelCharacterWidget extends StatefulWidget {
  final int level;
  final double size;
  final bool showAnimation;
  
  const PixelCharacterWidget({
    super.key,
    required this.level,
    this.size = 200,
    this.showAnimation = true,
  });

  @override
  State<PixelCharacterWidget> createState() => _PixelCharacterWidgetState();
}

class _PixelCharacterWidgetState extends State<PixelCharacterWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _animation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
    
    if (widget.showAnimation) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getCharacterColor() {
    if (widget.level < 10) {
      return Colors.green; // 初心者
    } else if (widget.level < 30) {
      return Colors.blue; // 中級者
    } else if (widget.level < 50) {
      return Colors.purple; // 上級者
    } else if (widget.level < 100) {
      return Colors.orange; // エキスパート
    } else {
      return Colors.red; // マスター
    }
  }

  String _getCharacterTitle() {
    if (widget.level < 10) {
      return '見習い戦士';
    } else if (widget.level < 30) {
      return '鋼の戦士';
    } else if (widget.level < 50) {
      return '黄金の騎士';
    } else if (widget.level < 100) {
      return '聖剣の勇者';
    } else {
      return 'ドラゴンスレイヤー';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _getCharacterColor().withOpacity(0.1),
                _getCharacterColor().withOpacity(0.05),
              ],
            ),
            border: Border.all(
              color: _getCharacterColor().withOpacity(0.3),
              width: 2,
            ),
          ),
          child: AnimatedBuilder(
            animation: _animation,
            builder: (context, child) {
              return CustomPaint(
                painter: PixelCharacterPainter(
                  level: widget.level,
                  animationValue: widget.showAnimation ? _animation.value : 0.5,
                  characterColor: _getCharacterColor(),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _getCharacterTitle(),
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: _getCharacterColor(),
          ),
        ),
        Text(
          'Lv.${widget.level}',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}

class PixelCharacterPainter extends CustomPainter {
  final int level;
  final double animationValue;
  final Color characterColor;

  PixelCharacterPainter({
    required this.level,
    required this.animationValue,
    required this.characterColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pixelSize = size.width / 16; // 16x16のピクセルグリッド
    final paint = Paint()..style = PaintingStyle.fill;
    
    // 背景に薄いグリッドを描画（ドット絵感を強調）
    _drawPixelGrid(canvas, size, pixelSize);
    
    // キャラクターのピクセルデータ（レベルに応じて変化）
    final characterData = _getCharacterData();
    
    // アニメーション用のオフセット
    final bobOffset = math.sin(animationValue * math.pi * 2) * pixelSize * 0.3;
    
    for (int y = 0; y < characterData.length; y++) {
      for (int x = 0; x < characterData[y].length; x++) {
        if (characterData[y][x] > 0) {
          // ピクセルの色を決定
          Color pixelColor;
          Color? shadowColor;
          
          switch (characterData[y][x]) {
            case 1: // 体
              pixelColor = characterColor;
              shadowColor = characterColor.withOpacity(0.3);
              break;
            case 2: // 顔・肌
              pixelColor = const Color(0xFFFFDBCA);
              shadowColor = const Color(0xFFE8A888);
              break;
            case 3: // 装備・アクセサリー
              pixelColor = _getEquipmentColor();
              shadowColor = _getEquipmentColor().withOpacity(0.4);
              break;
            case 4: // 目
              pixelColor = Colors.black;
              shadowColor = null;
              break;
            case 5: // ハイライト
              pixelColor = Colors.white.withOpacity(0.9);
              shadowColor = null;
              break;
            case 6: // 髪
              pixelColor = const Color(0xFF4A3429);
              shadowColor = const Color(0xFF2D1F17);
              break;
            case 7: // 武器
              pixelColor = Colors.grey[400]!;
              shadowColor = Colors.grey[600];
              break;
            default:
              pixelColor = Colors.grey;
              shadowColor = null;
          }
          
          // 影を描画（立体感を出す）
          if (shadowColor != null && y < characterData.length - 1 && x < characterData[y].length - 1) {
            final shadowRect = Rect.fromLTWH(
              x * pixelSize + pixelSize * 0.1,
              y * pixelSize + bobOffset + pixelSize * 0.1,
              pixelSize - 1,
              pixelSize - 1,
            );
            paint.color = shadowColor;
            canvas.drawRect(shadowRect, paint);
          }
          
          // メインピクセルを描画
          final rect = Rect.fromLTWH(
            x * pixelSize,
            y * pixelSize + bobOffset,
            pixelSize - 1,
            pixelSize - 1,
          );
          
          paint.color = pixelColor;
          canvas.drawRect(rect, paint);
          
          // ピクセルの境界線を追加（ドット絵感を強調）
          final borderPaint = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.5
            ..color = pixelColor.withOpacity(0.3);
          canvas.drawRect(rect, borderPaint);
        }
      }
    }
    
    // レベルが高い場合はオーラエフェクトを追加
    if (level >= 50) {
      _drawAuraEffect(canvas, size);
    }
  }
  
  void _drawPixelGrid(Canvas canvas, Size size, double pixelSize) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.1
      ..color = Colors.grey.withOpacity(0.05);
    
    // 縦線
    for (int x = 0; x <= 16; x++) {
      canvas.drawLine(
        Offset(x * pixelSize, 0),
        Offset(x * pixelSize, size.height),
        paint,
      );
    }
    
    // 横線
    for (int y = 0; y <= 16; y++) {
      canvas.drawLine(
        Offset(0, y * pixelSize),
        Offset(size.width, y * pixelSize),
        paint,
      );
    }
  }

  List<List<int>> _getCharacterData() {
    // レベルに応じて異なるキャラクターデザインを返す
    if (level < 10) {
      // 初心者戦士 - 基本装備と剣
      return [
        [0,0,0,0,0,0,7,7,7,0,0,0,0,0,0,0],
        [0,0,0,0,0,0,7,7,7,0,0,0,0,0,0,0],
        [0,0,0,0,3,3,3,3,3,3,3,0,0,0,0,0],
        [0,0,0,3,3,3,3,3,3,3,3,3,0,0,0,0],
        [0,0,0,0,2,2,2,2,2,2,2,0,0,0,0,0],
        [0,0,0,0,2,4,2,2,2,4,2,0,0,0,0,0],
        [0,0,0,0,0,2,2,2,2,2,0,0,0,0,0,0],
        [0,0,0,3,3,3,3,3,3,3,3,3,0,7,0,0],
        [0,0,3,3,5,3,3,3,3,3,5,3,3,7,7,0],
        [0,0,3,3,3,3,3,3,3,3,3,3,3,7,7,0],
        [0,0,2,3,3,3,3,3,3,3,3,3,2,7,0,0],
        [0,0,0,0,3,3,3,3,3,3,3,0,0,0,0,0],
        [0,0,0,0,3,3,0,0,0,3,3,0,0,0,0,0],
        [0,0,0,0,3,3,0,0,0,3,3,0,0,0,0,0],
        [0,0,0,3,3,3,0,0,0,3,3,3,0,0,0,0],
        [0,0,0,3,3,3,0,0,0,3,3,3,0,0,0,0],
      ];
    } else if (level < 30) {
      // 中級戦士 - フルアーマーと大剣
      return [
        [0,0,0,0,0,3,3,3,3,3,0,0,7,0,0,0],
        [0,0,0,0,3,5,3,3,3,5,3,0,7,7,0,0],
        [0,0,0,3,3,3,3,3,3,3,3,3,7,5,7,0],
        [0,0,0,0,2,2,2,2,2,2,2,0,7,7,7,0],
        [0,0,0,2,2,4,2,2,2,4,2,2,7,7,7,0],
        [0,0,0,0,2,2,2,2,2,2,2,0,7,7,0,0],
        [0,0,3,3,3,3,3,3,3,3,3,3,3,0,0,0],
        [0,3,3,5,3,3,3,3,3,3,3,5,3,3,0,0],
        [0,3,3,3,3,3,3,3,3,3,3,3,3,3,0,0],
        [0,2,3,3,3,3,3,3,3,3,3,3,3,2,0,0],
        [0,0,3,3,3,3,3,3,3,3,3,3,3,0,0,0],
        [0,0,0,3,3,3,3,3,3,3,3,3,0,0,0,0],
        [0,0,0,3,3,3,0,0,0,3,3,3,0,0,0,0],
        [0,0,0,3,3,3,0,0,0,3,3,3,0,0,0,0],
        [0,0,3,3,3,3,0,0,0,3,3,3,3,0,0,0],
        [0,0,3,3,3,0,0,0,0,0,3,3,3,0,0,0],
      ];
    } else if (level < 50) {
      // 上級戦士 - プレートアーマーと炎の剣
      return [
        [0,0,0,0,3,5,3,3,3,5,3,0,1,7,0,0],
        [0,0,0,3,5,3,3,3,3,3,5,3,1,7,7,0],
        [0,0,3,3,3,3,3,3,3,3,3,3,3,7,1,7],
        [0,0,0,2,2,2,2,2,2,2,2,2,0,7,7,1],
        [0,0,2,2,4,1,2,2,2,1,4,2,2,7,7,0],
        [0,0,0,2,2,2,2,2,2,2,2,2,0,7,0,0],
        [0,3,3,3,5,3,3,3,3,3,5,3,3,3,0,0],
        [3,3,5,3,3,3,3,3,3,3,3,3,5,3,3,0],
        [3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,0],
        [2,3,3,3,3,3,3,3,3,3,3,3,3,3,2,0],
        [0,3,3,3,3,3,3,3,3,3,3,3,3,3,0,0],
        [0,0,3,3,3,3,3,3,3,3,3,3,3,0,0,0],
        [0,0,3,5,3,3,0,0,0,3,3,5,3,0,0,0],
        [0,0,3,3,3,3,0,0,0,3,3,3,3,0,0,0],
        [0,3,3,3,3,0,0,0,0,0,3,3,3,3,0,0],
        [0,3,5,3,0,0,0,0,0,0,0,3,5,3,0,0],
      ];
    } else {
      // 伝説の戦士 - ドラゴンアーマーと聖剣
      return [
        [0,0,0,1,1,1,1,1,1,1,1,1,0,5,0,0],
        [0,0,1,1,3,5,3,3,3,5,3,1,1,7,5,0],
        [0,1,1,3,5,1,3,3,3,1,5,3,1,5,7,5],
        [0,1,1,2,2,2,2,2,2,2,2,2,1,7,5,7],
        [0,1,2,4,5,1,2,2,2,1,5,4,2,5,7,5],
        [0,1,1,2,2,2,2,2,2,2,2,2,1,7,5,0],
        [1,1,3,5,1,3,3,3,3,3,1,5,3,1,1,0],
        [1,3,5,1,3,3,3,3,3,3,3,1,5,3,1,0],
        [1,3,1,3,3,3,3,3,3,3,3,3,1,3,1,0],
        [1,3,3,3,3,3,3,3,3,3,3,3,3,3,1,0],
        [0,1,3,3,3,3,3,3,3,3,3,3,3,1,0,0],
        [0,0,1,3,3,3,3,3,3,3,3,3,1,0,0,0],
        [0,0,1,5,3,1,0,0,0,1,3,5,1,0,0,0],
        [0,0,1,3,3,1,0,0,0,1,3,3,1,0,0,0],
        [0,1,3,5,1,0,0,0,0,0,1,5,3,1,0,0],
        [0,1,1,1,0,0,0,0,0,0,0,1,1,1,0,0],
      ];
    }
  }

  Color _getEquipmentColor() {
    if (level < 10) {
      return const Color(0xFF8B4513); // ブロンズ装備
    } else if (level < 30) {
      return const Color(0xFF708090); // 鉄装備
    } else if (level < 50) {
      return const Color(0xFFB8860B); // ゴールド装備
    } else if (level < 100) {
      return const Color(0xFF4B0082); // ミスリル装備
    } else {
      return const Color(0xFFFF4500); // ドラゴン装備
    }
  }

  void _drawAuraEffect(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    
    // オーラの色を決定
    if (level < 100) {
      paint.color = Colors.yellow.withOpacity(0.3);
    } else {
      paint.color = Colors.purple.withOpacity(0.4);
    }
    
    // オーラエフェクトを描画
    for (int i = 0; i < 3; i++) {
      final radius = (size.width / 2) + (i * 10) + (animationValue * 10);
      canvas.drawCircle(
        Offset(size.width / 2, size.height / 2),
        radius,
        paint..color = paint.color.withOpacity((0.3 - (i * 0.1)).clamp(0.0, 1.0)),
      );
    }
  }

  @override
  bool shouldRepaint(PixelCharacterPainter oldDelegate) {
    return oldDelegate.level != level ||
           oldDelegate.animationValue != animationValue;
  }
}

