import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../battle_royale_game.dart';

class RemotePlayer_aaaa extends PositionComponent with HasGameReference<BattleRoyaleGame> {
  final String id;
  final String name;

  double health = 100.0;
  double maxHealth = 100.0;
  bool alive = true;

  final Vector2 targetPosition = Vector2.zero();
  double targetAngle = 0;
  static const double barrelLength = 28;

  late final TextPaint namePaint;

  // ─── Animation state ───────────────────────────────────────────────────────

  // Spawn: scale grows from 0 → 1 over _spawnDuration seconds with a slight
  // overshoot so it feels springy.
  static const double _spawnDuration = 0.35;
  double _spawnTimer = 0.0; // counts up from 0
  bool _isSpawning = true;

  // Hit flash + shake (same approach as Player).
  static const double _hitFlashDuration = 0.25;
  double _hitFlashTimer = 0.0;

  static const double _shakeDuration = 0.3;
  static const double _shakeAmplitude = 5.0;
  double _shakeTimer = 0.0;
  final _rng = Random();
  double _shakeOffsetX = 0.0;
  double _shakeOffsetY = 0.0;

  // Death: collapse scale to 0 and fade out.
  static const double _deathDuration = 0.55;
  double _deathTimer = 0.0;
  bool _isDying = false;
  bool _isDead = false;

  // ──────────────────────────────────────────────────────────────────────────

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

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Call whenever this player receives a hit (before updating health).
  void triggerHitFeedback() {
    if (!alive || _isDying || _isDead) return;
    _hitFlashTimer = _hitFlashDuration;
    _shakeTimer    = _shakeDuration;
  }

  /// Call when this player's health reaches 0.
  void triggerDeath() {
    if (_isDying || _isDead) return;
    alive = false;
    _isDying = true;
    _deathTimer = 0.0;
  }

  // ──────────────────────────────────────────────────────────────────────────

  @override
  void update(double dt) {
    // ── Death animation takes priority ────────────────────────────────────
    if (_isDying) {
      _deathTimer += dt;
      if (_deathTimer >= _deathDuration) {
        _isDying = false;
        _isDead = true;
      }
      return;
    }
    if (_isDead) return;

    super.update(dt);

    // ── Spawn scale-in ────────────────────────────────────────────────────
    if (_isSpawning) {
      _spawnTimer += dt;
      if (_spawnTimer >= _spawnDuration) _isSpawning = false;
    }

    // ── Hit flash cooldown ────────────────────────────────────────────────
    if (_hitFlashTimer > 0) {
      _hitFlashTimer = (_hitFlashTimer - dt).clamp(0.0, _hitFlashDuration);
    }

    // ── Shake offset ──────────────────────────────────────────────────────
    if (_shakeTimer > 0) {
      _shakeTimer = (_shakeTimer - dt).clamp(0.0, _shakeDuration);
      final progress = _shakeTimer / _shakeDuration;
      final amp = _shakeAmplitude * progress;
      _shakeOffsetX = (_rng.nextDouble() * 2 - 1) * amp;
      _shakeOffsetY = (_rng.nextDouble() * 2 - 1) * amp;
    } else {
      _shakeOffsetX = 0;
      _shakeOffsetY = 0;
    }

    if (!alive) return;

    // ── Smooth position / angle interpolation ─────────────────────────────
    position.lerp(targetPosition, 0.25);

    double diff = targetAngle - angle;
    while (diff < -pi) diff += 2 * pi;
    while (diff >  pi) diff -= 2 * pi;
    angle += diff * 0.25;
  }

  @override
  void render(Canvas canvas) {
    if (_isDead) return;

    canvas.save();

    // ── Shake translation ─────────────────────────────────────────────────
    canvas.translate(_shakeOffsetX, _shakeOffsetY);

    final cx = size.x / 2;
    final cy = size.y / 2;
    canvas.translate(cx, cy);

    // ── Spawn: elastic scale-in ───────────────────────────────────────────
    // Uses a spring-like formula: scale overshoots 1.0 slightly then settles.
    double renderScale = 1.0;
    double opacity     = 1.0;

    if (_isSpawning) {
      final t = (_spawnTimer / _spawnDuration).clamp(0.0, 1.0);
      // Elastic ease-out: small bounce at the end.
      renderScale = _elasticOut(t);
      opacity     = t.clamp(0.0, 1.0);
    }

    // ── Death: scale-down + fade ──────────────────────────────────────────
    if (_isDying) {
      final t = (_deathTimer / _deathDuration).clamp(0.0, 1.0);
      final eased = t * t; // ease-in
      renderScale = 1.0 - eased;
      opacity     = (1.0 - eased).clamp(0.0, 1.0);
    }

    canvas.scale(renderScale);
    canvas.translate(-size.x / 2, -size.y / 2);

    _renderBody(canvas, opacity: opacity);

    canvas.restore();
  }

  /// Elastic ease-out for the spawn pop effect.
  static double _elasticOut(double t) {
    if (t == 0 || t == 1) return t;
    const p = 0.4;
    return pow(2.0, -10.0 * t) * sin((t - p / 4) * (2 * pi) / p) + 1.0;
  }

  void _renderBody(Canvas canvas, {required double opacity}) {
    final center = Offset(size.x / 2, size.y / 2);
    final radius = size.x / 2;

    final bodyPaint = Paint()
      ..color = const Color(0xFFEF5350).withOpacity(opacity);
    final outlinePaint = Paint()
      ..color = const Color(0xFFC62828).withOpacity(opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Body circle
    canvas.drawCircle(center, radius, bodyPaint);
    canvas.drawCircle(center, radius, outlinePaint);

    // ── Hit flash overlay ─────────────────────────────────────────────────
    if (_hitFlashTimer > 0) {
      final flashAlpha = (_hitFlashTimer / _hitFlashDuration) * 0.65 * opacity;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = const Color(0xFFFFFFFF).withOpacity(flashAlpha)
          ..style = PaintingStyle.fill,
      );
    }

    // ── Barrel ────────────────────────────────────────────────────────────
    // The component itself is rotated by `angle`, so the barrel always points
    // along the local +X axis (no extra trigonometry needed here).
    canvas.drawLine(
      center,
      Offset(center.dx + barrelLength, center.dy),
      Paint()
        ..color = const Color(0xFFC62828).withOpacity(opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    // ── Health bar ────────────────────────────────────────────────────────
    if (_isDying) return; // skip health bar during death

    final hbWidth  = size.x;
    const hbHeight = 5.0;
    final hbOffset = Offset(0, size.y + 6);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(hbOffset.dx, hbOffset.dy, hbWidth, hbHeight),
        const Radius.circular(2),
      ),
      Paint()
        ..color = const Color(0x99000000)
        ..style = PaintingStyle.fill,
    );

    final healthPercent = (health / maxHealth).clamp(0.0, 1.0);
    if (healthPercent > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
              hbOffset.dx, hbOffset.dy, hbWidth * healthPercent, hbHeight),
          const Radius.circular(2),
        ),
        Paint()
          ..color = healthPercent > 0.5
              ? const Color(0xFF4CAF50)
              : (healthPercent > 0.25
                  ? const Color(0xFFFFEB3B)
                  : const Color(0xFFF44336))
          ..style = PaintingStyle.fill,
      );
    }

    // ── Player name ───────────────────────────────────────────────────────
    namePaint.render(
      canvas,
      name,
      Vector2(size.x / 2, -18),
      anchor: Anchor.center,
    );
  }
}
