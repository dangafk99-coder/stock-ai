import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import '../models/stock.dart';
import 'cache_service.dart';

class VNStockApiService {
  static const String _baseUrl = 'https://api.vnstock.vn/v2/stock';
  static const Duration _pollInterval = Duration(minutes: 30); // Poll every 30 minutes
  static const String _lastUpdateKey = 'vnstock_last_update';
  static const String _stockDataKey = 'vnstock_stocks_data';

  static Timer? _pollTimer;
  static final StreamController<List<Stock>> _stockStreamController =
      StreamController<List<Stock>>.broadcast();

  static Stream<List<Stock>> get stockStream => _stockStreamController.stream;

  /// Initialize polling for stock data
  static void initializePolling() {
    // Fetch immediately on init
    _fetchAndCacheStocks();

    // Then setup periodic polling
    _pollTimer = Timer.periodic(_pollInterval, (_) {
      _fetchAndCacheStocks();
    });

    debugPrint('VNStock API polling initialized (every ${_pollInterval.inMinutes} minutes)');
  }

  /// Stop polling
  static void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
    debugPrint('VNStock API polling stopped');
  }

  /// Fetch VN30 stocks from API and cache locally
  static Future<void> _fetchAndCacheStocks() async {
    try {
      final stocks = await fetchVN30Stocks();

      if (stocks.isNotEmpty) {
        // Cache the data
        final stocksJson = stocks.map((s) => s.toJson()).toList();
        await CacheService.save(_stockDataKey, stocksJson);
        await CacheService.save(
          _lastUpdateKey,
          DateTime.now().toIso8601String(),
        );

        // Notify listeners via stream
        _stockStreamController.add(stocks);

        debugPrint('VNStock API: Updated ${stocks.length} stocks');
      } else {
        // If API returns empty, try loading from cache
        final cached = await getCachedStocks();
        if (cached.isNotEmpty) {
          _stockStreamController.add(cached);
          debugPrint('VNStock API: Using cached data (${cached.length} stocks)');
        }
      }
    } catch (e) {
      debugPrint('Error fetching stocks from VNStock API: $e');
      // Try to use cached data on error
      final cached = await getCachedStocks();
      if (cached.isNotEmpty) {
        _stockStreamController.add(cached);
        debugPrint('VNStock API: Fallback to cached data (${cached.length} stocks)');
      }
    }
  }

  /// Fetch VN30 stocks from API
  static Future<List<Stock>> fetchVN30Stocks() async {
    try {
      // List of VN30 stock symbols
      final vn30Symbols = [
        'ACB', 'BID', 'BVH', 'CTG', 'FPT', 'GAS', 'GVR', 'HDB',
        'HPG', 'MBB', 'MSN', 'MWG', 'PNJ', 'SAB', 'SBT', 'TCB',
        'TPB', 'VCB', 'VHM', 'VIB', 'VJC', 'VNM', 'VPB', 'VRE',
      ];

      final List<Stock> stocks = [];

      for (final symbol in vn30Symbols) {
        try {
          final stock = await fetchStockBySymbol(symbol);
          if (stock != null) {
            stocks.add(stock);
          }
        } catch (e) {
          debugPrint('Error fetching $symbol: $e');
        }
      }

      return stocks;
    } catch (e) {
      debugPrint('Error in fetchVN30Stocks: $e');
      rethrow;
    }
  }

  /// Fetch single stock data from API
  static Future<Stock?> fetchStockBySymbol(String symbol) async {
    try {
      // VNStock API endpoint for stock quote
      final url = Uri.parse('$_baseUrl/quote/$symbol.json');

      final response = await http.get(url).timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw Exception('Request timeout'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data is Map && data.containsKey('data')) {
          final stockData = data['data'] as Map<String, dynamic>;

          return Stock(
            symbol: symbol,
            name: stockData['name'] ?? symbol,
            price: _parseDouble(stockData['price']),
            change: _parseDouble(stockData['change']),
            changePercent: _parseDouble(stockData['percentChange']),
            volume: _parseDouble(stockData['volume']),
            lastUpdate: DateTime.now(),
          );
        }
      } else {
        debugPrint('API Error for $symbol: ${response.statusCode}');
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching stock $symbol: $e');
      return null;
    }
  }

  /// Fetch stock price history for technical analysis
  static Future<List<StockPrice>> fetchStockHistory({
    required String symbol,
    required int days,
  }) async {
    try {
      // VNStock API endpoint for historical data
      final url = Uri.parse(
        '$_baseUrl/bars/$symbol.json?resolution=D&limit=$days',
      );

      final response = await http.get(url).timeout(
        const Duration(seconds: 15),
        onTimeout: () => throw Exception('Request timeout'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data is Map && data.containsKey('data')) {
          final barsData = data['data'] as Map<String, dynamic>;

          if (barsData.containsKey('t') && barsData.containsKey('c')) {
            final times = (barsData['t'] as List).cast<int>();
            final closes = (barsData['c'] as List).cast<num>();
            final opens = (barsData['o'] as List).cast<num>();
            final highs = (barsData['h'] as List).cast<num>();
            final lows = (barsData['l'] as List).cast<num>();
            final volumes = (barsData['v'] as List?)?.cast<int>() ?? [];

            final List<StockPrice> prices = [];
            for (int i = 0; i < times.length; i++) {
              final date = DateTime.fromMillisecondsSinceEpoch(times[i] * 1000);
              prices.add(
                StockPrice(
                  date: date,
                  open: opens[i].toDouble(),
                  close: closes[i].toDouble(),
                  high: highs[i].toDouble(),
                  low: lows[i].toDouble(),
                  volume: i < volumes.length ? volumes[i].toDouble() : 0.0,
                ),
              );
            }

            return prices;
          }
        }
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching stock history for $symbol: $e');
      return [];
    }
  }

  /// Get cached stock data
  static Future<List<Stock>> getCachedStocks() async {
    try {
      final data = await CacheService.get(_stockDataKey);
      if (data is List) {
        return data
            .map((item) => Stock.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error loading cached stocks: $e');
      return [];
    }
  }

  /// Get last update time
  static Future<DateTime?> getLastUpdateTime() async {
    try {
      final data = await CacheService.get(_lastUpdateKey);
      if (data is String) {
        return DateTime.parse(data);
      }
      return null;
    } catch (e) {
      debugPrint('Error getting last update time: $e');
      return null;
    }
  }

  // Helper methods
  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    }
    return 0.0;
  }


  /// Cleanup
  static void dispose() {
    stopPolling();
    _stockStreamController.close();
  }
}
