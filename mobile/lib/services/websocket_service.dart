/// WebSocket service for receiving real-time queue and token updates.
///
/// Maintains a persistent WebSocket connection to the backend `/ws/queue`
/// endpoint. Incoming JSON messages are decoded and broadcast via a
/// [StreamController] that screens like [HomeScreen] and [TokenScreen]
/// subscribe to. Automatically reconnects after a 5-second delay on
/// disconnection or error.
///
/// Also triggers local push notifications via [NotificationService]
/// for order status changes and menu updates.
///
/// A singleton instance [webSocketService] is provided at the bottom of
/// this file for app-wide access.
import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'api_service.dart';
import 'notification_service.dart';

class WebSocketService {
  // WS URL comes from ApiService (production wss:// by default,
  // local ws:// only when USE_LOCAL_BACKEND dart-define is set).
  static String get _wsUrl => ApiService.wsUrl;
  
  WebSocketChannel? _channel;
  Timer? _reconnectTimer;
  bool _disposed = false;
  final StreamController<Map<String, dynamic>> _streamController = StreamController.broadcast();

  Stream<Map<String, dynamic>> get messages => _streamController.stream;

  void connect() {
    if (_disposed || _channel != null) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    try {
      _channel = WebSocketChannel.connect(Uri.parse(_wsUrl));
      
      _channel!.stream.listen(
        (message) {
          try {
            final decoded = jsonDecode(message);
            if (!_streamController.isClosed) {
              _streamController.add(decoded);
            }

            // Trigger local push notifications based on event type
            _handleNotification(decoded);
          } catch (e) {
            debugPrint("WS Parse Error: $e");
          }
        },
        onError: (error) {
          debugPrint("WS Error: $error");
          _reconnect();
        },
        onDone: () {
          debugPrint("WS Closed");
          _reconnect();
        },
      );
    } catch (e) {
      debugPrint("WS Connection Error: $e");
      _reconnect();
    }
  }

  /// Handle incoming WebSocket messages and trigger local notifications.
  void _handleNotification(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    
    if (type == 'token_served') {
      final tokenNumber = data['token_number']?.toString() ?? '';
      NotificationService.notifyOrderStatus(tokenNumber, 'SERVED');
    } else if (type == 'token_arrived') {
      final tokenNumber = data['token_number']?.toString() ?? '';
      NotificationService.notifyOrderStatus(tokenNumber, 'ARRIVED');
    } else if (type == 'menu_update') {
      final itemName = data['item_name']?.toString() ?? 'New item';
      NotificationService.notifyNewMenuItem(itemName);
    }
  }

  void _reconnect() {
    _channel = null;
    if (_disposed || _reconnectTimer != null) return;
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      _reconnectTimer = null;
      connect();
    });
  }

  void dispose() {
    _disposed = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _channel?.sink.close();
    _streamController.close();
  }
}

final webSocketService = WebSocketService();

