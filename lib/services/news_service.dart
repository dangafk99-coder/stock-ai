import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class NewsArticle {
  final String title;
  final String source;
  final DateTime publishedAt;
  final String url;

  NewsArticle({
    required this.title,
    required this.source,
    required this.publishedAt,
    required this.url,
  });
}

class NewsService {
  static Future<List<NewsArticle>> getNews(String symbol) async {
    if (AppConfig.useRealAPI) {
      try {
        final res = await http.get(Uri.parse('${AppConfig.apiBaseUrl}/api/news?symbol=$symbol'))
            .timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          final List<dynamic> data = json.decode(res.body);
          return data.map((e) => NewsArticle(
            title: e['title'] ?? '',
            source: e['source'] ?? 'news',
            publishedAt: DateTime.tryParse(e['publishedAt'] ?? '') ?? DateTime.now(),
            url: e['url'] ?? '',
          )).toList();
        }
      } catch (_) {}
    }
    // Fallback mock
    final now = DateTime.now();
    return [
      NewsArticle(
        title: 'Cập nhật mới nhất về $symbol: Khối lượng giao dịch tăng mạnh',
        source: 'VN Finance',
        publishedAt: now.subtract(const Duration(hours: 2)),
        url: 'https://news.google.com/search?q=$symbol',
      ),
    ];
  }
}
