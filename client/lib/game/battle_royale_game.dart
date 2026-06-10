import 'dart:math';
import 'dart:ui';

import 'package:flame/camera.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';

import 'components/input_handler.dart';
import 'components/player.dart';
import 'components/health_pickup.dart';
import 'components/obstacle.dart';
import 'components/remote_player.dart';
import 'components/bullet.dart';
import 'multiplayer_manager.dart';

class BattleRoyaleGame extends FlameGame
    with HasKeyboardHandlerComponents, HasCollisionDetection {

  BattleRoyaleGame({
    required this.serverUrl,
    required this.playerName,
  });

  String serverUrl;
  String playerName;

  late final Player player;
  Vector2 aimPosition = Vector2.zero();
  bool isMouseHeld = false;

  double _spawnTimer = 0;
  static const double _spawnInterval = 10.0;
  static const int _maxPickups = 6;

  // Multiplayer variables
  late final MultiplayerManager multiplayer;
  String? localPlayerId;
  String lobbyStatus = "Connecting to server...";
  String victoryStatus = "";
  bool isSpectator = false;

  @override
  Color backgroundColor() => const Color(0xFF1B5E20);

  // List of remote players, updated synchronously
  // so onTick never spawns duplicates while Flame is adding players.
  final Map<String, RemotePlayer> _remotePlayers = {};

  final Map<String, Bullet> _bullets = {};
  final Map<String, HealthPickup> _pickups = {};

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    // Establish a fixed virtual resolution of 1280x720 so coordinate space
    // is consistent across all clients and matches the server.
    camera.viewport = FixedResolutionViewport(resolution: Vector2(1280, 720));

    aimPosition = Vector2(1280 / 2, 720 / 2);
    add(InputHandler());
    player = Player();
    await add(player);

    // Spawn static obstacles (positions match the server layout)
    add(Obstacle(position: Vector2(640, 180), size: Vector2(750, 60)));
    add(Obstacle(position: Vector2(640, 540), size: Vector2(750, 60)));

    overlays.add('HUD');

    // Initialize & Connect Multiplayer
    multiplayer = MultiplayerManager(serverUrl: serverUrl);
    _setupMultiplayerCallbacks();
    multiplayer.connect();
  }

  void _setupMultiplayerCallbacks() {
    multiplayer.onConnectionOpened = () {
      overlays.remove('Disconnected');
      multiplayer.join('Player_${Random().nextInt(900) + 100}');
    };

    multiplayer.onConnectionClosed = () {
      overlays.add('Disconnected');
    };

    multiplayer.onConnectionError = (error) {
      overlays.add('Disconnected');
      // Retry connection after 3 seconds
      Future.delayed(const Duration(seconds: 3), () {
        if (!multiplayer.isConnected) {
          multiplayer.connect();
        }
      });
    };

    multiplayer.onWaiting = (connectedCount, requiredCount) {
      lobbyStatus = "Waiting for players ($connectedCount / $requiredCount)";
      isSpectator = false;

      overlays.add('Lobby');
      overlays.remove('Victory');
      overlays.remove('Spectator');

      // Reset local player
      player.updateHealthFromServer(100);
      player.position.setValues(1280 / 2, 720 / 2);

      _clearMultiplayerComponents();
    };

    multiplayer.onStart = (localId, players, pickups) {
      localPlayerId = localId;
      isSpectator = false;

      overlays.remove('Lobby');
      overlays.remove('Victory');
      overlays.remove('Spectator');

      _clearMultiplayerComponents();

      // Configure local player spawn position
      final localInfo = players[localId];
      if (localInfo != null) {
        player.position
            .setValues(localInfo['x'].toDouble(), localInfo['y'].toDouble());
        player.updateHealthFromServer(localInfo['health'].toDouble());
      }

      // Spawn remote players
      players.forEach((id, info) {
        if (id != localId) {
          final remotePlayer = RemotePlayer(
            id: id,
            name: info['name'] as String,
            startPosition: Vector2(info['x'].toDouble(), info['y'].toDouble()),
          );
          remotePlayer.health = info['health'].toDouble();
          remotePlayer.alive = info['alive'] as bool? ?? true;
          _remotePlayers[id] = remotePlayer;
          add(remotePlayer);
        }
      });

      // Spawn initial pickups
      for (final pickup in pickups) {
        final healthPickup = HealthPickup(
          position: Vector2(pickup['x'].toDouble(), pickup['y'].toDouble()),
          id: pickup['id'] as String,
        );
        add(healthPickup);
      }
    };

    multiplayer.onSpectatorStart =
        (localId, players, pickups, serverGameState) {
      localPlayerId = localId;
      isSpectator = true;

      overlays.remove('Lobby');
      overlays.remove('Victory');
      overlays.add('Spectator');

      // Deactivate local player
      player.updateHealthFromServer(0);

      _clearMultiplayerComponents();

      // Spawn active remote players
      players.forEach((id, info) {
        if (id != localId) {
          final remotePlayer = RemotePlayer(
            id: id,
            name: info['name'] as String,
            startPosition: Vector2(info['x'].toDouble(), info['y'].toDouble()),
          );
          remotePlayer.health = info['health'].toDouble();
          remotePlayer.alive = info['alive'] as bool;
          _remotePlayers[id] = remotePlayer;
          add(remotePlayer);
        }
      });

      // Spawn pickups
      for (final pickup in pickups) {
        final healthPickup = HealthPickup(
          position: Vector2(pickup['x'].toDouble(), pickup['y'].toDouble()),
          id: pickup['id'] as String,
        );
        add(healthPickup);
      }
    };

    multiplayer.onTick = (players, bullets, pickups) {
      // 1. Sync Local Player Health
      if (localPlayerId != null && players.containsKey(localPlayerId)) {
        final localInfo = players[localPlayerId];
        final double hp = localInfo['health'].toDouble();
        if (hp != player.health) {
          player.updateHealthFromServer(hp);
        }
      }

      // 2. Sync Remote Players
      players.forEach((id, info) {
        if (id == localPlayerId) return;

        final remotePlayer = _remotePlayers[id];
        if (remotePlayer != null) {
          remotePlayer.targetPosition
              .setValues(info['x'].toDouble(), info['y'].toDouble());
          remotePlayer.targetAngle = info['angle'].toDouble();
          remotePlayer.health = info['health'].toDouble();
          remotePlayer.alive = info['alive'] as bool;
        } else {
          final name = info['name'] as String? ?? 'RemotePlayer';
          final newRemote = RemotePlayer(
            id: id,
            name: name,
            startPosition: Vector2(info['x'].toDouble(), info['y'].toDouble()),
          );
          newRemote.health = info['health'].toDouble();
          newRemote.alive = info['alive'] as bool;
          _remotePlayers[id] = newRemote;
          add(newRemote);
        }
      });

      // Remove any remote player that is not present in the tick
      final playersToRemove = _remotePlayers.keys
          .where((id) => !players.containsKey(id))
          .toList();
      for (final id in playersToRemove) {
        _remotePlayers.remove(id)?.removeFromParent();
      }

      // 3. Sync Bullets
      for (final bInfo in bullets) {
        final String bId = bInfo['id'] as String;
        final double x = bInfo['x'].toDouble();
        final double y = bInfo['y'].toDouble();
        final double vx = bInfo['vx']?.toDouble() ?? 0.0;
        final double vy = bInfo['vy']?.toDouble() ?? 0.0;

        final clientBullet = _bullets[bId];
        if (clientBullet != null) {
          // Snap if discrepancy is large
          final distSq = clientBullet.position.distanceToSquared(Vector2(x, y));
          if (distSq > 400) {
            clientBullet.position.setValues(x, y);
          }
        } else {
          // Spawn new bullet running smooth local physics
          final direction = Vector2(vx, vy);
          if (direction.length2 > 0) {
            direction.normalize();
          }
          final newBullet = Bullet(
            startPosition: Vector2(x, y),
            direction: direction,
            id: bId,
          );
          _bullets[bId] = newBullet;
          add(newBullet);
        }
      }

      // Remove client bullets not in server tick
      final bulletsToRemove = _bullets.keys
          .where((id) => !bullets.any((bInfo) => bInfo['id'] == id))
          .toList();
      for (final bId in bulletsToRemove) {
        _bullets.remove(bId)?.removeFromParent();
      }

      final Set<String> serverBulletIds = {
        for (var b in bullets) b['id'] as String
      };
      for (final b in _bullets.values) {
        if (!serverBulletIds.contains(b.id)) {
          b.removeFromParent();
        }
      }

      // 4. Sync Pickups
      final Set<String> serverPickupIds = {};

      for (final pInfo in pickups) {
        final String pId = pInfo['id'] as String;
        final double x = pInfo['x'].toDouble();
        final double y = pInfo['y'].toDouble();

        serverPickupIds.add(pId);

        if (!_pickups.containsKey(pId)) {
          final newPickup = HealthPickup(
            position: Vector2(x, y),
            id: pId,
          );
          _pickups[pId] = newPickup;
          add(newPickup);
        }
      }

      // Remove client pickups not in server tick
      for (final pId in _pickups.keys.toList()) {
        if (!serverPickupIds.contains(pId)) {
          _pickups.remove(pId)?.removeFromParent();
        }
      }
    };

    multiplayer.onEliminated = (playerId, killerId) {
      print('Player $playerId was eliminated by $killerId');
    };

    multiplayer.onVictory = (winnerId, winnerName) {
      victoryStatus = (winnerId == localPlayerId)
          ? "VICTORY!\nYou won the round!"
          : "Winner: $winnerName!";
      overlays.add('Victory');
    };

    multiplayer.onDisconnected = (playerId) {
      children
          .whereType<RemotePlayer>()
          .where((p) => p.id == playerId)
          .forEach((p) => p.removeFromParent());
    };
  }

  void _clearMultiplayerComponents() {
    _remotePlayers.clear();
    _bullets.clear();
    _pickups.clear();
  }

  @override
  void update(double dt) {
    super.update(dt);

    // In multiplayer, spawning is fully server-authoritative
    if (multiplayer.isConnected) return;

    _spawnTimer += dt;
    if (_spawnTimer >= _spawnInterval) {
      _spawnTimer = 0;
      if (_pickups.length < _maxPickups) {
        spawnHealthPickup();
      }
    }
  }

  void spawnHealthPickup() {
    final random = Random();
    final px = 40.0 + random.nextDouble() * (size.x - 80.0);
    final py = 40.0 + random.nextDouble() * (size.y - 80.0);
    final pickupId = 'local_${DateTime.now().millisecondsSinceEpoch}';
    final newPickup = HealthPickup(position: Vector2(px, py), id: pickupId);
    _pickups[pickupId] = newPickup;
    add(newPickup);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (isLoaded) {
      aimPosition = size / 2;
    }
  }
}
