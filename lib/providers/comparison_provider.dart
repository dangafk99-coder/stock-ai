import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/stock_comparison.dart';
import '../services/comparison_service.dart';
import 'auth_provider.dart';
import 'stock_providers.dart';

// Get all comparisons for current user
final comparisonsProvider = FutureProvider<List<StockComparison>>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return [];
  }
  return ComparisonService.getComparisons(authState.user!.id);
});

// Get a specific comparison
final comparisonProvider =
    FutureProvider.family<StockComparison?, String>((ref, comparisonId) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return null;
  }
  return ComparisonService.getComparison(authState.user!.id, comparisonId);
});

// Currently selected comparison ID
final selectedComparisonProvider = StateProvider<String?>((ref) => null);

// Get comparison metrics (data for display)
final comparisonMetricsProvider =
    FutureProvider.family<List<ComparisonMetrics>, String>((ref, comparisonId) async {
  final stocks = await ref.watch(vn30StocksProvider.future);
  final comparison = await ref.watch(comparisonProvider(comparisonId).future);

  if (comparison == null) {
    return [];
  }

  return ComparisonService.getComparisonMetrics(stocks, comparison.symbols);
});

// Real-time comparison metrics (updates when stocks change)
final comparisonMetricsStreamProvider = FutureProvider.family<List<ComparisonMetrics>, String>(
  (ref, comparisonId) async {
    final stocks = await ref.watch(vn30StocksProvider.future);
    final comparison = await ref.watch(comparisonProvider(comparisonId).future);

    if (comparison == null) {
      return [];
    }

    return ComparisonService.getComparisonMetrics(stocks, comparison.symbols);
  },
);

// Create a new comparison
final createComparisonProvider =
    FutureProvider.family<bool, StockComparison>((ref, comparison) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return false;
  }
  final result =
      await ComparisonService.createComparison(authState.user!.id, comparison);
  if (result) {
    ref.invalidate(comparisonsProvider);
  }
  return result;
});

// Update a comparison
final updateComparisonProvider =
    FutureProvider.family<bool, StockComparison>((ref, comparison) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return false;
  }
  final result =
      await ComparisonService.updateComparison(authState.user!.id, comparison);
  if (result) {
    ref.invalidate(comparisonsProvider);
  }
  return result;
});

// Delete a comparison
final deleteComparisonProvider =
    FutureProvider.family<bool, String>((ref, comparisonId) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return false;
  }
  final result =
      await ComparisonService.deleteComparison(authState.user!.id, comparisonId);
  if (result) {
    ref.invalidate(comparisonsProvider);
  }
  return result;
});

// Add symbol to comparison
final addSymbolToComparisonProvider =
    FutureProvider.family<bool, ({String comparisonId, String symbol})>(
  (ref, params) async {
    final authState = ref.watch(authProvider);
    if (authState.user == null) {
      return false;
    }
    final result = await ComparisonService.addSymbol(
      authState.user!.id,
      params.comparisonId,
      params.symbol,
    );
    if (result) {
      ref.invalidate(comparisonsProvider);
      ref.invalidate(comparisonProvider(params.comparisonId));
    }
    return result;
  },
);

// Remove symbol from comparison
final removeSymbolFromComparisonProvider =
    FutureProvider.family<bool, ({String comparisonId, String symbol})>(
  (ref, params) async {
    final authState = ref.watch(authProvider);
    if (authState.user == null) {
      return false;
    }
    final result = await ComparisonService.removeSymbol(
      authState.user!.id,
      params.comparisonId,
      params.symbol,
    );
    if (result) {
      ref.invalidate(comparisonsProvider);
      ref.invalidate(comparisonProvider(params.comparisonId));
    }
    return result;
  },
);
