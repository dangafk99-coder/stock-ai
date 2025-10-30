// Riverpod providers for realtime prices and AI signals (placeholder)

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/price_tick.dart';
import '../services/realtime_price_service.dart';

final supabaseProvider = Provider<SupabaseClient>((ref) => Supabase.instance.client);

final realtimeServiceProvider = Provider<RealtimePriceService>((ref) {
  final supa = ref.watch(supabaseProvider);
  return SupabaseRealtimeService(supa, table: 'prices_ticks');
});

final subscribedSymbolsProvider = StateProvider<List<String>>((ref) => <String>[]);

final priceStreamProvider = StreamProvider.autoDispose<PriceTick>((ref) {
  final service = ref.watch(realtimeServiceProvider);
  final symbols = ref.watch(subscribedSymbolsProvider);
  return service.streamPrices(symbols);
});

// Example: aggregate latest price per symbol
final latestPricesProvider = StateNotifierProvider<LatestPricesNotifier, Map<String, PriceTick>>((ref) {
  final notifier = LatestPricesNotifier();
  ref.listen<AsyncValue<PriceTick>>(priceStreamProvider, (prev, next) {
    next.whenData((tick) => notifier.update(tick));
  });
  return notifier;
});

class LatestPricesNotifier extends StateNotifier<Map<String, PriceTick>> {
  LatestPricesNotifier() : super({});
  void update(PriceTick tick) {
    state = {...state, tick.symbol: tick};
  }
}
