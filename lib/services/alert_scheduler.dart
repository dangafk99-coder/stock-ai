import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/stock_service.dart';
import '../services/notification_service.dart';
import '../providers/alerts_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef Reader = T Function<T>(ProviderListenable<T>);
class AlertScheduler {
  static Timer? _timer;
  static void start(Reader read, {Duration interval = const Duration(seconds: 60)}) {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) async {
      try {
        final stocks = await StockService.getVN30Stocks();
        final bySymbol = {for (final s in stocks) s.symbol: s};
        for (final entry in bySymbol.entries) {
          final notifier = read(alertsProvider(entry.key).notifier);
          final triggered = notifier.evaluate(entry.value);
          if (triggered.isNotEmpty) {
            await NotificationService.show(
              title: 'Cảnh báo ${entry.key}',
              body: '${triggered.length} điều kiện đã đạt',
            );
            for (final r in triggered) {
              await notifier.markTriggered(r.id);
            }
          }
        }
      } catch (e) {
        debugPrint('AlertScheduler error: $e');
      }
    });
  }

  static void stop() { _timer?.cancel(); }
}