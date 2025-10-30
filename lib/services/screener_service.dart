import 'package:flutter/foundation.dart';
import '../models/stock.dart';
import '../models/stock_screener.dart';
import 'cache_service.dart';

class ScreenerService {
  static const String _kScreenersKey = 'screeners';

  /// Apply filter to a list of stocks
  static List<Stock> applyFilter(
    List<Stock> stocks,
    ScreenerFilter filter,
  ) {
    var filtered = stocks;

    // Filter by price range
    if (filter.minPrice != null) {
      filtered = filtered.where((s) => s.price >= filter.minPrice!).toList();
    }
    if (filter.maxPrice != null) {
      filtered = filtered.where((s) => s.price <= filter.maxPrice!).toList();
    }

    // Filter by change percentage
    if (filter.minChange != null) {
      filtered =
          filtered.where((s) => s.changePercent >= filter.minChange!).toList();
    }
    if (filter.maxChange != null) {
      filtered =
          filtered.where((s) => s.changePercent <= filter.maxChange!).toList();
    }

    // Filter by volume
    if (filter.minVolume != null) {
      filtered =
          filtered.where((s) => s.volume >= filter.minVolume!).toList();
    }

    // Sort the results
    _sortStocks(filtered, filter.sortBy, filter.sortAscending);

    return filtered;
  }

  /// Sort stocks by specified criteria
  static void _sortStocks(
    List<Stock> stocks,
    String sortBy,
    bool sortAscending,
  ) {
    switch (sortBy) {
      case 'price':
        stocks.sort((a, b) => sortAscending
            ? a.price.compareTo(b.price)
            : b.price.compareTo(a.price));
        break;
      case 'change':
        stocks.sort((a, b) => sortAscending
            ? a.changePercent.compareTo(b.changePercent)
            : b.changePercent.compareTo(a.changePercent));
        break;
      case 'volume':
        stocks.sort((a, b) => sortAscending
            ? a.volume.compareTo(b.volume)
            : b.volume.compareTo(a.volume));
        break;
      case 'symbol':
      default:
        stocks.sort((a, b) => sortAscending
            ? a.symbol.compareTo(b.symbol)
            : b.symbol.compareTo(a.symbol));
        break;
    }
  }

  /// Get all saved screeners for a user
  static Future<List<ScreenerFilter>> getScreeners(String userId) async {
    try {
      final data = await CacheService.get('${_kScreenersKey}_$userId');
      if (data == null) {
        // Return default screeners if none exist
        return _getDefaultScreeners();
      }

      if (data is List) {
        return data
            .map((item) => ScreenerFilter.fromJson(item as Map<String, dynamic>))
            .toList();
      }

      return _getDefaultScreeners();
    } catch (e) {
      debugPrint('Error loading screeners: $e');
      return _getDefaultScreeners();
    }
  }

  /// Get all active screeners for a user
  static Future<List<ScreenerFilter>> getActiveScreeners(String userId) async {
    final screeners = await getScreeners(userId);
    return screeners.where((s) => s.isActive).toList();
  }

  /// Save or update a screener
  static Future<bool> saveScreener(
    String userId,
    ScreenerFilter screener,
  ) async {
    try {
      final screeners = await getScreeners(userId);
      final index = screeners.indexWhere((s) => s.id == screener.id);

      if (index >= 0) {
        screeners[index] = screener;
      } else {
        screeners.add(screener);
      }

      await _saveScreeners(userId, screeners);
      return true;
    } catch (e) {
      debugPrint('Error saving screener: $e');
      return false;
    }
  }

  /// Delete a screener
  static Future<bool> deleteScreener(
    String userId,
    String screenerId,
  ) async {
    try {
      final screeners = await getScreeners(userId);
      screeners.removeWhere((s) => s.id == screenerId);
      await _saveScreeners(userId, screeners);
      return true;
    } catch (e) {
      debugPrint('Error deleting screener: $e');
      return false;
    }
  }

  /// Get a specific screener
  static Future<ScreenerFilter?> getScreener(
    String userId,
    String screenerId,
  ) async {
    try {
      final screeners = await getScreeners(userId);
      return screeners.firstWhere(
        (s) => s.id == screenerId,
        orElse: () => ScreenerFilter.gainersScreener(),
      );
    } catch (e) {
      debugPrint('Error getting screener: $e');
      return null;
    }
  }

  // Private helpers
  static List<ScreenerFilter> _getDefaultScreeners() {
    return [
      ScreenerFilter.gainersScreener(),
      ScreenerFilter.losersScreener(),
      ScreenerFilter.highVolumeScreener(),
    ];
  }

  static Future<void> _saveScreeners(
    String userId,
    List<ScreenerFilter> screeners,
  ) async {
    try {
      final jsonData = screeners.map((s) => s.toJson()).toList();
      await CacheService.save('${_kScreenersKey}_$userId', jsonData);
    } catch (e) {
      debugPrint('Error saving screeners: $e');
    }
  }
}
