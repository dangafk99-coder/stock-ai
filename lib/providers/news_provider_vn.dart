import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../services/news_service_vn.dart';

/// News service provider
final newsServiceProvider = Provider<VietnamesesNewsService>((ref) {
  return VietnamesesNewsService(
    apiBaseUrl: AppConfig.useRealAPI ? AppConfig.apiBaseUrl : null,
  );
});

/// News for specific stock
final stockNewsProvider =
    FutureProvider.autoDispose.family<List<NewsArticle>, String>((ref, symbol) async {
  final service = ref.watch(newsServiceProvider);
  return service.getNewsForStock(symbol, limit: 20);
});

/// Market news provider
final marketNewsProvider =
    FutureProvider.autoDispose<List<NewsArticle>>((ref) async {
  final service = ref.watch(newsServiceProvider);
  return service.getMarketNews(limit: 20);
});

/// Trending news provider
final trendingNewsProvider =
    FutureProvider.autoDispose<List<NewsArticle>>((ref) async {
  final service = ref.watch(newsServiceProvider);
  return service.getTrendingNews(limit: 10);
});

/// Search news provider
final searchNewsProvider =
    FutureProvider.autoDispose.family<List<NewsArticle>, String>((ref, keyword) async {
  final service = ref.watch(newsServiceProvider);
  return service.searchNews(keyword, limit: 20);
});

/// Selected news source filter
final selectedNewsSourceProvider = StateProvider<NewsSource?>((ref) => null);

/// Filtered news for stock (by source)
final filteredStockNewsProvider =
    FutureProvider.autoDispose.family<List<NewsArticle>, String>(
      (ref, symbol) async {
        final service = ref.watch(newsServiceProvider);
        final source = ref.watch(selectedNewsSourceProvider);

        final allNews = await service.getNewsForStock(symbol, limit: 50, source: source);

        return allNews;
      },
    );

/// News refresh trigger
final newsRefreshTriggerProvider = StateProvider<int>((ref) => 0);

/// Force refresh news
Future<void> refreshNews(WidgetRef ref) async {
  // Invalidate relevant providers
  ref.invalidate(stockNewsProvider);
  ref.invalidate(marketNewsProvider);
  ref.invalidate(trendingNewsProvider);
}

/// Force refresh stock news
Future<void> refreshStockNews(WidgetRef ref, String symbol) async {
  ref.invalidate(stockNewsProvider(symbol));
  ref.invalidate(filteredStockNewsProvider(symbol));
}
