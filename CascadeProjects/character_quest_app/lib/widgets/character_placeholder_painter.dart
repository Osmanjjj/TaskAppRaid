import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../models/item.dart';

class CharacterPlaceholderPainter extends CustomPainter {
  final Item character;
  final Color backgroundColor;

  CharacterPlaceholderPainter({
    required this.character,
    this.backgroundColor = const Color(0xFFF0F0F0),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final centerX = size.width / 2;
    final centerY = size.height / 2;

    // Background gradient based on rarity
    final bgGradient = RadialGradient(
      colors: [
        character.rarityColor.withOpacity(0.2),
        character.rarityColor.withOpacity(0.05),
      ],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    
    paint.shader = bgGradient;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
    paint.shader = null;

    // Draw character based on name/type
    if (character.name.contains('騎士')) {
      _drawKnight(canvas, paint, centerX, centerY, size);
    } else if (character.name.contains('魔法使い') || character.name.contains('魔導士')) {
      _drawMage(canvas, paint, centerX, centerY, size);
    } else if (character.name.contains('忍者')) {
      _drawNinja(canvas, paint, centerX, centerY, size);
    } else if (character.name.contains('天使')) {
      _drawAngel(canvas, paint, centerX, centerY, size);
    } else if (character.name.contains('魔王')) {
      _drawDemonLord(canvas, paint, centerX, centerY, size);
    } else if (character.name.contains('賢者')) {
      _drawSage(canvas, paint, centerX, centerY, size);
    } else if (character.name.contains('獣王')) {
      _drawBeastKing(canvas, paint, centerX, centerY, size);
    } else if (character.name.contains('守護者')) {
      _drawGuardian(canvas, paint, centerX, centerY, size);
    } else {
      _drawAdventurer(canvas, paint, centerX, centerY, size);
    }

    // Add rarity aura effect
    if (character.rarity == ItemRarity.epic || character.rarity == ItemRarity.legendary) {
      _drawAura(canvas, paint, centerX, centerY, size);
    }
  }

  void _drawKnight(Canvas canvas, Paint paint, double cx, double cy, Size size) {
    final bodyHeight = size.height * 0.4;
    final bodyWidth = size.width * 0.3;
    
    // Body (armor)
    paint.color = Colors.grey[700]!;
    final bodyPath = Path();
    bodyPath.moveTo(cx - bodyWidth/2, cy - bodyHeight/4);
    bodyPath.lineTo(cx + bodyWidth/2, cy - bodyHeight/4);
    bodyPath.lineTo(cx + bodyWidth/2 * 0.8, cy + bodyHeight/2);
    bodyPath.lineTo(cx - bodyWidth/2 * 0.8, cy + bodyHeight/2);
    bodyPath.close();
    canvas.drawPath(bodyPath, paint);
    
    // Head
    paint.color = Color(int.parse(character.colorHex?.replaceFirst('#', '0xFF') ?? '0xFF808080'));
    canvas.drawCircle(Offset(cx, cy - bodyHeight/2), size.width * 0.15, paint);
    
    // Helmet
    paint.color = Colors.grey[600]!;
    final helmetPath = Path();
    helmetPath.addArc(
      Rect.fromCircle(center: Offset(cx, cy - bodyHeight/2), radius: size.width * 0.16),
      math.pi, math.pi,
    );
    canvas.drawPath(helmetPath, paint);
    
    // Sword
    paint.color = Colors.blueGrey;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx + bodyWidth/2 + size.width * 0.05, cy),
        width: size.width * 0.04,
        height: bodyHeight * 0.8,
      ),
      paint,
    );
  }

  void _drawMage(Canvas canvas, Paint paint, double cx, double cy, Size size) {
    final bodyHeight = size.height * 0.4;
    final bodyWidth = size.width * 0.35;
    
    // Robe
    paint.color = Color(int.parse(character.colorHex?.replaceFirst('#', '0xFF') ?? '0xFF9370DB'));
    final robePath = Path();
    robePath.moveTo(cx - bodyWidth/3, cy - bodyHeight/3);
    robePath.lineTo(cx + bodyWidth/3, cy - bodyHeight/3);
    robePath.lineTo(cx + bodyWidth/2, cy + bodyHeight/2);
    robePath.lineTo(cx - bodyWidth/2, cy + bodyHeight/2);
    robePath.close();
    canvas.drawPath(robePath, paint);
    
    // Head
    paint.color = const Color(0xFFFFDAB9); // Peach color
    canvas.drawCircle(Offset(cx, cy - bodyHeight/2), size.width * 0.12, paint);
    
    // Hat
    paint.color = Color(int.parse(character.colorHex?.replaceFirst('#', '0xFF') ?? '0xFF9370DB'));
    final hatPath = Path();
    hatPath.moveTo(cx - size.width * 0.12, cy - bodyHeight/2);
    hatPath.lineTo(cx, cy - bodyHeight/2 - size.width * 0.2);
    hatPath.lineTo(cx + size.width * 0.12, cy - bodyHeight/2);
    hatPath.close();
    canvas.drawPath(hatPath, paint);
    
    // Staff
    paint.color = Colors.brown[600]!;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx - bodyWidth/2 - size.width * 0.05, cy),
        width: size.width * 0.03,
        height: bodyHeight * 1.2,
      ),
      paint,
    );
    
    // Crystal on staff
    paint.color = character.rarityColor;
    canvas.drawCircle(
      Offset(cx - bodyWidth/2 - size.width * 0.05, cy - bodyHeight * 0.6),
      size.width * 0.05,
      paint,
    );
  }

  void _drawNinja(Canvas canvas, Paint paint, double cx, double cy, Size size) {
    final bodyHeight = size.height * 0.35;
    final bodyWidth = size.width * 0.25;
    
    // Body (black outfit)
    paint.color = Colors.grey[900]!;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: bodyWidth,
        height: bodyHeight,
      ),
      paint,
    );
    
    // Head with mask
    paint.color = Colors.grey[800]!;
    canvas.drawCircle(Offset(cx, cy - bodyHeight/2), size.width * 0.12, paint);
    
    // Eyes
    paint.color = Colors.white;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, cy - bodyHeight/2),
        width: size.width * 0.15,
        height: size.width * 0.03,
      ),
      paint,
    );
    
    // Shuriken
    final shurikenX = cx + bodyWidth/2 + size.width * 0.1;
    final shurikenY = cy - bodyHeight/4;
    paint.color = Colors.grey[600]!;
    for (int i = 0; i < 4; i++) {
      canvas.save();
      canvas.translate(shurikenX, shurikenY);
      canvas.rotate(i * math.pi / 2);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: size.width * 0.08, height: size.width * 0.02),
        paint,
      );
      canvas.restore();
    }
  }

  void _drawAngel(Canvas canvas, Paint paint, double cx, double cy, Size size) {
    final bodyHeight = size.height * 0.35;
    final bodyWidth = size.width * 0.3;
    
    // Wings
    paint.color = Colors.white.withOpacity(0.9);
    final wingPath = Path();
    // Left wing
    wingPath.moveTo(cx - bodyWidth/2, cy - bodyHeight/4);
    wingPath.quadraticBezierTo(
      cx - bodyWidth * 1.2, cy - bodyHeight/2,
      cx - bodyWidth * 1.5, cy,
    );
    wingPath.quadraticBezierTo(
      cx - bodyWidth * 1.2, cy + bodyHeight/4,
      cx - bodyWidth/2, cy,
    );
    // Right wing
    wingPath.moveTo(cx + bodyWidth/2, cy - bodyHeight/4);
    wingPath.quadraticBezierTo(
      cx + bodyWidth * 1.2, cy - bodyHeight/2,
      cx + bodyWidth * 1.5, cy,
    );
    wingPath.quadraticBezierTo(
      cx + bodyWidth * 1.2, cy + bodyHeight/4,
      cx + bodyWidth/2, cy,
    );
    canvas.drawPath(wingPath, paint);
    
    // Body (white robe)
    paint.color = Colors.white;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: bodyWidth,
        height: bodyHeight,
      ),
      paint,
    );
    
    // Head
    paint.color = const Color(0xFFFFDAB9); // Peach color
    canvas.drawCircle(Offset(cx, cy - bodyHeight/2), size.width * 0.12, paint);
    
    // Halo
    paint.color = Colors.yellow[700]!;
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 3;
    canvas.drawCircle(
      Offset(cx, cy - bodyHeight/2 - size.width * 0.15),
      size.width * 0.08,
      paint,
    );
    paint.style = PaintingStyle.fill;
  }

  void _drawDemonLord(Canvas canvas, Paint paint, double cx, double cy, Size size) {
    final bodyHeight = size.height * 0.4;
    final bodyWidth = size.width * 0.35;
    
    // Dark armor
    paint.color = Colors.black87;
    final armorPath = Path();
    armorPath.moveTo(cx - bodyWidth/2, cy - bodyHeight/3);
    armorPath.lineTo(cx + bodyWidth/2, cy - bodyHeight/3);
    armorPath.lineTo(cx + bodyWidth/2 * 1.1, cy + bodyHeight/2);
    armorPath.lineTo(cx - bodyWidth/2 * 1.1, cy + bodyHeight/2);
    armorPath.close();
    canvas.drawPath(armorPath, paint);
    
    // Head
    paint.color = Colors.red[900]!;
    canvas.drawCircle(Offset(cx, cy - bodyHeight/2), size.width * 0.13, paint);
    
    // Horns
    paint.color = Colors.red[700]!;
    final leftHorn = Path();
    leftHorn.moveTo(cx - size.width * 0.08, cy - bodyHeight/2);
    leftHorn.lineTo(cx - size.width * 0.12, cy - bodyHeight/2 - size.width * 0.15);
    leftHorn.lineTo(cx - size.width * 0.05, cy - bodyHeight/2 - size.width * 0.05);
    leftHorn.close();
    canvas.drawPath(leftHorn, paint);
    
    final rightHorn = Path();
    rightHorn.moveTo(cx + size.width * 0.08, cy - bodyHeight/2);
    rightHorn.lineTo(cx + size.width * 0.12, cy - bodyHeight/2 - size.width * 0.15);
    rightHorn.lineTo(cx + size.width * 0.05, cy - bodyHeight/2 - size.width * 0.05);
    rightHorn.close();
    canvas.drawPath(rightHorn, paint);
    
    // Flaming eyes
    paint.color = Colors.orange;
    canvas.drawCircle(Offset(cx - size.width * 0.04, cy - bodyHeight/2), 3, paint);
    canvas.drawCircle(Offset(cx + size.width * 0.04, cy - bodyHeight/2), 3, paint);
  }

  void _drawSage(Canvas canvas, Paint paint, double cx, double cy, Size size) {
    final bodyHeight = size.height * 0.4;
    final bodyWidth = size.width * 0.3;
    
    // Long robe
    paint.color = Color(int.parse(character.colorHex?.replaceFirst('#', '0xFF') ?? '0xFFFFD700'));
    final robePath = Path();
    robePath.moveTo(cx - bodyWidth/2, cy - bodyHeight/3);
    robePath.lineTo(cx + bodyWidth/2, cy - bodyHeight/3);
    robePath.lineTo(cx + bodyWidth/2 * 0.7, cy + bodyHeight/2 * 1.2);
    robePath.lineTo(cx - bodyWidth/2 * 0.7, cy + bodyHeight/2 * 1.2);
    robePath.close();
    canvas.drawPath(robePath, paint);
    
    // Head
    paint.color = const Color(0xFFFFDAB9); // Peach color
    canvas.drawCircle(Offset(cx, cy - bodyHeight/2), size.width * 0.11, paint);
    
    // Beard
    paint.color = Colors.grey[300]!;
    final beardPath = Path();
    beardPath.moveTo(cx - size.width * 0.06, cy - bodyHeight/2 + size.width * 0.05);
    beardPath.quadraticBezierTo(
      cx, cy - bodyHeight/2 + size.width * 0.15,
      cx + size.width * 0.06, cy - bodyHeight/2 + size.width * 0.05,
    );
    canvas.drawPath(beardPath, paint);
    
    // Book
    paint.color = Colors.brown[700]!;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx - bodyWidth/3, cy + bodyHeight/4),
        width: size.width * 0.12,
        height: size.width * 0.08,
      ),
      paint,
    );
  }

  void _drawBeastKing(Canvas canvas, Paint paint, double cx, double cy, Size size) {
    final bodyHeight = size.height * 0.4;
    final bodyWidth = size.width * 0.35;
    
    // Muscular body
    paint.color = Color(int.parse(character.colorHex?.replaceFirst('#', '0xFF') ?? '0xFFFF8C00'));
    final bodyPath = Path();
    bodyPath.moveTo(cx - bodyWidth/2 * 1.2, cy - bodyHeight/3);
    bodyPath.lineTo(cx + bodyWidth/2 * 1.2, cy - bodyHeight/3);
    bodyPath.lineTo(cx + bodyWidth/2, cy + bodyHeight/2);
    bodyPath.lineTo(cx - bodyWidth/2, cy + bodyHeight/2);
    bodyPath.close();
    canvas.drawPath(bodyPath, paint);
    
    // Lion head
    paint.color = Colors.orange[700]!;
    canvas.drawCircle(Offset(cx, cy - bodyHeight/2), size.width * 0.14, paint);
    
    // Mane
    paint.color = Colors.orange[800]!;
    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final x = cx + math.cos(angle) * size.width * 0.18;
      final y = cy - bodyHeight/2 + math.sin(angle) * size.width * 0.18;
      canvas.drawCircle(Offset(x, y), size.width * 0.06, paint);
    }
    
    // Claws
    paint.color = Colors.grey[300]!;
    canvas.drawPath(_createClawPath(cx - bodyWidth/2, cy + bodyHeight/3, size.width * 0.03), paint);
    canvas.drawPath(_createClawPath(cx + bodyWidth/2, cy + bodyHeight/3, size.width * 0.03), paint);
  }

  void _drawGuardian(Canvas canvas, Paint paint, double cx, double cy, Size size) {
    final bodyHeight = size.height * 0.4;
    final bodyWidth = size.width * 0.35;
    
    // Ethereal body
    final gradient = RadialGradient(
      colors: [
        character.rarityColor.withOpacity(0.8),
        character.rarityColor.withOpacity(0.3),
      ],
    ).createShader(
      Rect.fromCenter(center: Offset(cx, cy), width: bodyWidth, height: bodyHeight),
    );
    
    paint.shader = gradient;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: bodyWidth,
        height: bodyHeight,
      ),
      paint,
    );
    paint.shader = null;
    
    // Head
    paint.color = character.rarityColor;
    canvas.drawCircle(Offset(cx, cy - bodyHeight/2), size.width * 0.12, paint);
    
    // Time symbols
    paint.color = Colors.white;
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 2;
    canvas.drawCircle(Offset(cx, cy), size.width * 0.2, paint);
    
    // Clock hands
    paint.style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: 2,
        height: size.width * 0.15,
      ),
      paint,
    );
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(math.pi / 3);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset.zero,
        width: 2,
        height: size.width * 0.1,
      ),
      paint,
    );
    canvas.restore();
  }

  void _drawAdventurer(Canvas canvas, Paint paint, double cx, double cy, Size size) {
    final bodyHeight = size.height * 0.35;
    final bodyWidth = size.width * 0.3;
    
    // Simple tunic
    paint.color = Color(int.parse(character.colorHex?.replaceFirst('#', '0xFF') ?? '0xFFCD853F'));
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: bodyWidth,
        height: bodyHeight,
      ),
      paint,
    );
    
    // Head
    paint.color = const Color(0xFFFFDAB9); // Peach color
    canvas.drawCircle(Offset(cx, cy - bodyHeight/2), size.width * 0.12, paint);
    
    // Backpack
    paint.color = Colors.brown[600]!;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx + bodyWidth/2 * 0.8, cy),
        width: size.width * 0.08,
        height: bodyHeight * 0.6,
      ),
      paint,
    );
  }

  void _drawAura(Canvas canvas, Paint paint, double cx, double cy, Size size) {
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 3;
    paint.color = character.rarityColor.withOpacity(0.3);
    paint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    
    for (int i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(cx, cy),
        size.width * 0.4 + i * 10,
        paint,
      );
    }
    
    paint.maskFilter = null;
    paint.style = PaintingStyle.fill;
  }

  Path _createClawPath(double x, double y, double size) {
    final path = Path();
    path.moveTo(x - size, y);
    path.lineTo(x, y - size * 2);
    path.lineTo(x + size, y);
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

