import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:math';
import '../models/alert_rule.dart';
import '../services/cache_service.dart';
import '../models/stock.dart';

final alertsProvider = StateNotifierProvider.family<AlertsNotifier, List<AlertRule>, String>((ref, symbol) {
  return AlertsNotifier(symbol);
});

class AlertsNotifier extends StateNotifier<List<AlertRule>> {
  final String symbol;
  AlertsNotifier(this.symbol) : super([]) {
    _load();
  }

  Future<void> _load() async {
    final list = await CacheService.getAlerts(symbol);
    state = list.map((e) => AlertRule.fromJson(e)).toList();
  }

  Future<void> addAlert({required AlertType type, required double value}) async {
    final rand = Random();
    final id = '${DateTime.now().millisecondsSinceEpoch}-${rand.nextInt(0x7fffffff).toRadixString(16)}';
    final rule = AlertRule(
      id: id,
      symbol: symbol,
      type: type,
      value: value,
      isActive: true,
      createdAt: DateTime.now(),
    );
    state = [...state, rule];
    await _persist();
  }

  Future<void> toggleActive(String id) async {
    state = state.map((r) => r.id == id ? AlertRule(
      id: r.id,
      symbol: r.symbol,
      type: r.type,
      value: r.value,
      isActive: !r.isActive,
      createdAt: r.createdAt,
      triggeredAt: r.triggeredAt,
    ) : r).toList();
    await _persist();
  }

  Future<void> remove(String id) async {
    state = state.where((r) => r.id != id).toList();
    await _persist();
  }

  Future<void> markTriggered(String id) async {
    state = state.map((r) => r.id == id ? AlertRule(
      id: r.id,
      symbol: r.symbol,
      type: r.type,
      value: r.value,
      isActive: false,
      createdAt: r.createdAt,
      triggeredAt: DateTime.now(),
    ) : r).toList();
    await _persist();
  }

  Future<void> _persist() async {
    await CacheService.saveAlerts(symbol, state.map((r) => r.toJson()).toList());
  }

  // Return list of triggered rule IDs based on current stock data
  List<AlertRule> evaluate(Stock stock) {
    final price = stock.price;
    final changePct = stock.changePercent;
    return state.where((r) {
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
}