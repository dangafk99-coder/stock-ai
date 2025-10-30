import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/news_service.dart';

final newsProvider = FutureProvider.family((ref, String symbol) async {
  return NewsService.getNews(symbol);
});