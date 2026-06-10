import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../battle_royale_game.dart';

class RemotePlayer extends PositionComponent with HasGameReference<BattleRoyaleGame> {
  final String id;
  final String name;
  
  double health = 100.0;
  double maxHealth = 100.0;
  bool alive = true;
  
  final Vector2 targetPosition = Vector2.zero();
  double targetAngle = 0;
  static const double barrelLength = 28;

  late final TextPaint namePaint;

  RemotePlayer({
    required this.id,
    required this.name,
    required Vector2 startPosition,
  }) : super(
          position: startPosition,
          size: Vector2(40, 40),
          anchor: Anchor.center,
        ) {
    targetPosition.setFrom(startPosition);
    
    namePaint = TextPaint(
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.bold,
        shadows: [
          Shadow(
            color: Colors.black,
            offset: Offset(1, 1),
            blurRadius: 3,
          ),
        ],
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!alive) return;

    // Smoothly interpolate position and orientation
    position.lerp(targetPosition, 0.25);
    
    // Smooth angle interpolation
    double diff = targetAngle - angle;
    // Normalize difference to [-pi, pi] for shortest path rotation
    while (diff < -3.1415926535) {
      diff += 2 * 3.1415926535;
    }
    while (diff > 3.1415926535) {
      diff -= 2 * 3.1415926535;
    }
    angle += diff * 0.25;
  }

  @override
  void render(Canvas canvas) {
    if (!alive) return;

    final center = Offset(size.x / 2, size.y / 2);
    
    // Distinct enemy colors (Red/Crimson)
    final bodyPaint = Paint()..color = const Color(0xFFEF5350);
    final outlinePaint = Paint()
      ..color = const Color(0xFFC62828)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Draw body
    canvas.drawCircle(center, size.x / 2, bodyPaint);
    canvas.drawCircle(center, size.x / 2, outlinePaint);

    // Draw barrel/pointer
    final barrelEnd = Offset(
      center.dx + barrelLength,
      center.dy,
    );
    canvas.drawLine(center, barrelEnd, outlinePaint..strokeWidth = 4);

    // Render healthbar below player
    final hbWidth = size.x;
    const hbHeight = 5.0;
    final hbOffset = Offset(0, size.y + 6);

    // Background track (dark grey)
    final trackPaint = Paint()
      ..color = const Color(0x99000000)
      ..style = PaintingStyle.fill;
    final trackRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(hbOffset.dx, hbOffset.dy, hbWidth, hbHeight),
      const Radius.circular(2),
    );
    canvas.drawRRect(trackRect, trackPaint);

    // Filled portion
    final healthPercent = (health / maxHealth).clamp(0.0, 1.0);
    if (healthPercent > 0) {
      final fillPaint = Paint()
        ..color = healthPercent > 0.5
            ? const Color(0xFF4CAF50) // Green
            : (healthPercent > 0.25
                ? const Color(0xFFFFEB3B)
                : const Color(0xFFF44336)) // Yellow or Red
        ..style = PaintingStyle.fill;
      final fillRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
            hbOffset.dx, hbOffset.dy, hbWidth * healthPercent, hbHeight),
        const Radius.circular(2),
      );
      canvas.drawRRect(fillRect, fillPaint);
    }

    // Render name above player
    namePaint.render(
      canvas,
      name,
      Vector2(size.x / 2, -18),
      anchor: Anchor.center,
    );
  }
}
