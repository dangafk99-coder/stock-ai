import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/push_notification_service.dart';

/// Push notification service provider
final pushNotificationServiceProvider =
    Provider<PushNotificationService>((ref) {
  return PushNotificationService();
});

/// Initialize push notifications
final initPushNotificationsProvider = FutureProvider<bool>((ref) async {
  final service = ref.watch(pushNotificationServiceProvider);
  return service.initialize();
});

/// Request notification permissions
final requestNotificationPermissionsProvider =
    FutureProvider<bool>((ref) async {
  final service = ref.watch(pushNotificationServiceProvider);
  return service.requestPermissions();
});

/// Notification preferences provider
final notificationPreferencesProvider =
    StateNotifierProvider<NotificationPreferencesNotifier, NotificationPreferences>(
  (ref) => NotificationPreferencesNotifier(),
);

/// Get all notifications
final allNotificationsProvider = Provider<List<PushNotification>>((ref) {
  final service = ref.watch(pushNotificationServiceProvider);
  return service.getNotifications();
});

/// Get notifications by type
final notificationsByTypeProvider =
    Provider.family<List<PushNotification>, NotificationType>((ref, type) {
  final service = ref.watch(pushNotificationServiceProvider);
  return service.getNotifications(filterType: type);
});

/// Get notifications for symbol
final notificationsForSymbolProvider =
    Provider.family<List<PushNotification>, String>((ref, symbol) {
  final service = ref.watch(pushNotificationServiceProvider);
  return service.getNotifications(filterSymbol: symbol);
});

/// Stream of new notifications
final notificationStreamProvider =
    StreamProvider<PushNotification>((ref) {
  final service = ref.watch(pushNotificationServiceProvider);
  return service.notificationStream;
});

/// Notification count
final notificationCountProvider = Provider<int>((ref) {
  final notifications = ref.watch(allNotificationsProvider);
  return notifications.length;
});

/// State notifier for notification preferences
class NotificationPreferencesNotifier
    extends StateNotifier<NotificationPreferences> {
  NotificationPreferencesNotifier()
      : super(NotificationPreferences()) {
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final prefJson = prefs.getString('notification_preferences');

      if (prefJson != null) {
        // TODO: Decode and load from JSON
      }
    } catch (e) {
      // Use default preferences
    }
  }

  Future<void> savePreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'notification_preferences',
        // TODO: Encode to JSON
        '{}',
      );
    } catch (e) {
      // Handle error
    }
  }

  void setPriceAlertsEnabled(bool enabled) {
    state = NotificationPreferences(
      enablePriceAlerts: enabled,
      enableNewsAlerts: state.enableNewsAlerts,
      enableMarketAlerts: state.enableMarketAlerts,
      enablePortfolioAlerts: state.enablePortfolioAlerts,
      priceChangeThreshold: state.priceChangeThreshold,
      watchedSymbols: state.watchedSymbols,
      enableSound: state.enableSound,
      enableVibration: state.enableVibration,
    );
    savePreferences();
  }

  void setNewsAlertsEnabled(bool enabled) {
    state = NotificationPreferences(
      enablePriceAlerts: state.enablePriceAlerts,
      enableNewsAlerts: enabled,
      enableMarketAlerts: state.enableMarketAlerts,
      enablePortfolioAlerts: state.enablePortfolioAlerts,
      priceChangeThreshold: state.priceChangeThreshold,
      watchedSymbols: state.watchedSymbols,
      enableSound: state.enableSound,
      enableVibration: state.enableVibration,
    );
    savePreferences();
  }

  void setMarketAlertsEnabled(bool enabled) {
    state = NotificationPreferences(
      enablePriceAlerts: state.enablePriceAlerts,
      enableNewsAlerts: state.enableNewsAlerts,
      enableMarketAlerts: enabled,
      enablePortfolioAlerts: state.enablePortfolioAlerts,
      priceChangeThreshold: state.priceChangeThreshold,
      watchedSymbols: state.watchedSymbols,
      enableSound: state.enableSound,
      enableVibration: state.enableVibration,
    );
    savePreferences();
  }

  void setPortfolioAlertsEnabled(bool enabled) {
    state = NotificationPreferences(
      enablePriceAlerts: state.enablePriceAlerts,
      enableNewsAlerts: state.enableNewsAlerts,
      enableMarketAlerts: state.enableMarketAlerts,
      enablePortfolioAlerts: enabled,
      priceChangeThreshold: state.priceChangeThreshold,
      watchedSymbols: state.watchedSymbols,
      enableSound: state.enableSound,
      enableVibration: state.enableVibration,
    );
    savePreferences();
  }

  void setPriceChangeThreshold(double threshold) {
    state = NotificationPreferences(
      enablePriceAlerts: state.enablePriceAlerts,
      enableNewsAlerts: state.enableNewsAlerts,
      enableMarketAlerts: state.enableMarketAlerts,
      enablePortfolioAlerts: state.enablePortfolioAlerts,
      priceChangeThreshold: threshold,
      watchedSymbols: state.watchedSymbols,
      enableSound: state.enableSound,
      enableVibration: state.enableVibration,
    );
    savePreferences();
  }

  void addWatchedSymbol(String symbol) {
    final symbols = List<String>.from(state.watchedSymbols);
    if (!symbols.contains(symbol)) {
      symbols.add(symbol);
      state = NotificationPreferences(
        enablePriceAlerts: state.enablePriceAlerts,
        enableNewsAlerts: state.enableNewsAlerts,
        enableMarketAlerts: state.enableMarketAlerts,
        enablePortfolioAlerts: state.enablePortfolioAlerts,
        priceChangeThreshold: state.priceChangeThreshold,
        watchedSymbols: symbols,
        enableSound: state.enableSound,
        enableVibration: state.enableVibration,
      );
      savePreferences();
    }
  }

  void removeWatchedSymbol(String symbol) {
    final symbols = List<String>.from(state.watchedSymbols);
    symbols.remove(symbol);
    state = NotificationPreferences(
      enablePriceAlerts: state.enablePriceAlerts,
      enableNewsAlerts: state.enableNewsAlerts,
      enableMarketAlerts: state.enableMarketAlerts,
      enablePortfolioAlerts: state.enablePortfolioAlerts,
      priceChangeThreshold: state.priceChangeThreshold,
      watchedSymbols: symbols,
      enableSound: state.enableSound,
      enableVibration: state.enableVibration,
    );
    savePreferences();
  }

  void setSoundEnabled(bool enabled) {
    state = NotificationPreferences(
      enablePriceAlerts: state.enablePriceAlerts,
      enableNewsAlerts: state.enableNewsAlerts,
      enableMarketAlerts: state.enableMarketAlerts,
      enablePortfolioAlerts: state.enablePortfolioAlerts,
      priceChangeThreshold: state.priceChangeThreshold,
      watchedSymbols: state.watchedSymbols,
      enableSound: enabled,
      enableVibration: state.enableVibration,
    );
    savePreferences();
  }

  void setVibrationEnabled(bool enabled) {
    state = NotificationPreferences(
      enablePriceAlerts: state.enablePriceAlerts,
      enableNewsAlerts: state.enableNewsAlerts,
      enableMarketAlerts: state.enableMarketAlerts,
      enablePortfolioAlerts: state.enablePortfolioAlerts,
      priceChangeThreshold: state.priceChangeThreshold,
      watchedSymbols: state.watchedSymbols,
      enableSound: state.enableSound,
      enableVibration: enabled,
    );
    savePreferences();
  }
}

/// Helper to show price alert
Future<void> showPriceAlert(
  WidgetRef ref, {
  required String symbol,
  required double previousPrice,
  required double currentPrice,
  required double changePercent,
}) async {
  final service = ref.read(pushNotificationServiceProvider);
  await service.showPriceAlert(
    symbol: symbol,
    previousPrice: previousPrice,
    currentPrice: currentPrice,
    changePercent: changePercent,
  );
}

/// Helper to show news alert
Future<void> showNewsAlert(
  WidgetRef ref, {
  required String symbol,
  required String newsTitle,
  required String source,
}) async {
  final service = ref.read(pushNotificationServiceProvider);
  await service.showNewsAlert(
    symbol: symbol,
    newsTitle: newsTitle,
    source: source,
  );
}

/// Helper to show market alert
Future<void> showMarketAlert(
  WidgetRef ref, {
  required String title,
  required String body,
}) async {
  final service = ref.read(pushNotificationServiceProvider);
  await service.showMarketAlert(title: title, body: body);
}

/// Helper to show portfolio update
Future<void> showPortfolioUpdate(
  WidgetRef ref, {
  required double totalValue,
  required double dayChange,
  required double dayChangePercent,
}) async {
  final service = ref.read(pushNotificationServiceProvider);
  await service.showPortfolioUpdate(
    totalValue: totalValue,
    dayChange: dayChange,
    dayChangePercent: dayChangePercent,
  );
}
