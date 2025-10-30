import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/portfolio.dart';
import '../services/cache_service.dart';
import '../models/stock.dart';
import 'stock_providers.dart';
import '../services/sync_service.dart';

final portfolioProvider = StateNotifierProvider<PortfolioNotifier, List<Holding>>((ref) {
  return PortfolioNotifier();
});

class PortfolioNotifier extends StateNotifier<List<Holding>> {
  PortfolioNotifier() : super([]) {
    _load();
  }

  Future<void> _load() async {
    final data = await CacheService.getPortfolio();
    state = data.map((e) => Holding.fromJson(e)).toList();
  }

  Future<void> addOrUpdate(String symbol, double quantity, double averageCost) async {
    final idx = state.indexWhere((h) => h.symbol == symbol);
    if (idx >= 0) {
      final updated = state[idx].copyWith(
        quantity: state[idx].quantity + quantity,
        averageCost: ((state[idx].averageCost * state[idx].quantity) + (averageCost * quantity)) / (state[idx].quantity + quantity),
      );
      state = [...state]..[idx] = updated;
    } else {
      state = [...state, Holding(symbol: symbol, quantity: quantity, averageCost: averageCost)];
    }
    await _persist();
  }

  Future<void> edit(String symbol, double quantity, double averageCost) async {
    final idx = state.indexWhere((h) => h.symbol == symbol);
    if (idx >= 0) {
      state = [...state]..[idx] = Holding(symbol: symbol, quantity: quantity, averageCost: averageCost);
      await _persist();
    }
  }

  Future<void> remove(String symbol) async {
    state = state.where((h) => h.symbol != symbol).toList();
    await _persist();
  }

  Future<void> _persist() async {
    await CacheService.savePortfolio(state.map((e) => e.toJson()).toList());
    if (SyncService.enabled) {
      final deviceId = await CacheService.getOrCreateDeviceId();
      await SyncService.savePortfolio(deviceId, state.map((e) => e.toJson()).toList());
    }
  }
}

// Computed portfolio metrics using latest prices from list provider
final portfolioMetricsProvider = Provider((ref) {
  final holdings = ref.watch(portfolioProvider);
  final stocksAsync = ref.watch(vn30StocksProvider);
  double marketValue = 0;
  double cost = 0;
  Map<String, double> prices = const {};
  if (stocksAsync is AsyncData<List<Stock>>) {
    prices = {for (var s in stocksAsync.value) s.symbol: s.price};
    for (final h in holdings) {
      final p = prices[h.symbol] ?? 0.0;
      marketValue += p * h.quantity;
      cost += h.averageCost * h.quantity;
    }
  } else {
    for (final h in holdings) {
      marketValue += 0.0;
      cost += h.averageCost * h.quantity;
    }
  }
  final pnl = marketValue - cost;
  final pnlPct = cost > 0 ? pnl / cost : 0.0;
  return {
    'marketValue': marketValue,
    'cost': cost,
    'pnl': pnl,
    'pnlPct': pnlPct,
    'prices': prices,
  };
});