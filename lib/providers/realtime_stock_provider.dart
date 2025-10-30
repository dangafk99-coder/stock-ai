import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/stock.dart';
import '../services/vnstock_api_service.dart';

// Real-time VN30 stocks stream provider
final realtimeVN30StocksProvider = StreamProvider<List<Stock>>((ref) {
  return VNStockApiService.stockStream;
});

// Get cached stocks (for initial load while stream is loading)
final cachedVN30StocksProvider = FutureProvider<List<Stock>>((ref) async {
  return VNStockApiService.getCachedStocks();
});

// Combined provider that uses cache as fallback while stream is loading
final vn30StocksWithFallbackProvider = StreamProvider<List<Stock>>((ref) async* {
  // First, emit cached data if available
  final cached = await VNStockApiService.getCachedStocks();
  if (cached.isNotEmpty) {
    yield cached;
  }

  // Then listen to real-time updates
  await for (final stocks in VNStockApiService.stockStream) {
    yield stocks;
  }
});
