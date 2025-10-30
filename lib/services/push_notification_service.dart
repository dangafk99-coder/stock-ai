import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Push notification type
enum NotificationType {
  priceAlert('Price Alert', 'Giá cổ phiếu thay đổi'),
  newsAlert('News', 'Tin tức cổ phiếu'),
  portfolioUpdate('Portfolio', 'Cập nhật danh mục'),
  marketUpdate('Market', 'Cập nhật thị trường'),
  reminder('Reminder', 'Nhắc nhở');

  final String displayName;
  final String vietnameseName;

  const NotificationType(this.displayName, this.vietnameseName);
}

/// Push notification model
class PushNotification {
  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final String? symbol; // Stock symbol if applicable
  final Map<String, dynamic>? data;
  final DateTime timestamp;

  PushNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.symbol,
    this.data,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  @override
  String toString() => '$title - $body';
}

/// Push Notification Service
/// Handles local notifications (FCM/APNs integration comes from firebase_messaging)
class PushNotificationService {
  static final PushNotificationService _instance =
      PushNotificationService._internal();

  late final FlutterLocalNotificationsPlugin _localNotifications;
  final List<PushNotification> _notifications = [];
  final StreamController<PushNotification> _notificationStream =
      StreamController<PushNotification>.broadcast();

  bool _isInitialized = false;

  factory PushNotificationService() {
    return _instance;
  }

  PushNotificationService._internal();

  /// Initialize notifications
  Future<bool> initialize() async {
    if (_isInitialized) return true;

    try {
      _localNotifications = FlutterLocalNotificationsPlugin();

      // Android initialization
      const androidSettings = AndroidInitializationSettings('app_icon');

      // iOS initialization
      final iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        onDidReceiveLocalNotification: _onDidReceiveLocalNotification,
      );

      final initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _handleNotificationResponse,
        onDidReceiveBackgroundNotificationResponse:
            _handleBackgroundNotificationResponse,
      );

      _isInitialized = true;
      debugPrint('Push notification service initialized');
      return true;
    } catch (e) {
      debugPrint('Error initializing notifications: $e');
      return false;
    }
  }

  /// Request permissions
  Future<bool> requestPermissions() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final result =
            await _localNotifications.resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            );
        return result ?? false;
      }
      return true; // Android doesn't need explicit permission
    } catch (e) {
      debugPrint('Error requesting permissions: $e');
      return false;
    }
  }

  /// Show a local notification
  Future<void> showNotification(
    PushNotification notification, {
    bool useSound = true,
    bool useVibration = true,
  }) async {
    if (!_isInitialized) {
      await initialize();
    }

    try {
      const androidDetails = AndroidNotificationDetails(
        'stock_prophet_vn',
        'Stock Alerts',
        channelDescription: 'Stock price and news alerts',
        importance: Importance.high,
        priority: Priority.high,
        sound: RawResourceAndroidNotificationSound('notification'),
        enableVibration: true,
      );

      const iosDetails = DarwinNotificationDetails(
        sound: 'notification.aiff',
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        notification.id.hashCode,
        notification.title,
        notification.body,
        notificationDetails,
        payload: notification.data != null ? notification.id : null,
      );

      _notifications.add(notification);
      _notificationStream.add(notification);

      debugPrint('Notification shown: ${notification.title}');
    } catch (e) {
      debugPrint('Error showing notification: $e');
    }
  }

  /// Show price alert notification
  Future<void> showPriceAlert({
    required String symbol,
    required double previousPrice,
    required double currentPrice,
    required double changePercent,
  }) async {
    final isIncrease = currentPrice > previousPrice;
    final arrow = isIncrease ? '↑' : '↓';
    final color = isIncrease ? '🟢' : '🔴';

    final notification = PushNotification(
      id: 'price_alert_$symbol${DateTime.now().millisecondsSinceEpoch}',
      title: '$symbol $arrow Cảnh báo giá',
      body:
          '$color $symbol: ${currentPrice.toStringAsFixed(0)} (${isIncrease ? '+' : ''}${changePercent.toStringAsFixed(2)}%)',
      type: NotificationType.priceAlert,
      symbol: symbol,
      data: {
        'symbol': symbol,
        'previousPrice': previousPrice,
        'currentPrice': currentPrice,
        'changePercent': changePercent,
      },
    );

    await showNotification(notification);
  }

  /// Show news notification
  Future<void> showNewsAlert({
    required String symbol,
    required String newsTitle,
    required String source,
  }) async {
    final notification = PushNotification(
      id: 'news_alert_$symbol${DateTime.now().millisecondsSinceEpoch}',
      title: '$symbol - Tin tức',
      body: newsTitle,
      type: NotificationType.newsAlert,
      symbol: symbol,
      data: {
        'symbol': symbol,
        'newsTitle': newsTitle,
        'source': source,
      },
    );

    await showNotification(notification);
  }

  /// Show market alert
  Future<void> showMarketAlert({
    required String title,
    required String body,
  }) async {
    final notification = PushNotification(
      id: 'market_alert${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      body: body,
      type: NotificationType.marketUpdate,
      data: {'type': 'market'},
    );

    await showNotification(notification);
  }

  /// Show portfolio update
  Future<void> showPortfolioUpdate({
    required double totalValue,
    required double dayChange,
    required double dayChangePercent,
  }) async {
    final isPositive = dayChange >= 0;
    final arrow = isPositive ? '↑' : '↓';
    final color = isPositive ? '🟢' : '🔴';

    final notification = PushNotification(
      id: 'portfolio_update${DateTime.now().millisecondsSinceEpoch}',
      title: 'Cập nhật danh mục',
      body:
          '$color Tổng giá trị: ${totalValue.toStringAsFixed(0)} VND $arrow ${dayChangePercent.toStringAsFixed(2)}%',
      type: NotificationType.portfolioUpdate,
      data: {
        'totalValue': totalValue,
        'dayChange': dayChange,
        'dayChangePercent': dayChangePercent,
      },
    );

    await showNotification(notification);
  }

  /// Get all notifications
  List<PushNotification> getNotifications({
    NotificationType? filterType,
    String? filterSymbol,
  }) {
    var result = _notifications;

    if (filterType != null) {
      result = result.where((n) => n.type == filterType).toList();
    }

    if (filterSymbol != null) {
      result = result.where((n) => n.symbol == filterSymbol).toList();
    }

    return result;
  }

  /// Clear notifications
  Future<void> clearNotifications({
    NotificationType? filterType,
    String? filterSymbol,
  }) async {
    try {
      final toRemove = getNotifications(
        filterType: filterType,
        filterSymbol: filterSymbol,
      );

      for (final notification in toRemove) {
        _notifications.remove(notification);
        await _localNotifications.cancel(notification.id.hashCode);
      }

      debugPrint('Cleared ${toRemove.length} notifications');
    } catch (e) {
      debugPrint('Error clearing notifications: $e');
    }
  }

  /// Clear all notifications
  Future<void> clearAllNotifications() async {
    try {
      await _localNotifications.cancelAll();
      _notifications.clear();
      debugPrint('All notifications cleared');
    } catch (e) {
      debugPrint('Error clearing all notifications: $e');
    }
  }

  /// Stream of notifications
  Stream<PushNotification> get notificationStream =>
      _notificationStream.stream;

  /// Handle notification tap
  void _handleNotificationResponse(
      NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
    // TODO: Navigate based on notification type
  }

  /// Handle background notification tap
  static void _handleBackgroundNotificationResponse(
      NotificationResponse response) {
    debugPrint('Background notification tapped: ${response.payload}');
  }

  /// Handle iOS notification received
  Future<void> _onDidReceiveLocalNotification(
    int id,
    String? title,
    String? body,
    String? payload,
  ) async {
    debugPrint('iOS notification received: $title - $body');
  }

  /// Dispose
  void dispose() {
    _notificationStream.close();
  }
}

/// Notification preferences
class NotificationPreferences {
  bool enablePriceAlerts;
  bool enableNewsAlerts;
  bool enableMarketAlerts;
  bool enablePortfolioAlerts;
  double priceChangeThreshold; // In percentage
  List<String> watchedSymbols;
  bool enableSound;
  bool enableVibration;

  NotificationPreferences({
    this.enablePriceAlerts = true,
    this.enableNewsAlerts = true,
    this.enableMarketAlerts = true,
    this.enablePortfolioAlerts = true,
    this.priceChangeThreshold = 2.0,
    this.watchedSymbols = const [],
    this.enableSound = true,
    this.enableVibration = true,
  });

  Map<String, dynamic> toJson() => {
    'enablePriceAlerts': enablePriceAlerts,
    'enableNewsAlerts': enableNewsAlerts,
    'enableMarketAlerts': enableMarketAlerts,
    'enablePortfolioAlerts': enablePortfolioAlerts,
    'priceChangeThreshold': priceChangeThreshold,
    'watchedSymbols': watchedSymbols,
    'enableSound': enableSound,
    'enableVibration': enableVibration,
  };

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) =>
      NotificationPreferences(
        enablePriceAlerts: json['enablePriceAlerts'] as bool? ?? true,
        enableNewsAlerts: json['enableNewsAlerts'] as bool? ?? true,
        enableMarketAlerts: json['enableMarketAlerts'] as bool? ?? true,
        enablePortfolioAlerts: json['enablePortfolioAlerts'] as bool? ?? true,
        priceChangeThreshold:
            (json['priceChangeThreshold'] as num?)?.toDouble() ?? 2.0,
        watchedSymbols:
            List<String>.from(json['watchedSymbols'] as List? ?? []),
        enableSound: json['enableSound'] as bool? ?? true,
        enableVibration: json['enableVibration'] as bool? ?? true,
      );
}
