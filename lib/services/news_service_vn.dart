import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
// Note: NewsArticle class is defined in this file below

/// Vietnamese news sources
enum NewsSource {
  vnexpress('VnExpress', 'https://vnexpress.net'),
  cafef('CafeF', 'https://cafef.vn'),
  ssi('SSI Research', 'https://ssi.com.vn'),
  fireant('Fireant', 'https://fireant.vn'),
  stockprice('StockPrice', 'https://stockprice.vn');

  final String displayName;
  final String baseUrl;

  const NewsSource(this.displayName, this.baseUrl);
}

/// News article model
class NewsArticle {
  final String id;
  final String symbol;
  final String title;
  final String? content;
  final String? summary;
  final String source;
  final DateTime publishedAt;
  final String url;
  final String? imageUrl;
  final int? views;
  final double? relevanceScore;

  NewsArticle({
    required this.id,
    required this.symbol,
    required this.title,
    this.content,
    this.summary,
    required this.source,
    required this.publishedAt,
    required this.url,
    this.imageUrl,
    this.views,
    this.relevanceScore,
  });

  factory NewsArticle.fromJson(Map<String, dynamic> json) => NewsArticle(
    id: json['id'] as String,
    symbol: json['symbol'] as String,
    title: json['title'] as String,
    content: json['content'] as String?,
    summary: json['summary'] as String?,
    source: json['source'] as String,
    publishedAt: DateTime.parse(json['publishedAt'] as String),
    url: json['url'] as String,
    imageUrl: json['imageUrl'] as String?,
    views: json['views'] as int?,
    relevanceScore: (json['relevanceScore'] as num?)?.toDouble(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': symbol,
    'title': title,
    'content': content,
    'summary': summary,
    'source': source,
    'publishedAt': publishedAt.toIso8601String(),
    'url': url,
    'imageUrl': imageUrl,
    'views': views,
    'relevanceScore': relevanceScore,
  };

  @override
  String toString() => title;
}

/// Vietnamese Stock News Service
///
/// Aggregates news from multiple Vietnamese sources:
/// - VnExpress (financial news)
/// - CafeF (market analysis)
/// - SSI Research (company research)
/// - Fireant (stock analysis)
/// - StockPrice (price-related news)
class VietnamesesNewsService {
  final String? apiBaseUrl;
  final http.Client httpClient;

  VietnamesesNewsService({
    this.apiBaseUrl,
    http.Client? httpClient,
  }) : httpClient = httpClient ?? http.Client();

  /// Get news for a specific stock symbol
  Future<List<NewsArticle>> getNewsForStock(
    String symbol, {
    int limit = 20,
    NewsSource? source,
  }) async {
    try {
      // Try to fetch from backend API first
      if (apiBaseUrl != null) {
        return await _fetchFromAPI(symbol, limit, source);
      }

      // Fallback to generating mock news
      return _generateMockNews(symbol, limit);
    } catch (e) {
      debugPrint('Error fetching news: $e');
      return _generateMockNews(symbol, limit);
    }
  }

  /// Get market news
  Future<List<NewsArticle>> getMarketNews({
    int limit = 20,
    NewsSource? source,
  }) async {
    try {
      if (apiBaseUrl != null) {
        return await _fetchMarketNewsFromAPI(limit, source);
      }
      return _generateMockMarketNews(limit);
    } catch (e) {
      debugPrint('Error fetching market news: $e');
      return _generateMockMarketNews(limit);
    }
  }

  /// Get trending news
  Future<List<NewsArticle>> getTrendingNews({int limit = 10}) async {
    try {
      if (apiBaseUrl != null) {
        return await _fetchTrendingNewsFromAPI(limit);
      }
      return _generateMockTrendingNews(limit);
    } catch (e) {
      debugPrint('Error fetching trending news: $e');
      return _generateMockTrendingNews(limit);
    }
  }

  /// Fetch news from backend API
  Future<List<NewsArticle>> _fetchFromAPI(
    String symbol,
    int limit,
    NewsSource? source,
  ) async {
    try {
      final params = {
        'symbol': symbol,
        'limit': limit.toString(),
        if (source != null) 'source': source.name,
      };

      final uri = Uri.parse('$apiBaseUrl/api/news').replace(queryParameters: params);
      final response = await httpClient
          .get(uri)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body) as List<dynamic>;
        return jsonData
            .whereType<Map<String, dynamic>>()
            .map((json) => NewsArticle.fromJson(json))
            .toList();
      }

      return [];
    } catch (e) {
      debugPrint('API error: $e');
      rethrow;
    }
  }

  /// Fetch market news from API
  Future<List<NewsArticle>> _fetchMarketNewsFromAPI(
    int limit,
    NewsSource? source,
  ) async {
    try {
      final params = {
        'type': 'market',
        'limit': limit.toString(),
        if (source != null) 'source': source.name,
      };

      final uri = Uri.parse('$apiBaseUrl/api/news').replace(queryParameters: params);
      final response = await httpClient
          .get(uri)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body) as List<dynamic>;
        return jsonData
            .whereType<Map<String, dynamic>>()
            .map((json) => NewsArticle.fromJson(json))
            .toList();
      }

      return [];
    } catch (e) {
      debugPrint('API error: $e');
      rethrow;
    }
  }

  /// Fetch trending news from API
  Future<List<NewsArticle>> _fetchTrendingNewsFromAPI(int limit) async {
    try {
      final params = {
        'type': 'trending',
        'limit': limit.toString(),
      };

      final uri = Uri.parse('$apiBaseUrl/api/news').replace(queryParameters: params);
      final response = await httpClient
          .get(uri)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body) as List<dynamic>;
        return jsonData
            .whereType<Map<String, dynamic>>()
            .map((json) => NewsArticle.fromJson(json))
            .toList();
      }

      return [];
    } catch (e) {
      debugPrint('API error: $e');
      rethrow;
    }
  }

  /// Generate mock news for development
  List<NewsArticle> _generateMockNews(String symbol, int limit) {
    final titles = [
      '$symbol: Cổ phiếu tăng mạnh sau tin tốt từ thị trường',
      '$symbol: Công ty công bố kết quả kinh doanh quý 3 vượt kỳ vọng',
      '$symbol: Nhà đầu tư tăng cơ cấu tài chính hỗ trợ tăng trưởng',
      '$symbol: Doanh số bán hàng đạt mức cao nhất trong năm',
      '$symbol: Công ty dự kiến chia cổ tức bổ sung cho cổ đông',
      '$symbol: Tín hiệu tích cực từ thị trường quốc tế',
      '$symbol: Nâng mục tiêu giá mục tiêu lên mức cao hơn',
      '$symbol: Hợp tác chiến lược mới mở ra cơ hội tăng trưởng',
    ];

    final sources = ['VnExpress', 'CafeF', 'SSI', 'Fireant', 'StockPrice'];
    final now = DateTime.now();

    return List.generate(limit, (index) {
      return NewsArticle(
        id: 'news_${symbol}_$index',
        symbol: symbol,
        title: titles[index % titles.length],
        summary: 'Tóm tắt tin tức liên quan đến cổ phiếu $symbol...',
        content: 'Nội dung đầy đủ của tin tức...',
        source: sources[index % sources.length],
        publishedAt: now.subtract(Duration(hours: index)),
        url: 'https://example.com/news/${symbol}_$index',
        imageUrl: 'https://via.placeholder.com/200?text=$symbol',
        views: 1000 + index * 100,
        relevanceScore: 0.7 + (index % 3) * 0.1,
      );
    });
  }

  /// Generate mock market news
  List<NewsArticle> _generateMockMarketNews(int limit) {
    final titles = [
      'Chỉ số VN-Index tăng vọt do kỳ vọng về điều hành kinh tế',
      'Thị trường chứng khoán Việt Nam sôi động với khối ngoại mua ròng',
      'Các cổ phiếu ngân hàng dẫn đầu đà tăng trong phiên giao dịch hôm nay',
      'Khối ngoại tiếp tục gom cổ phiếu blue-chip',
      'Thị trường dự kiến bước vào giai đoạn điều chỉnh trong tuần tới',
      'Kỳ vọng tăng mua sau công bố số liệu kinh tế tích cực',
      'Sắc xanh chiếm ưu thế trên toàn thị trường',
      'Động lực mua từ nhà đầu tư nước ngoài',
    ];

    final sources = ['VnExpress', 'CafeF', 'SSI', 'Fireant'];
    final now = DateTime.now();

    return List.generate(limit, (index) {
      return NewsArticle(
        id: 'market_news_$index',
        symbol: 'VNINDEX',
        title: titles[index % titles.length],
        summary: 'Tóm tắt tình hình thị trường...',
        source: sources[index % sources.length],
        publishedAt: now.subtract(Duration(hours: index)),
        url: 'https://example.com/market/$index',
        imageUrl: 'https://via.placeholder.com/200?text=Market',
        views: 5000 + index * 500,
        relevanceScore: 0.8 + (index % 2) * 0.1,
      );
    });
  }

  /// Generate mock trending news
  List<NewsArticle> _generateMockTrendingNews(int limit) {
    final symbols = ['VIC', 'VNM', 'VCB', 'TCB', 'FPT', 'MWG', 'VHM', 'CTG'];
    final titles = [
      'Xu hướng tăng mạnh trên thị trường',
      'Cổ phiếu hot nhất trong tuần',
      'Giao dịch sôi động với khối lượng cao',
      'Những cơ hội tốt đầu tư',
      'Phân tích xu hướng giá',
    ];

    final sources = ['VnExpress', 'CafeF', 'SSI'];
    final now = DateTime.now();

    return List.generate(limit, (index) {
      final symbol = symbols[index % symbols.length];
      return NewsArticle(
        id: 'trending_$index',
        symbol: symbol,
        title: '$symbol: ${titles[index % titles.length]}',
        source: sources[index % sources.length],
        publishedAt: now.subtract(Duration(hours: index)),
        url: 'https://example.com/trending/$index',
        views: 10000 + index * 1000,
        relevanceScore: 0.9,
      );
    });
  }

  /// Search news by keyword
  Future<List<NewsArticle>> searchNews(
    String keyword, {
    int limit = 20,
  }) async {
    try {
      if (apiBaseUrl != null) {
        final params = {
          'q': keyword,
          'limit': limit.toString(),
        };
        final uri = Uri.parse('$apiBaseUrl/api/news/search')
            .replace(queryParameters: params);
        final response = await httpClient
            .get(uri)
            .timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final jsonData = jsonDecode(response.body) as List<dynamic>;
          return jsonData
              .whereType<Map<String, dynamic>>()
              .map((json) => NewsArticle.fromJson(json))
              .toList();
        }
      }

      return [];
    } catch (e) {
      debugPrint('Search error: $e');
      return [];
    }
  }
}
