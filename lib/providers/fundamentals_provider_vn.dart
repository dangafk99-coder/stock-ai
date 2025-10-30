import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../services/fundamentals_service_vn.dart';

/// Fundamentals service provider
final fundamentalsServiceProvider =
    Provider<VietnamesesFundamentalsService>((ref) {
  return VietnamesesFundamentalsService(
    apiBaseUrl: AppConfig.useRealAPI ? AppConfig.apiBaseUrl : null,
  );
});

/// Fundamentals for a specific stock
final stockFundamentalsProvider =
    FutureProvider.autoDispose.family<StockFundamentals?, String>(
      (ref, symbol) async {
        final service = ref.watch(fundamentalsServiceProvider);
        return service.getFundamentals(symbol);
      },
    );

/// Fundamentals for multiple stocks
final multipleStocksFundamentalsProvider =
    FutureProvider.autoDispose.family<Map<String, StockFundamentals>, List<String>>(
      (ref, symbols) async {
        final service = ref.watch(fundamentalsServiceProvider);
        return service.getFundamentalsForSymbols(symbols);
      },
    );

/// Health score for a stock (0-100)
final stockHealthScoreProvider = Provider.autoDispose
    .family<double?, String>((ref, symbol) {
  final fundamentals = ref.watch(stockFundamentalsProvider(symbol));
  return fundamentals.whenData((data) => data?.getHealthScore()).value;
});

/// Rating for a stock
final stockRatingProvider =
    Provider.autoDispose.family<String?, String>((ref, symbol) {
  final fundamentals = ref.watch(stockFundamentalsProvider(symbol));
  return fundamentals.whenData((data) => data?.getRating()).value;
});

/// Compare two stocks
final compareStocksProvider = Provider.autoDispose.family<Map<String, dynamic>?, (String, String)>(
  (ref, symbols) {
    final (symbol1, symbol2) = symbols;
    final fundamentals1 = ref.watch(stockFundamentalsProvider(symbol1));
    final fundamentals2 = ref.watch(stockFundamentalsProvider(symbol2));

    return fundamentals1.when(
      data: (f1) {
        if (f1 == null) return null;
        return fundamentals2.when(
          data: (f2) {
            if (f2 == null) return null;
            final service = ref.watch(fundamentalsServiceProvider);
            return service.compareStocks(f1, f2);
          },
          loading: () => null,
          error: (err, stack) => null,
        );
      },
      loading: () => null,
      error: (err, stack) => null,
    );
  },
);

/// Get top stocks by metric
final topStocksByMetricProvider =
    FutureProvider.autoDispose.family<List<String>, ({List<String> symbols, String metric, bool ascending})>(
      (ref, params) async {
        final service = ref.watch(fundamentalsServiceProvider);
        return service.getTopStocksByMetric(
          params.symbols,
          metric: params.metric,
          ascending: params.ascending,
        );
      },
    );

/// Valuation filter
final valuationFilterProvider = StateProvider<String?>((ref) => null);

/// Get stocks with low PE ratio
final lowPEStocksProvider =
    FutureProvider.autoDispose.family<List<String>, List<String>>(
      (ref, symbols) async {
        final service = ref.watch(fundamentalsServiceProvider);
        return service.getTopStocksByMetric(
          symbols,
          metric: 'pe',
          limit: 10,
          ascending: true, // Lower PE is better
        );
      },
    );

/// Get stocks with high ROE
final highROEStocksProvider =
    FutureProvider.autoDispose.family<List<String>, List<String>>(
      (ref, symbols) async {
        final service = ref.watch(fundamentalsServiceProvider);
        return service.getTopStocksByMetric(
          symbols,
          metric: 'roe',
          limit: 10,
          ascending: false, // Higher ROE is better
        );
      },
    );

/// Get high dividend yield stocks
final highDividendStocksProvider =
    FutureProvider.autoDispose.family<List<String>, List<String>>(
      (ref, symbols) async {
        final service = ref.watch(fundamentalsServiceProvider);
        return service.getTopStocksByMetric(
          symbols,
          metric: 'dividend_yield',
          limit: 10,
          ascending: false, // Higher dividend is better
        );
      },
    );

/// Get stocks with low debt
final lowDebtStocksProvider =
    FutureProvider.autoDispose.family<List<String>, List<String>>(
      (ref, symbols) async {
        final service = ref.watch(fundamentalsServiceProvider);
        return service.getTopStocksByMetric(
          symbols,
          metric: 'debt_to_equity',
          limit: 10,
          ascending: true, // Lower debt is better
        );
      },
    );

/// Trigger refresh of fundamentals
final fundamentalsRefreshTriggerProvider = StateProvider<int>((ref) => 0);

/// Refresh fundamentals for a stock
Future<void> refreshStockFundamentals(WidgetRef ref, String symbol) async {
  ref.invalidate(stockFundamentalsProvider(symbol));
}

/// Refresh all fundamentals
Future<void> refreshAllFundamentals(WidgetRef ref) async {
  ref.invalidate(fundamentalsServiceProvider);
}
