import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../battle_royale_game.dart';
import 'obstacle.dart';

class Bullet extends PositionComponent
    with HasGameReference<BattleRoyaleGame>, CollisionCallbacks {
  final String? id;

  Bullet({
    required Vector2 startPosition,
    required this.direction,
    this.id,
  }) : super(
          position: startPosition,
          size: Vector2.all(10),
          anchor: Anchor.center,
        );

  static const double speed = 500;
  static const double radius = 4;

  final Vector2 direction;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(CircleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    position += direction * speed * dt;

    final gameSize = game.size;
    if (id == null) {
      if (position.x < -radius ||
          position.x > gameSize.x + radius ||
          position.y < -radius ||
          position.y > gameSize.y + radius) {
        removeFromParent();
      }
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()..color = const Color(0xFFFFD54F),
    );
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    if (id != null) return; // Managed by server
    if (other is Obstacle) {
      removeFromParent();
    }
  }
}
