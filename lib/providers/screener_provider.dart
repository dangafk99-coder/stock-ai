import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/stock.dart';
import '../models/stock_screener.dart';
import '../services/screener_service.dart';
import 'auth_provider.dart';
import 'stock_providers.dart';

// Get all screeners for current user
final screenersProvider = FutureProvider<List<ScreenerFilter>>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return [];
  }
  return ScreenerService.getScreeners(authState.user!.id);
});

// Get active screeners for current user
final activeScreenersProvider = FutureProvider<List<ScreenerFilter>>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return [];
  }
  return ScreenerService.getActiveScreeners(authState.user!.id);
});

// Get a specific screener
final screenerProvider = FutureProvider.family<ScreenerFilter?, String>((ref, screenerId) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return null;
  }
  return ScreenerService.getScreener(authState.user!.id, screenerId);
});

// Currently selected screener ID
final selectedScreenerProvider = StateProvider<String>((ref) => 'screener_gainers');

// Filtered stocks based on selected screener
final filteredStocksProvider = FutureProvider<List<Stock>>((ref) async {
  final stocks = await ref.watch(vn30StocksProvider.future);
  final selectedScreenderId = ref.watch(selectedScreenerProvider);
  final screener = await ref.watch(screenerProvider(selectedScreenderId).future);

  if (screener == null) {
    return stocks;
  }

  return ScreenerService.applyFilter(stocks, screener);
});

// Filtered stocks (real-time update when screener changes)
final filteredStocksStreamProvider = FutureProvider<List<Stock>>((ref) async {
  final stocks = await ref.watch(vn30StocksProvider.future);
  final selectedScreenerId = ref.watch(selectedScreenerProvider);
  final screener = await ref.watch(screenerProvider(selectedScreenerId).future);

  if (screener == null) {
    return stocks;
  }

  return ScreenerService.applyFilter(stocks, screener);
});

// Provider for save/update screener
final saveScreenerProvider = FutureProvider.family<bool, ScreenerFilter>((ref, screener) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return false;
  }
  final result = await ScreenerService.saveScreener(authState.user!.id, screener);
  if (result) {
    ref.invalidate(screenersProvider);
    ref.invalidate(activeScreenersProvider);
  }
  return result;
});

// Provider for delete screener
final deleteScreenerProvider = FutureProvider.family<bool, String>((ref, screenerId) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return false;
  }
  final result = await ScreenerService.deleteScreener(authState.user!.id, screenerId);
  if (result) {
    ref.invalidate(screenersProvider);
    ref.invalidate(activeScreenersProvider);
  }
  return result;
});
