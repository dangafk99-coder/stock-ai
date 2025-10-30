import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../models/stock.dart';
import 'cache_service.dart';
import '../config/app_config.dart';
import 'package:flutter/foundation.dart';

class StockService {
  // Configurable via AppConfig and --dart-define
  static const String _baseUrl = AppConfig.apiBaseUrl;
  static const bool _useRealAPI = AppConfig.useRealAPI;
  static const List<String> vn30Symbols = [
    'VIC', 'VHM', 'VRE', 'VNM', 'SAB', 'GAS', 'CTG', 'BID', 'TCB', 'VCB',
    'MWG', 'FPT', 'MSN', 'PLX', 'POW', 'HPG', 'VPB', 'TPB', 'MBB', 'HDB',
    'ACB', 'STB', 'EIB', 'LPB', 'PDR', 'GEX', 'KDH', 'DPM', 'VJC', 'SSI'
  ];

  static const Map<String, String> stockNames = {
    'VIC': 'Vingroup',
    'VHM': 'Vinhomes',
    'VRE': 'Vincom Retail',
    'VNM': 'Vietnam Dairy',
    'SAB': 'Sabeco',
    'GAS': 'PetroVietnam Gas',
    'CTG': 'VietinBank',
    'BID': 'BIDV',
    'TCB': 'Techcombank',
    'VCB': 'Vietcombank',
    'MWG': 'Mobile World',
    'FPT': 'FPT Corporation',
    'MSN': 'Masan Group',
    'PLX': 'Petrolimex',
    'POW': 'PetroVietnam Power',
    'HPG': 'Hoa Phat Group',
    'VPB': 'VPBank',
    'TPB': 'TPBank',
    'MBB': 'Military Bank',
    'HDB': 'HD Bank',
    'ACB': 'Asia Commercial Bank',
    'STB': 'Saigon-Hanoi Bank',
    'EIB': 'Eximbank',
    'LPB': 'LienVietPostBank',
    'PDR': 'Phat Dat Real Estate',
    'GEX': 'Gelex Group',
    'KDH': 'Khang Dien House',
    'DPM': 'PetroVietnam Fertilizer',
    'VJC': 'VietJet Air',
    'SSI': 'SSI Securities',
  };

  static Future<List<Stock>> getVN30Stocks() async {
    // Try cache first
    final cachedStocks = await CacheService.getCachedStocks();
    if (cachedStocks != null && cachedStocks.isNotEmpty) {
      return cachedStocks;
    }

    if (_useRealAPI) {
      try {
        final response = await http.get(
          Uri.parse('$_baseUrl/api/stocks'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final List<dynamic> jsonData = json.decode(response.body);
          final stocks = jsonData.map((json) => Stock.fromJson(json)).toList();
          
          // Cache the result
          await CacheService.cacheStocks(stocks);
          return stocks;
        } else {
          throw Exception('Failed to load stocks: ${response.statusCode}');
        }
      } catch (e) {
        debugPrint('API Error: $e');
        // Try to return stale cache if available
        final staleCache = await _getStaleStocksCache();
        if (staleCache != null) return staleCache;
        
        // Fallback to mock data
        return _generateMockStocks();
      }
    } else {
      // Use enhanced mock data for development
      final stocks = await _generateMockStocks();
      await CacheService.cacheStocks(stocks);
      return stocks;
    }
  }

  static Future<List<Stock>> _generateMockStocks() async {
    await Future.delayed(const Duration(milliseconds: 500)); // Simulate network delay
    
    final random = Random();
    final now = DateTime.now();
    
    return vn30Symbols.map((symbol) {
      final basePrice = 20000 + random.nextDouble() * 100000; // 20k to 120k VND
      final change = (random.nextDouble() - 0.5) * 5000; // -2500 to +2500
      final changePercent = (change / basePrice) * 100;
      final volume = random.nextInt(10000000) + 100000; // 100k to 10M shares
      
      return Stock(
        symbol: symbol,
        name: stockNames[symbol] ?? symbol,
        price: basePrice,
        change: change,
        changePercent: changePercent,
        volume: volume.toDouble(),
        lastUpdate: now,
      );
    }).toList();
  }

  static Future<List<StockPrice>> getStockPriceHistory(String symbol, {int days = 60}) async {
    // Try cache first (timeframe-aware)
    final cachedPrices = await CacheService.getCachedPriceHistory(symbol, days: days);
    if (cachedPrices != null && cachedPrices.isNotEmpty) {
      return cachedPrices;
    }

    if (_useRealAPI) {
      try {
        final response = await http.get(
          Uri.parse('$_baseUrl/api/stock-history?symbol=$symbol&days=$days'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final List<dynamic> jsonData = json.decode(response.body);
          final prices = jsonData.map((json) => StockPrice.fromJson(json)).toList();
          
          // Cache the result
          await CacheService.cachePriceHistory(symbol, prices, days: days);
          return prices;
        } else {
          throw Exception('Failed to load price history: ${response.statusCode}');
        }
      } catch (e) {
        debugPrint('API Error: $e');
        // Fallback to mock data
        final prices = await _generateMockPriceHistory(symbol, days);
        await CacheService.cachePriceHistory(symbol, prices, days: days);
        return prices;
      }
    } else {
      final prices = await _generateMockPriceHistory(symbol, days);
      await CacheService.cachePriceHistory(symbol, prices, days: days);
      return prices;
    }
  }

  static Future<List<StockPrice>> _generateMockPriceHistory(String symbol, int days) async {
    await Future.delayed(const Duration(milliseconds: 300));
    
    final random = Random();
    final now = DateTime.now();
    final prices = <StockPrice>[];
    
    double currentPrice = 50000 + random.nextDouble() * 50000; // Starting price
    
    for (int i = days; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      
      // Simulate price movement with some volatility
      final change = (random.nextDouble() - 0.5) * 0.05; // ±2.5% daily change
      currentPrice *= (1 + change);
      
      final open = currentPrice * (0.98 + random.nextDouble() * 0.04);
      final close = currentPrice;
      final high = max(open, close) * (1 + random.nextDouble() * 0.03);
      final low = min(open, close) * (1 - random.nextDouble() * 0.03);
      final volume = (random.nextInt(5000000) + 500000).toDouble();
      
      prices.add(StockPrice(
        date: date,
        open: open,
        high: high,
        low: low,
        close: close,
        volume: volume,
      ));
    }
    
    return prices;
  }

  static Future<Stock?> getStockDetail(String symbol) async {
    final stocks = await getVN30Stocks();
    return stocks.firstWhere(
      (stock) => stock.symbol == symbol,
      orElse: () => throw Exception('Stock not found'),
    );
  }

  /// Get stale cache (even if expired) as last resort
  static Future<List<Stock>?> _getStaleStocksCache() async {
    return await CacheService.getStaleStocksCache();
  }
}
