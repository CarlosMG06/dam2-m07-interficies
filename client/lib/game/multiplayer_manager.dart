import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'server_config_screen.dart';

class MultiplayerManager {

  MultiplayerManager({
    required this.serverUrl,
  });

  final String serverUrl;
  WebSocketChannel? _channel;
  bool isConnected = false;

  // Connection Callbacks
  void Function()? onConnectionOpened;
  void Function()? onConnectionClosed;
  void Function(dynamic error)? onConnectionError;

  // Message Callbacks
  void Function(int connectedCount, int requiredCount)? onWaiting;
  void Function(String localId, Map<String, dynamic> players, List<dynamic> pickups)? onStart;
  void Function(String localId, Map<String, dynamic> players, List<dynamic> pickups, String gameState)? onSpectatorStart;
  void Function(Map<String, dynamic> players, List<dynamic> bullets, List<dynamic> pickups)? onTick;
  void Function(String playerId, String killerId)? onEliminated;
  void Function(String? winnerId, String winnerName)? onVictory;
  void Function(String playerId)? onDisconnected;

  void connect() {
    disconnect();
    try {
      print('Connecting to WebSocket server at $serverUrl...');
      _channel = WebSocketChannel.connect(Uri.parse(serverUrl));
      isConnected = true;
      
      onConnectionOpened?.call();

      _channel!.stream.listen(
        (message) {
          _handleMessage(message);
        },
        onDone: () {
          print('WebSocket connection closed.');
          isConnected = false;
          onConnectionClosed?.call();
        },
        onError: (error) {
          print('WebSocket error: $error');
          isConnected = false;
          onConnectionError?.call(error);
        },
      );
    } catch (e) {
      print('WebSocket exception during connection: $e');
      isConnected = false;
      onConnectionError?.call(e);
    }
  }

  void _handleMessage(dynamic message) {
    try {
      final decoded = jsonDecode(message as String) as Map<String, dynamic>;
      final type = decoded['type'] as String;

      switch (type) {
        case 'waiting':
          onWaiting?.call(
            decoded['connectedCount'] as int,
            decoded['requiredCount'] as int,
          );
          break;
        case 'start':
          onStart?.call(
            decoded['playerId'] as String,
            decoded['players'] as Map<String, dynamic>,
            decoded['pickups'] as List<dynamic>,
          );
          break;
        case 'spectator_start':
          onSpectatorStart?.call(
            decoded['playerId'] as String,
            decoded['players'] as Map<String, dynamic>,
            decoded['pickups'] as List<dynamic>,
            decoded['gameState'] as String,
          );
          break;
        case 'tick':
          onTick?.call(
            decoded['players'] as Map<String, dynamic>,
            decoded['bullets'] as List<dynamic>,
            decoded['pickups'] as List<dynamic>,
          );
          break;
        case 'eliminated':
          onEliminated?.call(
            decoded['playerId'] as String,
            decoded['killerId'] as String,
          );
          break;
        case 'victory':
          onVictory?.call(
            decoded['winnerId'] as String?,
            decoded['winnerName'] as String,
          );
          break;
        case 'disconnected':
          onDisconnected?.call(
            decoded['playerId'] as String,
          );
          break;
      }
    } catch (e) {
      print('Error parsing WebSocket message: $e\nMessage: $message');
    }
  }

  void send(Map<String, dynamic> data) {
    if (isConnected && _channel != null) {
      _channel!.sink.add(jsonEncode(data));
    }
  }

  void join(String name) {
    send({'type': 'join', 'name': name});
  }

  void sendMove(double x, double y, double angle) {
    send({
      'type': 'move',
      'x': x,
      'y': y,
      'angle': angle,
    });
  }

  void sendShoot(double x, double y, double dirX, double dirY) {
    send({
      'type': 'shoot',
      'x': x,
      'y': y,
      'dirX': dirX,
      'dirY': dirY,
    });
  }

  void disconnect() {
    _channel?.sink.close();
    _channel = null;
    isConnected = false;
  }
}
