import 'dart:ui';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

class Obstacle extends PositionComponent with CollisionCallbacks {
  Obstacle({
    required Vector2 position,
    required Vector2 size,
  }) : super(
          position: position,
          size: size,
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(RectangleHitbox());
  }

  @override
  void render(Canvas canvas) {
    final rect = Rect.fromLTWH(0, 0, size.x, size.y);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));

    // Outer shadow for premium visual depth
    final shadowPaint = Paint()
      ..color = const Color(0x4D000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawRRect(rrect.shift(const Offset(3, 5)), shadowPaint);

    // Stone body
    final bodyPaint = Paint()..color = const Color(0xFF607D8B); // Slate grey
    canvas.drawRRect(rrect, bodyPaint);

    // Stone highlights (top-left inner bevel)
    final highlightPaint = Paint()
      ..color = const Color(0x33FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRRect(rrect, highlightPaint);

    // Outline / Border
    final borderPaint = Paint()
      ..color = const Color(0xFF37474F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(rrect, borderPaint);

    // Rocky cracks/textures for visual fidelity
    final crackPaint = Paint()
      ..color = const Color(0xFF263238)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Draw some detailed rocky cracks inside the obstacle
    canvas.drawLine(
      Offset(size.x * 0.25, size.y * 0.2),
      Offset(size.x * 0.45, size.y * 0.5),
      crackPaint,
    );
    canvas.drawLine(
      Offset(size.x * 0.45, size.y * 0.5),
      Offset(size.x * 0.35, size.y * 0.75),
      crackPaint,
    );

    canvas.drawLine(
      Offset(size.x * 0.75, size.y * 0.3),
      Offset(size.x * 0.6, size.y * 0.55),
      crackPaint,
    );
    canvas.drawLine(
      Offset(size.x * 0.6, size.y * 0.55),
      Offset(size.x * 0.7, size.y * 0.8),
      crackPaint,
    );
  }
}
