import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/stock.dart';
import '../services/stock_service.dart';
import '../services/technical_analysis_service.dart';
import '../services/cache_service.dart';
import '../models/timeframe.dart';
import '../services/realtime_service.dart';
import '../services/sync_service.dart';

// Provider for VN30 stocks list (initial fetch)
final vn30StocksProvider = FutureProvider<List<Stock>>((ref) async {
  return StockService.getVN30Stocks();
});

// Stream provider for realtime updates
final vn30StocksStreamProvider = StreamProvider<List<Stock>>((ref) {
  return RealtimeService.vn30Stream();
});

// Provider for individual stock detail
final stockDetailProvider = FutureProvider.family<Stock?, String>((ref, symbol) async {
  return StockService.getStockDetail(symbol);
});

// Selected timeframe (global)
final selectedTimeframeProvider = StateProvider<Timeframe>((ref) => Timeframe.m3);

// Provider for stock price history (reacts to timeframe changes)
final stockPriceHistoryProvider = FutureProvider.family<List<StockPrice>, String>((ref, symbol) async {
  final timeframe = ref.watch(selectedTimeframeProvider);
  return StockService.getStockPriceHistory(symbol, days: timeframe.days);
});

// Provider for selected stock symbol (for navigation)
final selectedStockProvider = StateProvider<String?>((ref) => null);

// Provider for watchlist stocks
final watchlistProvider = StateNotifierProvider<WatchlistNotifier, List<String>>((ref) {
  return WatchlistNotifier();
});

// Provider for technical analysis
final technicalAnalysisProvider = FutureProvider.family<Map<String, dynamic>, String>((ref, symbol) async {
  // Try cache first
  final cachedAnalysis = await CacheService.getCachedAnalysis(symbol);
  if (cachedAnalysis != null) {
    return cachedAnalysis;
  }
  
  final prices = await StockService.getStockPriceHistory(symbol);
  final analysis = TechnicalAnalysisService.generateSignals(prices);
  
  // Cache the result
  await CacheService.cacheAnalysis(symbol, analysis);
  return analysis;
});

// Provider for RSI
final rsiProvider = FutureProvider.family<double?, String>((ref, symbol) async {
  final prices = await StockService.getStockPriceHistory(symbol);
  return TechnicalAnalysisService.calculateRSI(prices);
});

// Provider for MACD
final macdProvider = FutureProvider.family<Map<String, List<double>>, String>((ref, symbol) async {
  final prices = await StockService.getStockPriceHistory(symbol);
  return TechnicalAnalysisService.calculateMACD(prices);
});

class WatchlistNotifier extends StateNotifier<List<String>> {
  WatchlistNotifier() : super([]) {
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    final saved = await CacheService.getWatchlist();
    if (saved.isNotEmpty) {
      state = saved;
    }
    // Load from cloud if enabled
    if (SyncService.enabled) {
      final deviceId = await CacheService.getOrCreateDeviceId();
      final cloud = await SyncService.loadWatchlist(deviceId);
      if (cloud.isNotEmpty) {
        state = cloud;
        await CacheService.saveWatchlist(state);
      }
    }
  }

  Future<void> addStock(String symbol) async {
    if (!state.contains(symbol)) {
      state = [...state, symbol];
      await CacheService.saveWatchlist(state);
      if (SyncService.enabled) {
        final deviceId = await CacheService.getOrCreateDeviceId();
        await SyncService.saveWatchlist(deviceId, state);
      }
    }
  }

  Future<void> removeStock(String symbol) async {
    state = state.where((s) => s != symbol).toList();
    await CacheService.saveWatchlist(state);
    if (SyncService.enabled) {
      final deviceId = await CacheService.getOrCreateDeviceId();
      await SyncService.saveWatchlist(deviceId, state);
    }
  }

  Future<void> toggleStock(String symbol) async {
    if (state.contains(symbol)) {
      await removeStock(symbol);
    } else {
      await addStock(symbol);
    }
  }

  bool isInWatchlist(String symbol) {
    return state.contains(symbol);
  }
}
