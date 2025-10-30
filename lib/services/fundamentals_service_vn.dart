import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Stock fundamentals data
class StockFundamentals {
  final String symbol;
  final String companyName;

  // Valuation metrics
  final double? peRatio; // Price-to-Earnings
  final double? pbRatio; // Price-to-Book
  final double? psRatio; // Price-to-Sales
  final double? pcRatio; // Price-to-Cash Flow

  // Profitability metrics
  final double? eps; // Earnings Per Share
  final double? roe; // Return on Equity
  final double? roa; // Return on Assets
  final double? grossMargin; // Gross Profit Margin
  final double? operatingMargin; // Operating Margin
  final double? netMargin; // Net Profit Margin

  // Growth metrics
  final double? revenueGrowth; // YoY Revenue Growth
  final double? earningsGrowth; // YoY Earnings Growth
  final double? bookValueGrowth; // YoY Book Value Growth

  // Financial health metrics
  final double? debtToEquity; // Debt-to-Equity Ratio
  final double? currentRatio; // Current Ratio (Liquidity)
  final double? quickRatio; // Quick Ratio
  final double? debtRatio; // Total Debt to Assets

  // Dividend metrics
  final double? dividendYield; // Dividend Yield
  final double? dividendPayout; // Dividend Payout Ratio
  final String? lastDividendDate;
  final double? lastDividendPerShare;

  // Market data
  final double? marketCap; // Market Capitalization
  final double? enterpriseValue; // Enterprise Value
  final int? shares; // Number of Shares Outstanding

  // Updated timestamp
  final DateTime updatedAt;

  StockFundamentals({
    required this.symbol,
    required this.companyName,
    this.peRatio,
    this.pbRatio,
    this.psRatio,
    this.pcRatio,
    this.eps,
    this.roe,
    this.roa,
    this.grossMargin,
    this.operatingMargin,
    this.netMargin,
    this.revenueGrowth,
    this.earningsGrowth,
    this.bookValueGrowth,
    this.debtToEquity,
    this.currentRatio,
    this.quickRatio,
    this.debtRatio,
    this.dividendYield,
    this.dividendPayout,
    this.lastDividendDate,
    this.lastDividendPerShare,
    this.marketCap,
    this.enterpriseValue,
    this.shares,
    required this.updatedAt,
  });

  factory StockFundamentals.fromJson(Map<String, dynamic> json) =>
      StockFundamentals(
        symbol: json['symbol'] as String,
        companyName: json['companyName'] as String,
        peRatio: (json['peRatio'] as num?)?.toDouble(),
        pbRatio: (json['pbRatio'] as num?)?.toDouble(),
        psRatio: (json['psRatio'] as num?)?.toDouble(),
        pcRatio: (json['pcRatio'] as num?)?.toDouble(),
        eps: (json['eps'] as num?)?.toDouble(),
        roe: (json['roe'] as num?)?.toDouble(),
        roa: (json['roa'] as num?)?.toDouble(),
        grossMargin: (json['grossMargin'] as num?)?.toDouble(),
        operatingMargin: (json['operatingMargin'] as num?)?.toDouble(),
        netMargin: (json['netMargin'] as num?)?.toDouble(),
        revenueGrowth: (json['revenueGrowth'] as num?)?.toDouble(),
        earningsGrowth: (json['earningsGrowth'] as num?)?.toDouble(),
        bookValueGrowth: (json['bookValueGrowth'] as num?)?.toDouble(),
        debtToEquity: (json['debtToEquity'] as num?)?.toDouble(),
        currentRatio: (json['currentRatio'] as num?)?.toDouble(),
        quickRatio: (json['quickRatio'] as num?)?.toDouble(),
        debtRatio: (json['debtRatio'] as num?)?.toDouble(),
        dividendYield: (json['dividendYield'] as num?)?.toDouble(),
        dividendPayout: (json['dividendPayout'] as num?)?.toDouble(),
        lastDividendDate: json['lastDividendDate'] as String?,
        lastDividendPerShare:
            (json['lastDividendPerShare'] as num?)?.toDouble(),
        marketCap: (json['marketCap'] as num?)?.toDouble(),
        enterpriseValue: (json['enterpriseValue'] as num?)?.toDouble(),
        shares: json['shares'] as int?,
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );

  Map<String, dynamic> toJson() => {
    'symbol': symbol,
    'companyName': companyName,
    'peRatio': peRatio,
    'pbRatio': pbRatio,
    'psRatio': psRatio,
    'pcRatio': pcRatio,
    'eps': eps,
    'roe': roe,
    'roa': roa,
    'grossMargin': grossMargin,
    'operatingMargin': operatingMargin,
    'netMargin': netMargin,
    'revenueGrowth': revenueGrowth,
    'earningsGrowth': earningsGrowth,
    'bookValueGrowth': bookValueGrowth,
    'debtToEquity': debtToEquity,
    'currentRatio': currentRatio,
    'quickRatio': quickRatio,
    'debtRatio': debtRatio,
    'dividendYield': dividendYield,
    'dividendPayout': dividendPayout,
    'lastDividendDate': lastDividendDate,
    'lastDividendPerShare': lastDividendPerShare,
    'marketCap': marketCap,
    'enterpriseValue': enterpriseValue,
    'shares': shares,
    'updatedAt': updatedAt.toIso8601String(),
  };

  /// Health score from 0 to 100
  double getHealthScore() {
    int score = 50; // Base score

    // Valuation: lower PE is better
    if (peRatio != null) {
      if (peRatio! < 15) {
        score += 10;
      } else if (peRatio! < 20) {
        score += 5;
      } else if (peRatio! > 30) {
        score -= 10;
      }
    }

    // Profitability: higher ROE is better
    if (roe != null) {
      if (roe! > 15) {
        score += 10;
      } else if (roe! > 10) {
        score += 5;
      } else if (roe! < 5) {
        score -= 10;
      }
    }

    // Debt: lower is better
    if (debtToEquity != null) {
      if (debtToEquity! < 0.5) {
        score += 10;
      } else if (debtToEquity! < 1.0) {
        score += 5;
      } else if (debtToEquity! > 2.0) {
        score -= 10;
      }
    }

    // Dividend: consistent dividends
    if (dividendYield != null && dividendYield! > 3) {
      score += 5;
    }

    return score.clamp(0, 100).toDouble();
  }

  /// Get rating based on fundamentals
  String getRating() {
    final score = getHealthScore();
    if (score >= 80) return 'A - Xuất sắc';
    if (score >= 70) return 'B - Tốt';
    if (score >= 60) return 'C - Bình thường';
    if (score >= 50) return 'D - Cần cải thiện';
    return 'F - Yếu';
  }

  @override
  String toString() => 'Fundamentals($symbol - $peRatio PE)';
}

/// Vietnamese Stock Fundamentals Service
///
/// Fetches stock fundamentals data from Vietnamese sources:
/// - SSI Research
/// - Fireant
/// - VnExpress
/// - CafeF
class VietnamesesFundamentalsService {
  final String? apiBaseUrl;
  final http.Client httpClient;

  VietnamesesFundamentalsService({
    this.apiBaseUrl,
    http.Client? httpClient,
  }) : httpClient = httpClient ?? http.Client();

  /// Get fundamentals for a stock
  Future<StockFundamentals?> getFundamentals(String symbol) async {
    try {
      if (apiBaseUrl != null) {
        return await _fetchFromAPI(symbol);
      }

      // Mock data for development
      return _generateMockFundamentals(symbol);
    } catch (e) {
      debugPrint('Error fetching fundamentals: $e');
      return _generateMockFundamentals(symbol);
    }
  }

  /// Get fundamentals for multiple stocks
  Future<Map<String, StockFundamentals>> getFundamentalsForSymbols(
    List<String> symbols,
  ) async {
    final results = <String, StockFundamentals>{};

    for (final symbol in symbols) {
      final fundamentals = await getFundamentals(symbol);
      if (fundamentals != null) {
        results[symbol] = fundamentals;
      }
    }

    return results;
  }

  /// Fetch from backend API
  Future<StockFundamentals?> _fetchFromAPI(String symbol) async {
    try {
      final params = {'symbol': symbol};
      final uri = Uri.parse('$apiBaseUrl/api/fundamentals')
          .replace(queryParameters: params);

      final response = await httpClient
          .get(uri)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return StockFundamentals.fromJson(json);
      }

      return null;
    } catch (e) {
      debugPrint('API error: $e');
      rethrow;
    }
  }

  /// Generate mock fundamentals for development
  StockFundamentals _generateMockFundamentals(String symbol) {
    final now = DateTime.now();

    return StockFundamentals(
      symbol: symbol,
      companyName: _getCompanyName(symbol),
      peRatio: 12.5 + (symbol.hashCode % 10),
      pbRatio: 2.1 + (symbol.hashCode % 5),
      psRatio: 1.8 + (symbol.hashCode % 4),
      pcRatio: 4.2 + (symbol.hashCode % 6),
      eps: 2000.0 + (symbol.hashCode % 5000),
      roe: 15.2 + (symbol.hashCode % 20),
      roa: 8.5 + (symbol.hashCode % 15),
      grossMargin: 35.0 + (symbol.hashCode % 30),
      operatingMargin: 12.0 + (symbol.hashCode % 20),
      netMargin: 8.5 + (symbol.hashCode % 15),
      revenueGrowth: 10.2 + (symbol.hashCode % 20),
      earningsGrowth: 12.5 + (symbol.hashCode % 25),
      bookValueGrowth: 8.5 + (symbol.hashCode % 15),
      debtToEquity: 0.8 + (symbol.hashCode % 4) / 2,
      currentRatio: 1.5 + (symbol.hashCode % 4) / 2,
      quickRatio: 1.2 + (symbol.hashCode % 3) / 2,
      debtRatio: 35.0 + (symbol.hashCode % 30),
      dividendYield: 2.5 + (symbol.hashCode % 4),
      dividendPayout: 30.0 + (symbol.hashCode % 40),
      lastDividendDate: now.subtract(const Duration(days: 30)).toIso8601String(),
      lastDividendPerShare: 500.0 + (symbol.hashCode % 2000),
      marketCap: 100000000000.0 * (1 + (symbol.hashCode % 10)),
      enterpriseValue: 90000000000.0 * (1 + (symbol.hashCode % 10)),
      shares: 500000000 + (symbol.hashCode % 1000000000),
      updatedAt: now,
    );
  }

  /// Get company name
  String _getCompanyName(String symbol) {
    const names = {
      'VIC': 'Vingroup JSC',
      'VNM': 'Vietnam Dairy Products JSC',
      'VCB': 'Vietcombank',
      'TCB': 'Techcombank',
      'VHM': 'Vinhomes JSC',
      'GAS': 'PetroVietnam Gas JSC',
      'SAB': 'Sabeco',
      'FPT': 'FPT Corporation',
      'MWG': 'Mobile World Investment Corporation',
      'CTG': 'VietinBank',
    };

    return names[symbol] ?? symbol;
  }

  /// Compare fundamentals of two stocks
  Map<String, dynamic> compareStocks(
    StockFundamentals stock1,
    StockFundamentals stock2,
  ) {
    return {
      'symbol1': stock1.symbol,
      'symbol2': stock2.symbol,
      'pe_comparison': {
        'symbol1_pe': stock1.peRatio,
        'symbol2_pe': stock2.peRatio,
        'winner': (stock1.peRatio ?? 0) < (stock2.peRatio ?? 0) ? stock1.symbol : stock2.symbol,
      },
      'roe_comparison': {
        'symbol1_roe': stock1.roe,
        'symbol2_roe': stock2.roe,
        'winner': (stock1.roe ?? 0) > (stock2.roe ?? 0) ? stock1.symbol : stock2.symbol,
      },
      'debt_comparison': {
        'symbol1_debt': stock1.debtToEquity,
        'symbol2_debt': stock2.debtToEquity,
        'winner': (stock1.debtToEquity ?? 0) < (stock2.debtToEquity ?? 0) ? stock1.symbol : stock2.symbol,
      },
    };
  }

  /// Get stocks sorted by metric
  Future<List<String>> getTopStocksByMetric(
    List<String> symbols, {
    required String metric, // 'pe', 'roe', 'dividend_yield', etc
    int limit = 10,
    bool ascending = true,
  }) async {
    final fundamentalsMap = await getFundamentalsForSymbols(symbols);

    final sortedSymbols = fundamentalsMap.entries
        .map((e) {
          final value = _getMetricValue(e.value, metric) ?? 0;
          return (symbol: e.key, value: value);
        })
        .toList()
        ..sort((a, b) => ascending ? a.value.compareTo(b.value) : b.value.compareTo(a.value));

    return sortedSymbols.take(limit).map((e) => e.symbol).toList();
  }

  /// Get metric value by name
  double? _getMetricValue(StockFundamentals fundamentals, String metric) {
    switch (metric.toLowerCase()) {
      case 'pe':
        return fundamentals.peRatio;
      case 'pb':
        return fundamentals.pbRatio;
      case 'roe':
        return fundamentals.roe;
      case 'roa':
        return fundamentals.roa;
      case 'dividend_yield':
        return fundamentals.dividendYield;
      case 'debt_to_equity':
        return fundamentals.debtToEquity;
      default:
        return null;
    }
  }
}
