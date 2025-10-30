import 'package:flutter/foundation.dart';
import '../models/watchlist.dart';
import 'cache_service.dart';

class WatchlistService {
  static const String _kWatchlistKey = 'watchlists';
  static const String _kDefaultWatchlistId = 'default_watchlist';

  /// Get all watchlists for user
  static Future<List<Watchlist>> getWatchlists(String userId) async {
    try {
      final data = await CacheService.get('${_kWatchlistKey}_$userId');
      if (data == null) {
        // Return default empty watchlist if none exists
        return [_createDefaultWatchlist(userId)];
      }

      if (data is List) {
        return data
            .map((item) => Watchlist.fromJson(item as Map<String, dynamic>))
            .toList();
      }

      return [_createDefaultWatchlist(userId)];
    } catch (e) {
      debugPrint('Error loading watchlists: $e');
      return [_createDefaultWatchlist(userId)];
    }
  }

  /// Get default/primary watchlist
  static Future<Watchlist> getDefaultWatchlist(String userId) async {
    try {
      final watchlists = await getWatchlists(userId);
      return watchlists.firstWhere(
        (w) => w.isDefault,
        orElse: () => watchlists.isNotEmpty
            ? watchlists.first
            : _createDefaultWatchlist(userId),
      );
    } catch (e) {
      debugPrint('Error getting default watchlist: $e');
      return _createDefaultWatchlist(userId);
    }
  }

  /// Get watchlist by ID
  static Future<Watchlist?> getWatchlist(String userId, String watchlistId) async {
    try {
      final watchlists = await getWatchlists(userId);
      return watchlists.firstWhere(
        (w) => w.id == watchlistId,
        orElse: () => _createDefaultWatchlist(userId),
      );
    } catch (e) {
      debugPrint('Error getting watchlist: $e');
      return null;
    }
  }

  /// Add item to watchlist
  static Future<bool> addToWatchlist({
    required String userId,
    required String watchlistId,
    required WatchlistItem item,
  }) async {
    try {
      final watchlists = await getWatchlists(userId);
      final index = watchlists.indexWhere((w) => w.id == watchlistId);

      if (index >= 0) {
        watchlists[index] = watchlists[index].addItem(item);
        await _saveWatchlists(userId, watchlists);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error adding to watchlist: $e');
      return false;
    }
  }

  /// Remove item from watchlist
  static Future<bool> removeFromWatchlist({
    required String userId,
    required String watchlistId,
    required String symbol,
  }) async {
    try {
      final watchlists = await getWatchlists(userId);
      final index = watchlists.indexWhere((w) => w.id == watchlistId);

      if (index >= 0) {
        watchlists[index] = watchlists[index].removeItem(symbol);
        await _saveWatchlists(userId, watchlists);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error removing from watchlist: $e');
      return false;
    }
  }

  /// Update watchlist item
  static Future<bool> updateWatchlistItem({
    required String userId,
    required String watchlistId,
    required WatchlistItem item,
  }) async {
    try {
      final watchlists = await getWatchlists(userId);
      final index = watchlists.indexWhere((w) => w.id == watchlistId);

      if (index >= 0) {
        watchlists[index] = watchlists[index].updateItem(item);
        await _saveWatchlists(userId, watchlists);
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error updating watchlist item: $e');
      return false;
    }
  }

  /// Create new watchlist
  static Future<Watchlist> createWatchlist({
    required String userId,
    required String name,
    String? description,
  }) async {
    try {
      final watchlist = Watchlist(
        id: 'wl_${DateTime.now().millisecondsSinceEpoch}',
        userId: userId,
        name: name,
        items: [],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        description: description,
        isDefault: false,
      );

      final watchlists = await getWatchlists(userId);
      watchlists.add(watchlist);
      await _saveWatchlists(userId, watchlists);

      return watchlist;
    } catch (e) {
      debugPrint('Error creating watchlist: $e');
      rethrow;
    }
  }

  /// Delete watchlist
  static Future<bool> deleteWatchlist({
    required String userId,
    required String watchlistId,
  }) async {
    try {
      final watchlists = await getWatchlists(userId);
      watchlists.removeWhere((w) => w.id == watchlistId);
      await _saveWatchlists(userId, watchlists);
      return true;
    } catch (e) {
      debugPrint('Error deleting watchlist: $e');
      return false;
    }
  }

  /// Check if symbol is in watchlist
  static Future<bool> isInWatchlist({
    required String userId,
    required String watchlistId,
    required String symbol,
  }) async {
    try {
      final watchlist = await getWatchlist(userId, watchlistId);
      return watchlist?.containsSymbol(symbol) ?? false;
    } catch (e) {
      debugPrint('Error checking watchlist: $e');
      return false;
    }
  }

  /// Get all symbols in watchlist
  static Future<List<String>> getWatchlistSymbols({
    required String userId,
    required String watchlistId,
  }) async {
    try {
      final watchlist = await getWatchlist(userId, watchlistId);
      return watchlist?.items.map((i) => i.symbol).toList() ?? [];
    } catch (e) {
      debugPrint('Error getting watchlist symbols: $e');
      return [];
    }
  }

  // Private helpers
  static Watchlist _createDefaultWatchlist(String userId) {
    return Watchlist(
      id: _kDefaultWatchlistId,
      userId: userId,
      name: 'Danh sách theo dõi',
      items: [],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      description: 'Danh sách cổ phiếu yêu thích',
      isDefault: true,
    );
  }

  static Future<void> _saveWatchlists(
    String userId,
    List<Watchlist> watchlists,
  ) async {
    try {
      final jsonData = watchlists.map((w) => w.toJson()).toList();
      await CacheService.save('${_kWatchlistKey}_$userId', jsonData);
    } catch (e) {
      debugPrint('Error saving watchlists: $e');
    }
  }
}
