import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:logger/logger.dart';

// ---------------------------------------------------------------------------
// Background message handler — MUST be a top-level function.
// The @pragma annotation tells the Dart VM not to tree-shake this function.
// ---------------------------------------------------------------------------

/// Handles FCM messages received while the app is in the background or terminated.
///
/// This is a top-level function as required by firebase_messaging.
/// It runs in a separate Dart isolate.
@pragma('vm:entry-point')
Future<void> handleBackgroundMessage(RemoteMessage message) async {
  // NOTE: Firebase.initializeApp() must be called here if you access Firestore,
  // but for simple notification storage it is not required.
  _NotificationLogger.log(
    'Background message received: ${message.messageId} | '
    'title: ${message.notification?.title}',
  );
  // TODO: Persist notification to local SQLite using WorkManager or isolate DB.
}

/// Simple static logger for background context (cannot use DI here).
class _NotificationLogger {
  static void log(String message) {
    // Use debugPrint to avoid exposing logs in release builds.
    debugPrint('[NotificationService] $message');
  }
}

// ---------------------------------------------------------------------------
// Risk tier subscription constants
// ---------------------------------------------------------------------------

/// FCM topic names mapped to clinical risk tiers.
class NotificationTopics {
  static const String lowRisk = 'low-risk';
  static const String mediumRisk = 'medium-risk';
  static const String highRisk = 'high-risk';
  static const String critical = 'critical';

  static const List<String> all = [lowRisk, mediumRisk, highRisk, critical];
}

// ---------------------------------------------------------------------------
// Main notification service
// ---------------------------------------------------------------------------

/// Centralized service for FCM initialization and local notification handling.
///
/// Responsibilities:
/// - Initialize FCM with proper permission request flow.
/// - Set up local notification channels (Android) and presentation options (iOS).
/// - Bridge FCM foreground messages to flutter_local_notifications.
/// - Manage topic subscriptions per patient risk tier.
/// - Track notification open events for backend analytics.
class NotificationService {
  final FirebaseMessaging _fcm;
  final FlutterLocalNotificationsPlugin _localNotifications;
  final Logger _logger;

  /// Callback invoked when a notification is tapped (foreground or background).
  /// The payload is the notification data map serialized as JSON.
  void Function(String payload)? onNotificationTap;

  static const AndroidNotificationChannel _mainChannel =
      AndroidNotificationChannel(
    'bariatric_main',
    'Notificaciones principales',
    description: 'Recordatorios de tratamiento y alertas clinicas',
    importance: Importance.high,
    playSound: true,
  );

  static const AndroidNotificationChannel _alertChannel =
      AndroidNotificationChannel(
    'bariatric_alerts',
    'Alertas criticas',
    description: 'Alertas de riesgo alto que requieren atencion inmediata',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  NotificationService({
    FirebaseMessaging? fcm,
    FlutterLocalNotificationsPlugin? localNotifications,
    Logger? logger,
  })  : _fcm = fcm ?? FirebaseMessaging.instance,
        _localNotifications =
            localNotifications ?? FlutterLocalNotificationsPlugin(),
        _logger = logger ?? Logger();

  // ---------------------------------------------------------------------------
  // Initialization
  // ---------------------------------------------------------------------------

  /// Initializes FCM and local notifications.
  ///
  /// Call this from main() AFTER Firebase.initializeApp().
  ///
  /// Returns true if notifications permission was granted.
  Future<bool> initializeFCM() async {
    // Register background handler.
    FirebaseMessaging.onBackgroundMessage(handleBackgroundMessage);

    // Request permissions.
    final granted = await _requestPermissions();
    if (!granted) {
      _logger.w('Notification permission denied. Degraded mode active.');
      return false;
    }

    // Initialize local notifications.
    await _initializeLocalNotifications();

    // Set foreground notification presentation options (iOS).
    await _fcm.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Handle foreground messages.
    FirebaseMessaging.onMessage.listen(handleForegroundMessage);

    // Handle notification tap when app is in background (but not terminated).
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationOpen);

    // Handle notification tap when app was terminated.
    final initialMessage = await _fcm.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationOpen(initialMessage);
    }

    final token = await _fcm.getToken();
    // SECURITY: Never log the full FCM token in production.
    _logger.d('FCM token obtained: ${token?.substring(0, 8)}...');

    return true;
  }

  // ---------------------------------------------------------------------------
  // Foreground message handling
  // ---------------------------------------------------------------------------

  /// Handles FCM messages received while the app is in the foreground.
  ///
  /// Shows a local notification since FCM does not auto-display in foreground.
  Future<void> handleForegroundMessage(RemoteMessage message) async {
    _logger.d('Foreground message: ${message.notification?.title}');

    final notification = message.notification;
    if (notification == null) return;

    final bool isAlert = message.data['risk_tier'] == 'high' ||
        message.data['risk_tier'] == 'critical';

    final androidDetails = AndroidNotificationDetails(
      isAlert ? _alertChannel.id : _mainChannel.id,
      isAlert ? _alertChannel.name : _mainChannel.name,
      channelDescription: isAlert
          ? _alertChannel.description
          : _mainChannel.description,
      importance: isAlert ? Importance.max : Importance.high,
      priority: isAlert ? Priority.max : Priority.high,
      icon: '@mipmap/ic_launcher',
      color: isAlert
          ? const Color.fromARGB(255, 239, 68, 68)
          : const Color.fromARGB(255, 99, 102, 241),
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    await _localNotifications.show(
      message.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(android: androidDetails, iOS: iosDetails),
      payload: jsonEncode(message.data),
    );

    // Track receipt for analytics.
    _trackNotificationReceived(message);
  }

  // ---------------------------------------------------------------------------
  // Topic subscription by risk tier
  // ---------------------------------------------------------------------------

  /// Subscribes the device to the FCM topic for [tier].
  ///
  /// Unsubscribes from all other risk topics first to prevent duplicate
  /// notifications when the tier changes.
  ///
  /// [tier] must be one of: 'low', 'medium', 'high', 'critical'.
  Future<void> subscribeToRiskTier(String tier) async {
    // Cancel existing subscriptions first.
    await cancelSubscription();

    final topic = _topicForTier(tier);
    await _fcm.subscribeToTopic(topic);
    _logger.i('Subscribed to risk tier topic: $topic');
  }

  /// Unsubscribes from ALL risk tier topics.
  Future<void> cancelSubscription() async {
    for (final topic in NotificationTopics.all) {
      await _fcm.unsubscribeFromTopic(topic);
    }
    _logger.d('Unsubscribed from all risk topics');
  }

  /// Returns the FCM registration token, refreshing if stale.
  Future<String?> getToken() => _fcm.getToken();

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  Future<bool> _requestPermissions() async {
    final settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
      criticalAlert: false, // Requires Apple entitlement for clinical alerts.
    );

    final granted = settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;

    _logger.d('Notification permission: ${settings.authorizationStatus}');
    return granted;
  }

  Future<void> _initializeLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false, // Already requested via FCM.
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _localNotifications.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (response) {
        if (response.payload != null) {
          onNotificationTap?.call(response.payload!);
        }
      },
    );

    // Create Android channels.
    if (Platform.isAndroid) {
      final plugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      await plugin?.createNotificationChannel(_mainChannel);
      await plugin?.createNotificationChannel(_alertChannel);
    }
  }

  void _handleNotificationOpen(RemoteMessage message) {
    _logger.i('Notification tapped: ${message.notification?.title}');
    onNotificationTap?.call(jsonEncode(message.data));
    _trackNotificationOpened(message);
  }

  void _trackNotificationReceived(RemoteMessage message) {
    // TODO: Persist to NotificationsTable via Drift with isRead = false.
    // Example: notificationDao.insert(NotificationCompanion(...))
    _logger.d('Analytics: notification received — ${message.messageId}');
  }

  void _trackNotificationOpened(RemoteMessage message) {
    // TODO: Update NotificationsTable: set isRead = true, openedAt = now.
    _logger.d('Analytics: notification opened — ${message.messageId}');
  }

  String _topicForTier(String tier) {
    switch (tier.toLowerCase()) {
      case 'low':
        return NotificationTopics.lowRisk;
      case 'medium':
        return NotificationTopics.mediumRisk;
      case 'high':
        return NotificationTopics.highRisk;
      case 'critical':
        return NotificationTopics.critical;
      default:
        _logger.w('Unknown risk tier "$tier", defaulting to low-risk');
        return NotificationTopics.lowRisk;
    }
  }
}
