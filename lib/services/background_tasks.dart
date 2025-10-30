import 'dart:async';
import 'dart:io';
import 'package:workmanager/workmanager.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';
import '../services/cache_service.dart';
import '../services/notification_service.dart';
import '../services/stock_service.dart';
import '../models/stock.dart';
import '../models/alert_rule.dart';

const String kAlertCheckTask = 'alert_check_task';

void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      WidgetsFlutterBinding.ensureInitialized();
      await CacheService.initialize();
      await NotificationService.initialize();

      // Collect symbols that have alerts configured
      final symbols = await CacheService.getAlertSymbols();
      if (symbols.isEmpty) return Future.value(true);

      // Fetch VN30 snapshot and index by symbol
      final List<Stock> stocks = await StockService.getVN30Stocks();
      final map = {for (final s in stocks) s.symbol: s};

      for (final sym in symbols) {
        final stock = map[sym];
        if (stock == null) continue;
        final rulesRaw = await CacheService.getAlerts(sym);
        final rules = rulesRaw.map((e) => AlertRule.fromJson(e)).toList();
        final triggered = _evaluate(rules, stock);
        if (triggered.isNotEmpty) {
          await NotificationService.show(
            title: 'Cảnh báo $sym',
            body: '${triggered.length} điều kiện đã đạt',
          );
        }
      }
      return Future.value(true);
    } catch (e) {
      debugPrint('Background task error: $e');
      return Future.value(true);
    }
  });
}

List<AlertRule> _evaluate(List<AlertRule> rules, Stock stock) {
  final price = stock.price;
  final changePct = stock.changePercent;
  return rules.where((r) {
    if (!r.isActive) return false;
    switch (r.type) {
      case AlertType.priceAbove:
        return price >= r.value;
      case AlertType.priceBelow:
        return price <= r.value;
      case AlertType.changeUp:
        return changePct >= r.value;
      case AlertType.changeDown:
        return changePct <= -r.value.abs();
    }
  }).toList();
}

Future<void> registerBackgroundTasks() async {
  try {
    // Workmanager only fully supported on Android
    // iOS has limitations with background execution
    if (!Platform.isAndroid) {
      debugPrint('Background tasks registration skipped (iOS)');
      return;
    }

    await Workmanager().initialize(callbackDispatcher, isInDebugMode: kDebugMode);
    await Workmanager().registerPeriodicTask(
      'alert_check',
      kAlertCheckTask,
      frequency: const Duration(minutes: 15), // Android min 15m
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingWorkPolicy.keep,
      backoffPolicy: BackoffPolicy.linear,
    );
    debugPrint('Background tasks registered successfully');
  } catch (e) {
    debugPrint('Error registering background tasks: $e');
    // Don't throw - let app continue without background tasks
  }
}