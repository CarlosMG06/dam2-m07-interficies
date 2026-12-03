import 'dart:math';
import 'dart:ui';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'player.dart';

class HealthPickup extends PositionComponent with CollisionCallbacks {
  final String? id;

  HealthPickup({required Vector2 position, this.id})
      : super(
          position: position,
          size: Vector2(24, 24),
          anchor: Anchor.center,
        );

  double _animationTime = 0;
  static const double healAmount = 30;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(CircleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    _animationTime += dt;
    // Bobbing and scale animation for a dynamic, premium feel
    scale = Vector2.all(1.0 + 0.1 * sin(_animationTime * 4));
  }

  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));

    // Outer red glow
    final shadowPaint = Paint()
      ..color = const Color(0x66FF1744)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawRRect(rrect, shadowPaint);

    // Box body (white medical box style with clean border)
    final bodyPaint = Paint()..color = const Color(0xFFEEEEEE);
    canvas.drawRRect(rrect, bodyPaint);

    // Outline
    final outlinePaint = Paint()
      ..color = const Color(0xFFB0BEC5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(rrect, outlinePaint);

    // Red Cross
    final crossPaint = Paint()
      ..color = const Color(0xFFFF1744)
      ..style = PaintingStyle.fill;
    
    final cx = size.x / 2;
    final cy = size.y / 2;
    const thick = 4.0;
    const len = 12.0;

    // Horizontal bar
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx, cy), width: len, height: thick),
      crossPaint,
    );
    // Vertical bar
    canvas.drawRect(
      Rect.fromCenter(center: Offset(cx, cy), width: thick, height: len),
      crossPaint,
    );
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    // if (id != null) return; Managed by server
    if (other is Player) {
      if (other.health < other.maxHealth) {
        other.heal(healAmount);
        removeFromParent();
      }
    }
  }
}
