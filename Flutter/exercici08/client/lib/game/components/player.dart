import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'bullet.dart';
import 'obstacle.dart';
import '../battle_royale_game.dart';

class Player extends PositionComponent
    with
        HasGameReference<BattleRoyaleGame>,
        KeyboardHandler,
        CollisionCallbacks {
  Player() : super(size: Vector2(40, 40), anchor: Anchor.center);

  static const double moveSpeed = 250;
  static const double shootCooldown = 0.2;
  static const double barrelLength = 28;

  final Vector2 _velocity = Vector2.zero();
  final Vector2 _lastPosition = Vector2.zero();
  double _cooldownTimer = 0;
  bool _isSpaceHeld = false;

  // Health system
  double health = 100.0;
  double maxHealth = 100.0;
  late final healthNotifier = ValueNotifier<double>(health);

  // ─── Animation state ───────────────────────────────────────────────────────

  // Squash & stretch on movement
  // scaleX / scaleY deformation factors applied during render.
  double _renderScaleX = 1.0;
  double _renderScaleY = 1.0;

  // Hit flash: a red overlay fades out over _hitFlashDuration seconds.
  static const double _hitFlashDuration = 0.25;
  double _hitFlashTimer = 0.0; // > 0 while flashing

  // Hit shake: small random offset applied to the canvas for _shakeDuration s.
  static const double _shakeDuration = 0.3;
  static const double _shakeAmplitude = 5.0;
  double _shakeTimer = 0.0;
  final _rng = Random();
  double _shakeOffsetX = 0.0;
  double _shakeOffsetY = 0.0;

  // Death animation: collapses (scale → 0) and fades out over _deathDuration s.
  static const double _deathDuration = 0.6;
  double _deathTimer = 0.0; // counts UP from 0 once death starts
  bool _isDying = false;    // true while the death animation is running
  bool _isDead = false;     // true once the animation has finished

  // ──────────────────────────────────────────────────────────────────────────

  void heal(double amount) {
    if (game.multiplayer != null && game.multiplayer!.isConnected) return;
    health = (health + amount).clamp(0.0, maxHealth);
    healthNotifier.value = health;
  }

  void takeDamage(double amount) {
    if (game.multiplayer != null && game.multiplayer!.isConnected) return;
    final wasAlive = health > 0;
    health = (health - amount).clamp(0.0, maxHealth);
    healthNotifier.value = health;

    if (wasAlive) {
      _triggerHitAnimation();
      if (health <= 0) _triggerDeathAnimation();
    }
  }

  void updateHealthFromServer(double newHealth) {
    final wasAlive = health > 0;
    health = newHealth.clamp(0.0, maxHealth);
    healthNotifier.value = health;

    if (wasAlive && health < (healthNotifier.value)) {
      _triggerHitAnimation();
      if (health <= 0) _triggerDeathAnimation();
    }
  }

   // Called externally (e.g. from the server message handler) to play the hit
  // animation without changing health directly from this class.
  void triggerHitFeedback() => _triggerHitAnimation();

  void _triggerHitAnimation() {
    _hitFlashTimer = _hitFlashDuration;
    _shakeTimer = _shakeDuration;
  }

  void _triggerDeathAnimation() {
    if (_isDying || _isDead) return;
    _isDying = true;
    _deathTimer = 0.0;
  }


  @override
  Future<void> onLoad() async {
    await super.onLoad();
    position = game.size / 2;
    _lastPosition.setFrom(position);
    add(CircleHitbox());
  }

  @override
  void update(double dt) {
    // Once the death animation is done, freeze everything.
    if (_isDead) return;

    // While dying, only advance the death animation and skip gameplay.
    if (_isDying) {
      _deathTimer += dt;
      if (_deathTimer >= _deathDuration) {
        _isDying = false;
        _isDead = true;
      }
      return;
    }

    if (game.multiplayer != null && game.multiplayer!.isConnected && health <= 0) {
      _velocity.setZero();
      return;
    }

    _lastPosition.setFrom(position);
    super.update(dt);

    position += _velocity * moveSpeed * dt;

    final half = size / 2;
    position.x = position.x.clamp(half.x, game.size.x - half.x);
    position.y = position.y.clamp(half.y, game.size.y - half.y);

    if (_cooldownTimer > 0) {
      _cooldownTimer -= dt;
    }

    if (game.isMouseHeld || _isSpaceHeld) {
      shootToward(game.aimPosition);
    }

    // ── Movement squash & stretch ──────────────────────────────────────────
    // When moving, squash along the perpendicular axis and stretch along the
    // movement direction. The deformation lerps back to 1.0 when still.
    const double squashFactor = 0.1; // maximum deformation (0 = none, 1 = extreme)
    const double squashLerp   = 12.0; // how fast the shape snaps in/out

    if (_velocity.length2 > 0) {
      // Determine the movement angle to split into x/y deformation.
      final vx = _velocity.x;
      final vy = _velocity.y;
      // Stretch in the direction of motion, squash perpendicular.
      final targetSX = 1.0 + squashFactor * vy.abs() - squashFactor * vx.abs();
      final targetSY = 1.0 + squashFactor * vx.abs() - squashFactor * vy.abs();
      _renderScaleX += (targetSX - _renderScaleX) * squashLerp * dt;
      _renderScaleY += (targetSY - _renderScaleY) * squashLerp * dt;
    } else {
      _renderScaleX += (1.0 - _renderScaleX) * squashLerp * dt;
      _renderScaleY += (1.0 - _renderScaleY) * squashLerp * dt;
    }

    // ── Hit flash cooldown ─────────────────────────────────────────────────
    if (_hitFlashTimer > 0) {
      _hitFlashTimer = (_hitFlashTimer - dt).clamp(0.0, _hitFlashDuration);
    }

    // ── Shake offset ───────────────────────────────────────────────────────
    if (_shakeTimer > 0) {
      _shakeTimer = (_shakeTimer - dt).clamp(0.0, _shakeDuration);
      final progress = _shakeTimer / _shakeDuration; // 1→0 as shake ends
      final amp = _shakeAmplitude * progress;
      _shakeOffsetX = (_rng.nextDouble() * 2 - 1) * amp;
      _shakeOffsetY = (_rng.nextDouble() * 2 - 1) * amp;
    } else {
      _shakeOffsetX = 0;
      _shakeOffsetY = 0;
    }

    // Sync position & angle with server if connected
    if (game.multiplayer != null && game.multiplayer!.isConnected) {
      final aim = game.aimPosition - center;
      double angle = 0;
      if (aim.length2 > 0) {
        angle = atan2(aim.y, aim.x);
      }
      game.multiplayer!.sendMove(position.x, position.y, angle);
    }
  }

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    _velocity.setZero();

    if (keysPressed.contains(LogicalKeyboardKey.keyW) ||
        keysPressed.contains(LogicalKeyboardKey.arrowUp)) {
      _velocity.y -= 1;
    }
    if (keysPressed.contains(LogicalKeyboardKey.keyS) ||
        keysPressed.contains(LogicalKeyboardKey.arrowDown)) {
      _velocity.y += 1;
    }
    if (keysPressed.contains(LogicalKeyboardKey.keyA) ||
        keysPressed.contains(LogicalKeyboardKey.arrowLeft)) {
      _velocity.x -= 1;
    }
    if (keysPressed.contains(LogicalKeyboardKey.keyD) ||
        keysPressed.contains(LogicalKeyboardKey.arrowRight)) {
      _velocity.x += 1;
    }

    if (_velocity.length2 > 0) {
      _velocity.normalize();
    }

    _isSpaceHeld = keysPressed.contains(LogicalKeyboardKey.space);

    return true;
  }

  void shootToward(Vector2 target) {
    if (_cooldownTimer > 0) return;
    if (health <= 0) return; // Can't shoot if dead
    final direction = target - center;
    if (direction.length2 == 0) return;
    direction.normalize();
    _cooldownTimer = shootCooldown;

    if (game.multiplayer != null && game.multiplayer!.isConnected) {
      final startPos = position + direction * barrelLength;
      game.multiplayer!.sendShoot(startPos.x, startPos.y, direction.x, direction.y);
    } else {
      game.add(
        Bullet(
          startPosition: position + direction * barrelLength,
          direction: direction,
        ),
      );
    }
  }

  @override
  void render(Canvas canvas) {
    if (health <= 0) return;
    final center = Offset(size.x / 2, size.y / 2);
    final bodyPaint = Paint()..color = const Color(0xFF42A5F5);
    final outlinePaint = Paint()
      ..color = const Color(0xFF1565C0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawCircle(center, size.x / 2, bodyPaint);
    canvas.drawCircle(center, size.x / 2, outlinePaint);

    final aim = game.aimPosition - (position + size / 2);
    if (aim.length2 > 0) {
      aim.normalize();
      final barrelEnd = Offset(
        center.dx + aim.x * barrelLength,
        center.dy + aim.y * barrelLength,
      );
      canvas.drawLine(center, barrelEnd, outlinePaint..strokeWidth = 4);
    }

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

    // Filled portion (green or red/yellow depending on health percentage)
    final healthPercent = health / maxHealth;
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
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (other is Obstacle) {
      position.setFrom(_lastPosition);
    }
  }
}
