import 'package:flutter/foundation.dart';
import '../models/stock_comparison.dart';
import '../models/stock.dart';
import 'cache_service.dart';

class ComparisonService {
  static const String _kComparisonsKey = 'comparisons';

  /// Get all comparisons for a user
  static Future<List<StockComparison>> getComparisons(String userId) async {
    try {
      final data = await CacheService.get('${_kComparisonsKey}_$userId');
      if (data == null) {
        return [];
      }

      if (data is List) {
        return data
            .map((item) =>
                StockComparison.fromJson(item as Map<String, dynamic>))
            .toList();
      }

      return [];
    } catch (e) {
      debugPrint('Error loading comparisons: $e');
      return [];
    }
  }

  /// Get a specific comparison
  static Future<StockComparison?> getComparison(
    String userId,
    String comparisonId,
  ) async {
    try {
      final comparisons = await getComparisons(userId);
      return comparisons.firstWhere(
        (c) => c.id == comparisonId,
        orElse: () => StockComparison(
          id: '',
          name: '',
          symbols: [],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
    } catch (e) {
      debugPrint('Error getting comparison: $e');
      return null;
    }
  }

  /// Create a new comparison
  static Future<bool> createComparison(
    String userId,
    StockComparison comparison,
  ) async {
    try {
      final comparisons = await getComparisons(userId);
      comparisons.add(comparison);
      await _saveComparisons(userId, comparisons);
      return true;
    } catch (e) {
      debugPrint('Error creating comparison: $e');
      return false;
    }
  }

  /// Update a comparison
  static Future<bool> updateComparison(
    String userId,
    StockComparison comparison,
  ) async {
    try {
      final comparisons = await getComparisons(userId);
      final index = comparisons.indexWhere((c) => c.id == comparison.id);

      if (index >= 0) {
        comparisons[index] = comparison;
        await _saveComparisons(userId, comparisons);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error updating comparison: $e');
      return false;
    }
  }

  /// Delete a comparison
  static Future<bool> deleteComparison(
    String userId,
    String comparisonId,
  ) async {
    try {
      final comparisons = await getComparisons(userId);
      comparisons.removeWhere((c) => c.id == comparisonId);
      await _saveComparisons(userId, comparisons);
      return true;
    } catch (e) {
      debugPrint('Error deleting comparison: $e');
      return false;
    }
  }

  /// Add symbol to comparison
  static Future<bool> addSymbol(
    String userId,
    String comparisonId,
    String symbol,
  ) async {
    try {
      final comparison = await getComparison(userId, comparisonId);
      if (comparison != null) {
        final updated = comparison.addSymbol(symbol);
        return updateComparison(userId, updated);
      }
      return false;
    } catch (e) {
      debugPrint('Error adding symbol to comparison: $e');
      return false;
    }
  }

  /// Remove symbol from comparison
  static Future<bool> removeSymbol(
    String userId,
    String comparisonId,
    String symbol,
  ) async {
    try {
      final comparison = await getComparison(userId, comparisonId);
      if (comparison != null) {
        final updated = comparison.removeSymbol(symbol);
        return updateComparison(userId, updated);
      }
      return false;
    } catch (e) {
      debugPrint('Error removing symbol from comparison: $e');
      return false;
    }
  }

  /// Get comparison metrics for stocks
  static List<ComparisonMetrics> getComparisonMetrics(
    List<Stock> stocks,
    List<String> symbols,
  ) {
    final metrics = <ComparisonMetrics>[];

    for (final symbol in symbols) {
      final stock = stocks.firstWhere(
        (s) => s.symbol == symbol,
        orElse: () => Stock(
          symbol: symbol,
          name: 'N/A',
          price: 0,
          change: 0,
          changePercent: 0,
          volume: 0,
          lastUpdate: DateTime.now(),
        ),
      );

      metrics.add(ComparisonMetrics.fromStock(stock));
    }

    return metrics;
  }

  // Private helpers
  static Future<void> _saveComparisons(
    String userId,
    List<StockComparison> comparisons,
  ) async {
    try {
      final jsonData = comparisons.map((c) => c.toJson()).toList();
      await CacheService.save('${_kComparisonsKey}_$userId', jsonData);
    } catch (e) {
      debugPrint('Error saving comparisons: $e');
    }
  }
}
