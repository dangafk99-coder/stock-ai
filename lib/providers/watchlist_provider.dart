import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/watchlist.dart';
import '../services/watchlist_service.dart';
import 'auth_provider.dart';

// Get all watchlists for current user
final watchlistsProvider = FutureProvider<List<Watchlist>>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return [];
  }
  return WatchlistService.getWatchlists(authState.user!.id);
});

// Get default watchlist
final defaultWatchlistProvider = FutureProvider<Watchlist>((ref) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    throw Exception('User not authenticated');
  }
  return WatchlistService.getDefaultWatchlist(authState.user!.id);
});

// Get specific watchlist by ID
final watchlistProvider = FutureProvider.family<Watchlist?, String>((ref, watchlistId) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return null;
  }
  return WatchlistService.getWatchlist(authState.user!.id, watchlistId);
});

// Get symbols in watchlist
final watchlistSymbolsProvider = FutureProvider.family<List<String>, String>((ref, watchlistId) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return [];
  }
  return WatchlistService.getWatchlistSymbols(
    userId: authState.user!.id,
    watchlistId: watchlistId,
  );
});

// Check if symbol is in watchlist
final isInWatchlistProvider = FutureProvider.family<bool, String>((ref, symbol) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return false;
  }
  final defaultWatchlist = await ref.watch(defaultWatchlistProvider.future);
  return WatchlistService.isInWatchlist(
    userId: authState.user!.id,
    watchlistId: defaultWatchlist.id,
    symbol: symbol,
  );
});

// Watchlist notifier for state management
class WatchlistNotifier extends StateNotifier<AsyncValue<Watchlist>> {
  final String userId;
  final String watchlistId;

  WatchlistNotifier({
    required this.userId,
    required this.watchlistId,
  }) : super(const AsyncValue.loading()) {
    _loadWatchlist();
  }

  Future<void> _loadWatchlist() async {
    try {
      state = const AsyncValue.loading();
      final watchlist = await WatchlistService.getWatchlist(userId, watchlistId);
      if (watchlist != null) {
        state = AsyncValue.data(watchlist);
      } else {
        state = AsyncValue.error('Watchlist not found', StackTrace.current);
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<bool> addItem(WatchlistItem item) async {
    try {
      final success = await WatchlistService.addToWatchlist(
        userId: userId,
        watchlistId: watchlistId,
        item: item,
      );
      if (success) {
        await _loadWatchlist();
      }
      return success;
    } catch (e) {
      return false;
    }
  }

  Future<bool> removeItem(String symbol) async {
    try {
      final success = await WatchlistService.removeFromWatchlist(
        userId: userId,
        watchlistId: watchlistId,
        symbol: symbol,
      );
      if (success) {
        await _loadWatchlist();
      }
      return success;
    } catch (e) {
      return false;
    }
  }

  Future<bool> updateItem(WatchlistItem item) async {
    try {
      final success = await WatchlistService.updateWatchlistItem(
        userId: userId,
        watchlistId: watchlistId,
        item: item,
      );
      if (success) {
        await _loadWatchlist();
      }
      return success;
    } catch (e) {
      return false;
    }
  }

  Future<void> refresh() async {
    await _loadWatchlist();
  }
}

// Create watchlist notifier provider
final watchlistNotifierProvider = StateNotifierProvider.family<
    WatchlistNotifier,
    AsyncValue<Watchlist>,
    String>((ref, watchlistId) {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    throw Exception('User not authenticated');
  }
  return WatchlistNotifier(
    userId: authState.user!.id,
    watchlistId: watchlistId,
  );
});

// Add to default watchlist
final addToDefaultWatchlistProvider = FutureProvider.family<bool, WatchlistItem>((ref, item) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return false;
  }
  final defaultWatchlist = await ref.watch(defaultWatchlistProvider.future);
  return WatchlistService.addToWatchlist(
    userId: authState.user!.id,
    watchlistId: defaultWatchlist.id,
    item: item,
  );
});

// Remove from default watchlist
final removeFromDefaultWatchlistProvider = FutureProvider.family<bool, String>((ref, symbol) async {
  final authState = ref.watch(authProvider);
  if (authState.user == null) {
    return false;
  }
  final defaultWatchlist = await ref.watch(defaultWatchlistProvider.future);
  return WatchlistService.removeFromWatchlist(
    userId: authState.user!.id,
    watchlistId: defaultWatchlist.id,
    symbol: symbol,
  );
});
