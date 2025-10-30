import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../models/price_tick.dart';
import '../services/websocket_realtime_service.dart';

/// WebSocket real-time service provider
final webSocketServiceProvider =
    Provider<WebSocketRealtimeService>((ref) {
  return WebSocketRealtimeService(
    apiBaseUrl: AppConfig.useRealAPI ? AppConfig.apiBaseUrl : null,
    updateInterval: const Duration(seconds: 5),
  );
});

/// Enhanced real-time service with caching
final enhancedRealtimeServiceProvider =
    Provider<EnhancedRealtimeService>((ref) {
  final wsService = ref.watch(webSocketServiceProvider);
  return EnhancedRealtimeService(
    wsService,
    cacheExpiry: const Duration(minutes: 5),
  );
});

/// Subscribed symbols provider
final subscribedSymbolsProvider = StateProvider<List<String>>((ref) => []);

/// Real-time price stream
final realtimePriceStreamProvider =
    StreamProvider.autoDispose<PriceTick>((ref) {
  final service = ref.watch(enhancedRealtimeServiceProvider);
  final symbols = ref.watch(subscribedSymbolsProvider);

  if (symbols.isEmpty) {
    return const Stream.empty();
  }

  return service.streamPricesWithCache(symbols);
});

/// Latest prices for all subscribed symbols
final latestRealtimePricesProvider =
    StateNotifierProvider.autoDispose<LatestPricesNotifier, Map<String, PriceTick>>(
  (ref) {
    final notifier = LatestPricesNotifier();

    // Listen to price stream and update cache
    ref.listen<AsyncValue<PriceTick>>(realtimePriceStreamProvider, (prev, next) {
      next.whenData((tick) {
        notifier.update(tick);
      });
    });

    // Cleanup on dispose
    ref.onDispose(() {
      notifier.reset();
    });

    return notifier;
  },
);

/// Latest price for a specific symbol
final priceForSymbolProvider = Provider.autoDispose.family<double?, String>((ref, symbol) {
  final prices = ref.watch(latestRealtimePricesProvider);
  return prices[symbol]?.price;
});

/// Price change from cache (requires previous price to be stored)
final priceChangeProvider =
    Provider.autoDispose<(double change, double changePercent)?>(
  (ref) {
    // This would need additional state to track previous prices
    // For now, return null
    return null;
  },
);

/// State notifier for managing latest prices
class LatestPricesNotifier extends StateNotifier<Map<String, PriceTick>> {
  LatestPricesNotifier() : super({});

  void update(PriceTick tick) {
    state = {...state, tick.symbol: tick};
  }

  void reset() {
    state = {};
  }

  PriceTick? getPrice(String symbol) => state[symbol];

  Map<String, PriceTick> getAllPrices() => Map.from(state);
}

/// Hook to subscribe to symbols for real-time updates
final subscribeToSymbolsProvider =
    FutureProvider.autoDispose.family<void, List<String>>((ref, symbols) async {
  ref.watch(subscribedSymbolsProvider.notifier).state = symbols;
});

/// Connection status provider
final realtimeConnectionStatusProvider =
    StateNotifierProvider<ConnectionStatusNotifier, RealtimeConnectionStatus>(
  (ref) => ConnectionStatusNotifier(),
);

/// Connection status model
class RealtimeConnectionStatus {
  final bool isConnected;
  final bool isConnecting;
  final String? error;
  final DateTime? lastUpdate;

  RealtimeConnectionStatus({
    this.isConnected = false,
    this.isConnecting = false,
    this.error,
    this.lastUpdate,
  });

  RealtimeConnectionStatus copyWith({
    bool? isConnected,
    bool? isConnecting,
    String? error,
    DateTime? lastUpdate,
  }) {
    return RealtimeConnectionStatus(
      isConnected: isConnected ?? this.isConnected,
      isConnecting: isConnecting ?? this.isConnecting,
      error: error ?? this.error,
      lastUpdate: lastUpdate ?? this.lastUpdate,
    );
  }
}

/// Connection status notifier
class ConnectionStatusNotifier
    extends StateNotifier<RealtimeConnectionStatus> {
  ConnectionStatusNotifier()
      : super(RealtimeConnectionStatus());

  void setConnecting() {
    state = state.copyWith(
      isConnecting: true,
      error: null,
    );
  }

  void setConnected() {
    state = state.copyWith(
      isConnected: true,
      isConnecting: false,
      error: null,
      lastUpdate: DateTime.now(),
    );
  }

  void setDisconnected() {
    state = state.copyWith(
      isConnected: false,
      isConnecting: false,
    );
  }

  void setError(String error) {
    state = state.copyWith(
      isConnected: false,
      isConnecting: false,
      error: error,
    );
  }
}

/// Subscribe to real-time updates for a list of symbols
Future<void> subscribeToRealtimePrices(
  WidgetRef ref,
  List<String> symbols,
) async {
  ref.read(subscribedSymbolsProvider.notifier).state = symbols;
}

/// Unsubscribe from real-time updates
Future<void> unsubscribeFromRealtimePrices(WidgetRef ref) async {
  ref.read(subscribedSymbolsProvider.notifier).state = [];
}
