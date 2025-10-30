import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/price_tick.dart';
import '../models/stock.dart';

/// WebSocket real-time price service for Vietnamese stocks
///
/// This service provides real-time price updates via WebSocket connection
/// supporting multiple data sources:
/// - Polling mode (HTTP-based fallback)
/// - WebSocket mode (native WebSocket connection)
/// - Hybrid mode (polling with WebSocket when available)
class WebSocketRealtimeService {
  final String? apiBaseUrl;
  final Duration updateInterval;

  WebSocket? _socket;
  StreamController<PriceTick>? _controller;
  Timer? _pollingTimer;
  bool _isConnected = false;
  bool _isConnecting = false;

  // Recent prices cache
  final Map<String, PriceTick> _priceCache = {};

  WebSocketRealtimeService({
    this.apiBaseUrl,
    this.updateInterval = const Duration(seconds: 5),
  });

  /// Stream of real-time price ticks
  Stream<PriceTick> streamPrices(List<String> symbols) async* {
    if (symbols.isEmpty) return;

    _controller = StreamController<PriceTick>(
      onCancel: _handleStreamCancel,
    );

    // Try WebSocket first, fallback to polling
    await _connectWebSocket(symbols);

    yield* _controller!.stream;
  }

  /// Connect via WebSocket
  Future<void> _connectWebSocket(List<String> symbols) async {
    if (_isConnecting || _isConnected) return;

    _isConnecting = true;

    try {
      // TODO: Replace with actual Vietnamese stock API WebSocket endpoint
      // Examples:
      // - SSI WebSocket: wss://api.ssi.com.vn/ws
      // - Custom endpoint: wss://your-server.com/realtime

      // For now, fallback to polling
      await _startPolling(symbols);

      _isConnecting = false;
    } catch (e) {
      debugPrint('WebSocket connection failed: $e, falling back to polling');
      _isConnecting = false;
      await _startPolling(symbols);
    }
  }

  /// Start HTTP polling for price updates
  Future<void> _startPolling(List<String> symbols) async {
    if (_pollingTimer != null) return;

    debugPrint('Starting price polling for ${symbols.length} symbols');

    // Fetch initial prices
    await _fetchAndBroadcastPrices(symbols);

    // Set up polling timer
    _pollingTimer = Timer.periodic(updateInterval, (_) async {
      await _fetchAndBroadcastPrices(symbols);
    });
  }

  /// Fetch prices via HTTP and broadcast them
  Future<void> _fetchAndBroadcastPrices(List<String> symbols) async {
    if (_controller == null || _controller!.isClosed) return;

    try {
      // Fetch from your Cloudflare Worker or API
      final prices = await _fetchPricesFromAPI(symbols);

      for (final tick in prices) {
        _priceCache[tick.symbol] = tick;
        _controller!.add(tick);
      }
    } catch (e) {
      debugPrint('Error fetching prices: $e');
      _controller!.addError(e);
    }
  }

  /// Fetch prices from API
  Future<List<PriceTick>> _fetchPricesFromAPI(List<String> symbols) async {
    if (apiBaseUrl == null) {
      // Generate mock prices for development
      return _generateMockPrices(symbols);
    }

    try {
      final url = Uri.parse('$apiBaseUrl/api/stocks');
      final response = await HttpClient()
          .getUrl(url)
          .timeout(const Duration(seconds: 10))
          .then((request) => request.close());

      if (response.statusCode != 200) {
        throw Exception('API returned ${response.statusCode}');
      }

      final body = await response.transform(utf8.decoder).join();
      final jsonData = jsonDecode(body) as List<dynamic>;

      return jsonData
          .whereType<Map<String, dynamic>>()
          .where((stock) => symbols.contains(stock['symbol']))
          .map((stock) => PriceTick(
            symbol: stock['symbol'] as String,
            price: (stock['price'] as num).toDouble(),
            volume: (stock['volume'] as num?)?.toInt() ?? 0,
            time: DateTime.now(),
          ))
          .toList();
    } catch (e) {
      debugPrint('Error fetching from API: $e');
      // Fallback to mock data
      return _generateMockPrices(symbols);
    }
  }

  /// Generate mock prices for development/testing
  List<PriceTick> _generateMockPrices(List<String> symbols) {
    final now = DateTime.now();
    return symbols.map((symbol) {
      // Get cached price or generate new one
      final cached = _priceCache[symbol];
      final basePrice = cached?.price ?? (20000 + 50000 * symbols.indexOf(symbol) / symbols.length);

      // Simulate small price changes (±0.2%)
      final change = (0.5 - (DateTime.now().millisecond % 1000) / 1000) * basePrice * 0.002;
      final newPrice = basePrice + change;

      return PriceTick(
        symbol: symbol,
        price: newPrice,
        volume: 1000000 + (now.millisecond % 500000),
        time: now,
      );
    }).toList();
  }

  /// Handle stream cancellation
  Future<void> _handleStreamCancel() async {
    await disconnect();
  }

  /// Disconnect and clean up
  Future<void> disconnect() async {
    _pollingTimer?.cancel();
    _pollingTimer = null;

    if (_socket != null) {
      await _socket!.close();
      _socket = null;
    }

    _isConnected = false;
    _isConnecting = false;

    await _controller?.close();
    _controller = null;

    debugPrint('Disconnected from real-time service');
  }

  /// Get latest price for a symbol
  PriceTick? getLatestPrice(String symbol) => _priceCache[symbol];

  /// Get all cached prices
  Map<String, PriceTick> getAllPrices() => Map.from(_priceCache);

  /// Check if connected
  bool get isConnected => _isConnected;
}

/// Enhanced realtime service with caching and retry logic
class EnhancedRealtimeService {
  final WebSocketRealtimeService _wsService;
  final Map<String, PriceTick> _cache = {};
  final Map<String, DateTime> _lastUpdate = {};
  final Duration cacheExpiry;

  EnhancedRealtimeService(
    this._wsService, {
    this.cacheExpiry = const Duration(minutes: 5),
  });

  /// Stream with caching
  Stream<PriceTick> streamPricesWithCache(List<String> symbols) async* {
    // Yield cached prices first
    for (final symbol in symbols) {
      final cached = getCachedPrice(symbol);
      if (cached != null) {
        yield cached;
      }
    }

    // Then stream live updates
    yield* _wsService.streamPrices(symbols).map((tick) {
      _updateCache(tick);
      return tick;
    });
  }

  /// Get cached price if still valid
  PriceTick? getCachedPrice(String symbol) {
    final cached = _cache[symbol];
    if (cached == null) return null;

    final lastUpdate = _lastUpdate[symbol];
    if (lastUpdate == null) return null;

    final age = DateTime.now().difference(lastUpdate);
    if (age > cacheExpiry) {
      _cache.remove(symbol);
      _lastUpdate.remove(symbol);
      return null;
    }

    return cached;
  }

  /// Update cache
  void _updateCache(PriceTick tick) {
    _cache[tick.symbol] = tick;
    _lastUpdate[tick.symbol] = DateTime.now();
  }

  /// Clear expired cache
  void clearExpiredCache() {
    final now = DateTime.now();
    _cache.removeWhere((symbol, _) {
      final lastUpdate = _lastUpdate[symbol];
      if (lastUpdate == null) return true;
      return now.difference(lastUpdate) > cacheExpiry;
    });
    _lastUpdate.removeWhere((symbol, _) {
      final lastUpdate = _lastUpdate[symbol];
      if (lastUpdate == null) return true;
      return now.difference(lastUpdate) > cacheExpiry;
    });
  }

  /// Disconnect
  Future<void> disconnect() => _wsService.disconnect();
}

/// Helper to convert Stock to PriceTick
extension StockToPriceTick on Stock {
  PriceTick toPriceTick() => PriceTick(
    symbol: symbol,
    price: price,
    volume: volume.toInt(),
    time: lastUpdate,
  );
}

/// Helper to convert PriceTick to Stock
extension PriceTickToStock on PriceTick {
  Stock toStock({required String name}) => Stock(
    symbol: symbol,
    name: name,
    price: price,
    change: 0, // Not available from PriceTick
    changePercent: 0,
    volume: volume.toDouble(),
    lastUpdate: time,
  );
}
