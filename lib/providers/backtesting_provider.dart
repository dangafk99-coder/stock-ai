import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/backtesting.dart';
import '../services/backtesting_service.dart';
import '../providers/stock_providers.dart';
import 'auth_provider.dart';

// Get all backtests for current user
final backtestsProvider = FutureProvider<List<BacktestResult>>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return [];
  }
  return BacktestingService.getBacktests(authState.user!.id);
});

// Get backtests for specific symbol
final backtestsBySymbolProvider =
    FutureProvider.family<List<BacktestResult>, String>((ref, symbol) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return [];
  }
  return BacktestingService.getBacktestsForSymbol(authState.user!.id, symbol);
});

// Run backtest
final runBacktestProvider = FutureProvider.family<BacktestResult, ({
  String symbol,
  int days,
  String strategy,
})>((ref, params) async {
  final priceHistory =
      await ref.watch(stockPriceHistoryProvider(params.symbol).future);

  final endDate = DateTime.now();
  final startDate = endDate.subtract(Duration(days: params.days));

  return BacktestingService.runBacktest(
    symbol: params.symbol,
    prices: priceHistory,
    strategy: params.strategy,
    startDate: startDate,
    endDate: endDate,
  );
});

// Save backtest
final saveBacktestProvider =
    FutureProvider.family<bool, BacktestResult>((ref, backtest) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return false;
  }

  final result =
      await BacktestingService.saveBacktest(authState.user!.id, backtest);
  if (result) {
    ref.invalidate(backtestsProvider);
    ref.invalidate(backtestsBySymbolProvider(backtest.symbol));
  }
  return result;
});

// Delete backtest
final deleteBacktestProvider =
    FutureProvider.family<bool, String>((ref, backtestId) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return false;
  }

  final result = await BacktestingService.deleteBacktest(
    authState.user!.id,
    backtestId,
  );
  if (result) {
    ref.invalidate(backtestsProvider);
  }
  return result;
});
