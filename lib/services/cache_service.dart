import 'dart:convert';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/foundation.dart';
import '../models/stock.dart';

class CacheService {
  static const String _stocksBoxName = 'stocks_cache';
  static const String _pricesBoxName = 'prices_cache';
  static const String _analysisBoxName = 'analysis_cache';
  static const String _prefsBoxName = 'prefs_cache';
  static const String _fundamentalsPrefix = 'fundamentals_';
  static const String _factorsPrefix = 'factors_';
  
  static Box<String>? _stocksBox;
  static Box<String>? _pricesBox;
  static Box<String>? _analysisBox;
  static Box<String>? _prefsBox;
  static const String _deviceIdKey = 'device_id';
  
  /// Initialize Hive and open boxes
  static Future<void> initialize() async {
    await Hive.initFlutter();
    
    _stocksBox = await Hive.openBox<String>(_stocksBoxName);
    _pricesBox = await Hive.openBox<String>(_pricesBoxName);
    _analysisBox = await Hive.openBox<String>(_analysisBoxName);
    _prefsBox = await Hive.openBox<String>(_prefsBoxName);
  }

  static Future<String> getOrCreateDeviceId() async {
    if (_prefsBox == null) return 'unknown-device';
    var id = _prefsBox!.get(_deviceIdKey);
    if (id == null || id.isEmpty) {
      id = '${DateTime.now().millisecondsSinceEpoch}-${DateTime.now().microsecondsSinceEpoch}';
      await _prefsBox!.put(_deviceIdKey, id);
    }
    return id;
  }

  /// Cache VN30 stocks list
  static Future<void> cacheStocks(List<Stock> stocks) async {
    if (_stocksBox == null) return;
    
    final jsonString = json.encode(stocks.map((s) => s.toJson()).toList());
    await _stocksBox!.put('vn30_stocks', jsonString);
    await _stocksBox!.put('vn30_stocks_timestamp', DateTime.now().millisecondsSinceEpoch.toString());
  }

  /// Get cached VN30 stocks
  static Future<List<Stock>?> getCachedStocks() async {
    if (_stocksBox == null) return null;
    
    final jsonString = _stocksBox!.get('vn30_stocks');
    final timestampString = _stocksBox!.get('vn30_stocks_timestamp');
    
    if (jsonString == null || timestampString == null) return null;
    
    // Check if cache is still valid (5 minutes)
    final timestamp = int.tryParse(timestampString) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final cacheAge = Duration(milliseconds: now - timestamp);
    
    if (cacheAge.inMinutes > 5) return null; // Cache expired
    
    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList.map((json) => Stock.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error parsing cached stocks: $e');
      return null;
    }
  }

  /// Cache stock price history
  static Future<void> cachePriceHistory(String symbol, List<StockPrice> prices, {int? days}) async {
    if (_pricesBox == null) return;
    final keySuffix = days != null ? '_prices_$days' : '_prices_default';
    final jsonString = json.encode(prices.map((p) => p.toJson()).toList());
    await _pricesBox!.put('$symbol$keySuffix', jsonString);
    await _pricesBox!.put('$symbol${keySuffix}_timestamp', DateTime.now().millisecondsSinceEpoch.toString());
  }

  /// Get cached price history
  static Future<List<StockPrice>?> getCachedPriceHistory(String symbol, {int? days}) async {
    if (_pricesBox == null) return null;
    final keySuffix = days != null ? '_prices_$days' : '_prices_default';
    final jsonString = _pricesBox!.get('$symbol$keySuffix');
    final timestampString = _pricesBox!.get('$symbol${keySuffix}_timestamp');
    
    if (jsonString == null || timestampString == null) return null;
    
    // Check if cache is still valid (30 minutes)
    final timestamp = int.tryParse(timestampString) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final cacheAge = Duration(milliseconds: now - timestamp);
    
    if (cacheAge.inMinutes > 30) return null; // Cache expired
    
    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList.map((json) => StockPrice.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error parsing cached price history: $e');
      return null;
    }
  }

  /// Cache technical analysis results
  static Future<void> cacheAnalysis(String symbol, Map<String, dynamic> analysis) async {
    if (_analysisBox == null) return;
    
    final jsonString = json.encode(analysis);
    await _analysisBox!.put('${symbol}_analysis', jsonString);
    await _analysisBox!.put('${symbol}_analysis_timestamp', DateTime.now().millisecondsSinceEpoch.toString());
  }

  /// Get cached technical analysis
  static Future<Map<String, dynamic>?> getCachedAnalysis(String symbol) async {
    if (_analysisBox == null) return null;
    
    final jsonString = _analysisBox!.get('${symbol}_analysis');
    final timestampString = _analysisBox!.get('${symbol}_analysis_timestamp');
    
    if (jsonString == null || timestampString == null) return null;
    
    // Check if cache is still valid (15 minutes)
    final timestamp = int.tryParse(timestampString) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final cacheAge = Duration(milliseconds: now - timestamp);
    
    if (cacheAge.inMinutes > 15) return null; // Cache expired
    
    try {
      return json.decode(jsonString);
    } catch (e) {
      debugPrint('Error parsing cached analysis: $e');
      return null;
    }
  }

  /// Check if device is offline (no network connectivity)
  static bool get isOffline => _offlineMode;
  static bool _offlineMode = false;
  
  static void setOfflineMode(bool offline) {
    _offlineMode = offline;
  }

  /// Cache fundamentals
  static Future<void> cacheFundamentals(dynamic fundamentals) async {
    if (_prefsBox == null) return;
    try {
      final jsonString = json.encode(fundamentals.toJson());
      await _prefsBox!.put('$_fundamentalsPrefix${fundamentals.symbol}', jsonString);
      await _prefsBox!.put('$_fundamentalsPrefix${fundamentals.symbol}_timestamp', DateTime.now().millisecondsSinceEpoch.toString());
    } catch (_) {}
  }

  static Future<dynamic> getCachedFundamentals(String symbol) async {
    if (_prefsBox == null) return null;
    final jsonString = _prefsBox!.get('$_fundamentalsPrefix$symbol');
    final ts = _prefsBox!.get('$_fundamentalsPrefix${symbol}_timestamp');
    if (jsonString == null || ts == null) return null;
    // 1 day cache
    final timestamp = int.tryParse(ts) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (Duration(milliseconds: now - timestamp).inHours > 24) return null;
    try {
      final map = json.decode(jsonString) as Map<String, dynamic>;
      return map; // services will reconstruct
    } catch (_) {
      return null;
    }
  }

  /// Cache factor scores
  static Future<void> cacheFactors(dynamic factorScores) async {
    if (_prefsBox == null) return;
    try {
      final jsonString = json.encode(factorScores.toJson());
      await _prefsBox!.put('$_factorsPrefix${factorScores.symbol}', jsonString);
      await _prefsBox!.put('$_factorsPrefix${factorScores.symbol}_timestamp', DateTime.now().millisecondsSinceEpoch.toString());
    } catch (_) {}
  }

  static Future<dynamic> getCachedFactors(String symbol) async {
    if (_prefsBox == null) return null;
    final jsonString = _prefsBox!.get('$_factorsPrefix$symbol');
    final ts = _prefsBox!.get('$_factorsPrefix${symbol}_timestamp');
    if (jsonString == null || ts == null) return null;
    // 2 hours cache
    final timestamp = int.tryParse(ts) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (Duration(milliseconds: now - timestamp).inMinutes > 120) return null;
    try {
      final map = json.decode(jsonString) as Map<String, dynamic>;
      return map; // services will reconstruct
    } catch (_) {
      return null;
    }
  }

  /// Clear all caches
  static Future<void> clearAllCache() async {
    await _stocksBox?.clear();
    await _pricesBox?.clear();
    await _analysisBox?.clear();
    await _prefsBox?.clear();
  }

  /// Clear expired cache entries
  static Future<void> clearExpiredCache() async {
    if (_stocksBox != null) {
      await _clearExpiredEntries(_stocksBox!, 'vn30_stocks', 5);
    }
    
    if (_pricesBox != null) {
      await _clearExpiredEntries(_pricesBox!, '_prices', 30);
    }
    
    if (_analysisBox != null) {
      await _clearExpiredEntries(_analysisBox!, '_analysis', 15);
    }
  }

  static Future<void> _clearExpiredEntries(Box<String> box, String keySuffix, int maxAgeMinutes) async {
    final keys = box.keys.where((key) => key.toString().contains(keySuffix)).toList();
    
    for (final key in keys) {
      final timestampKey = '${key}_timestamp';
      final timestampString = box.get(timestampKey);
      
      if (timestampString != null) {
        final timestamp = int.tryParse(timestampString) ?? 0;
        final now = DateTime.now().millisecondsSinceEpoch;
        final cacheAge = Duration(milliseconds: now - timestamp);
        
        if (cacheAge.inMinutes > maxAgeMinutes) {
          await box.delete(key);
          await box.delete(timestampKey);
        }
      }
    }
  }

  /// Get cache statistics
  static Map<String, int> getCacheStats() {
    return {
      'stocks_entries': _stocksBox?.length ?? 0,
      'prices_entries': _pricesBox?.length ?? 0,
      'analysis_entries': _analysisBox?.length ?? 0,
      'prefs_entries': _prefsBox?.length ?? 0,
    };
  }

  /// Portfolio persistence
  static Future<void> savePortfolio(List<Map<String, dynamic>> holdings) async {
    if (_prefsBox == null) return;
    await _prefsBox!.put('portfolio_holdings', json.encode(holdings));
  }

  static Future<List<Map<String, dynamic>>> getPortfolio() async {
    if (_prefsBox == null) return [];
    final jsonString = _prefsBox!.get('portfolio_holdings');
    if (jsonString == null) return [];
    try {
      final List<dynamic> list = json.decode(jsonString);
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) {
      debugPrint('Error parsing portfolio: $e');
      return [];
    }
  }

  /// Get stale cache without time check (emergency fallback)
  static Future<List<Stock>?> getStaleStocksCache() async {
    if (_stocksBox == null) return null;
    
    final jsonString = _stocksBox!.get('vn30_stocks');
    if (jsonString == null) return null;
    
    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList.map((json) => Stock.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error parsing stale stocks cache: $e');
      return null;
    }
  }

  /// Alerts persistence
  static Future<void> saveAlerts(String symbol, List<Map<String, dynamic>> rules) async {
    if (_prefsBox == null) return;
    await _prefsBox!.put('alerts_$symbol', json.encode(rules));
  }

  static Future<List<Map<String, dynamic>>> getAlerts(String symbol) async {
    if (_prefsBox == null) return [];
    final jsonString = _prefsBox!.get('alerts_$symbol');
    if (jsonString == null) return [];
    try {
      final List<dynamic> list = json.decode(jsonString);
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  /// List symbols that have alerts configured
  static Future<List<String>> getAlertSymbols() async {
    if (_prefsBox == null) return [];
    final keys = _prefsBox!.keys.map((e) => e.toString());
    final symbols = <String>{};
    for (final k in keys) {
      if (k.startsWith('alerts_') && !k.endsWith('_timestamp')) {
        final sym = k.substring('alerts_'.length);
        if (sym.isNotEmpty) symbols.add(sym);
      }
    }
    return symbols.toList();
  }

  /// Generic save method for any JSON-serializable data
  static Future<void> save(String key, dynamic jsonData) async {
    if (_prefsBox == null) return;
    try {
      final jsonString = json.encode(jsonData);
      await _prefsBox!.put(key, jsonString);
    } catch (e) {
      debugPrint('Error saving data with key $key: $e');
    }
  }

  /// Generic get method for any JSON-serializable data
  static Future<dynamic> get(String key) async {
    if (_prefsBox == null) return null;
    try {
      final jsonString = _prefsBox!.get(key);
      if (jsonString == null) return null;
      return json.decode(jsonString);
    } catch (e) {
      debugPrint('Error getting data with key $key: $e');
      return null;
    }
  }

  /// Save watchlist symbols
  static Future<void> saveWatchlist(List<String> symbols) async {
    if (_prefsBox == null) return;
    await _prefsBox!.put('watchlist', json.encode(symbols));
  }

  /// Get watchlist symbols
  static Future<List<String>> getWatchlist() async {
    if (_prefsBox == null) return [];
    final jsonString = _prefsBox!.get('watchlist');
    if (jsonString == null) return [];
    try {
      final List<dynamic> list = json.decode(jsonString);
      return list.map((e) => e.toString()).toList();
    } catch (_) {
      return [];
    }
  }
}
