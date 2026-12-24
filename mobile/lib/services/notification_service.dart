/// Local notification service for the Smart Cafeteria app.
///
/// Handles initialization and display of local push notifications
/// for order status changes and other cafeteria events.
/// Uses [flutter_local_notifications] package for cross-platform support.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Service for managing local push notifications.
///
/// Call [initialize] once at app startup, then use [showNotification]
/// to display notifications triggered by WebSocket events.
class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  /// Initialize the notification plugin with Android and iOS settings.
  ///
  /// Must be called once before showing any notifications (typically in main.dart).
  static Future<void> initialize() async {
    if (_initialized) return;
    // flutter_local_notifications has no web implementation
    if (kIsWeb) {
      _initialized = true;
      return;
    }

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(settings);
    _initialized = true;
    debugPrint('[NotificationService] Initialized');
  }

  /// Display a local notification with the given [title] and [body].
  ///
  /// [id] is used to uniquely identify the notification (for potential updates).
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) await initialize();

    const androidDetails = AndroidNotificationDetails(
      'smart_cafeteria_channel',
      'Smart Cafeteria',
      channelDescription: 'Order updates and cafeteria notifications',
      importance: Importance.high,
      priority: Priority.high,
      color: Color(0xFF800000),
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails();

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.show(id, title, body, details);
  }

  /// Show a notification for order status change.
  static Future<void> notifyOrderStatus(String tokenNumber, String status) async {
    String title;
    String body;

    switch (status) {
      case 'ARRIVED':
        title = '🎟️ Token $tokenNumber — Arrived!';
        body = 'Your order has been marked as arrived at the counter.';
        break;
      case 'SERVED':
        title = '✅ Token $tokenNumber — Served!';
        body = 'Your order has been served. Enjoy your meal!';
        break;
      case 'CANCELLED':
        title = '❌ Token $tokenNumber — Cancelled';
        body = 'Your order has been cancelled.';
        break;
      default:
        title = '📋 Order Update';
        body = 'Token $tokenNumber status: $status';
    }

    await showNotification(
      id: tokenNumber.hashCode,
      title: title,
      body: body,
    );
  }

  /// Show a notification for new menu items.
  static Future<void> notifyNewMenuItem(String itemName) async {
    await showNotification(
      id: itemName.hashCode,
      title: '🍽️ New Item Added!',
      body: '$itemName is now available on the menu.',
    );
  }
}
