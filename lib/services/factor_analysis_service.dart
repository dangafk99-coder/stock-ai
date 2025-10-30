import 'dart:math';
import '../models/fundamentals.dart';
import '../models/factor_scores.dart';
import '../models/stock.dart';
import 'fundamental_service.dart';
import 'stock_service.dart';
import 'cache_service.dart';

class FactorAnalysisService {
  // Weights for composite score
  static const double wGrowth = 0.25;
  static const double wQuality = 0.25;
  static const double wValuation = 0.25;
  static const double wMomentum = 0.25;

  static Future<FactorScores> analyze(String symbol) async {
    // Try cache first
    final cached = await CacheService.getCachedFactors(symbol);
    if (cached is Map<String, dynamic>) {
      return FactorScores.fromJson(cached);
    }

    final fundamentals = await FundamentalService.getFundamentals(symbol);
    // Use longer history for momentum
    final prices = await StockService.getStockPriceHistory(symbol, days: 180);

    final growth = _scoreGrowth(fundamentals);
    final quality = _scoreQuality(fundamentals);
    final valuation = _scoreValuation(fundamentals);
    final momentum = _scoreMomentum(prices);

    final composite = _weightedAverage([
      growth, quality, valuation, momentum
    ], [wGrowth, wQuality, wValuation, wMomentum]);

    // Fair value via PEG-like heuristic
    final currentPrice = prices.isNotEmpty ? prices.last.close : 0.0;
    final eps = fundamentals.pe > 0 ? (currentPrice / fundamentals.pe) : 0.0;
    final fairPE = _clamp(10 + (fundamentals.epsGrowthYoY > 0 ? fundamentals.epsGrowthYoY * 0.2 : 0), 8, 25);
    final fairValue = eps * fairPE;
    final marginOfSafety = fairValue > 0 ? (fairValue - currentPrice) / fairValue : 0.0;

    // Sector ranking within peers
    final vn30Fundamentals = await FundamentalService.getFundamentalsForVN30();
    final sameSector = vn30Fundamentals.values
        .where((f) => f.sector == fundamentals.sector)
        .toList();

    final peerScores = <double>[];
    for (final f in sameSector) {
      final sGrowth = _scoreGrowth(f);
      final sQuality = _scoreQuality(f);
      final sValuation = _scoreValuation(f);
      // For peers, approximate momentum as neutral to save compute
      final sComposite = _weightedAverage([
        sGrowth, sQuality, sValuation, 50
      ], [wGrowth, wQuality, wValuation, wMomentum]);
      peerScores.add(sComposite);
    }

    final sectorSize = sameSector.isEmpty ? 1 : sameSector.length;
    final sectorRank = 1 + peerScores.where((s) => s > composite).length; // 1 = best

    final result = FactorScores(
      symbol: symbol,
      sector: fundamentals.sector,
      growthScore: growth,
      qualityScore: quality,
      valuationScore: valuation,
      momentumScore: momentum,
      compositeScore: composite,
      sectorRank: sectorRank,
      sectorSize: sectorSize,
      fairValue: fairValue,
      marginOfSafety: marginOfSafety,
      computedAt: DateTime.now(),
      details: {
        'eps': eps,
        'fairPE': fairPE,
        'currentPrice': currentPrice,
      },
    );

    await CacheService.cacheFactors(result);
    return result;
  }

  static double _scoreGrowth(Fundamentals f) {
    // Combine revenue and EPS growth, and FCF margin proxy
    final rev = _mapToScore(f.revenueGrowthYoY, -10, 30);
    final eps = _mapToScore(f.epsGrowthYoY, -10, 35);
    final fcf = _mapToScore(f.fcfMargin, -10, 20);
    return (rev * 0.45 + eps * 0.45 + fcf * 0.10);
  }

  static double _scoreQuality(Fundamentals f) {
    final roe = _mapToScore(f.roe, 5, 30);
    final roa = _mapToScore(f.roa, 0.5, 10);
    final margin = _mapToScore(f.netMargin, 2, 25);
    final leverage = _mapToScore(2.5 - f.debtToEquity, 0.0, 2.5); // lower D/E better
    return (roe * 0.35 + roa * 0.15 + margin * 0.30 + leverage * 0.20);
  }

  static double _scoreValuation(Fundamentals f) {
    // Lower PE/PB/PS better; DY higher is better
    final peScore = _mapToScore(25 - f.pe, 0, 25);
    final pbScore = _mapToScore(5 - f.pb, 0, 5);
    final psScore = _mapToScore(5 - f.ps, 0, 5);
    final dyScore = _mapToScore(f.dividendYield, 0, 6);
    return (peScore * 0.4 + pbScore * 0.2 + psScore * 0.2 + dyScore * 0.2);
  }

  static double _scoreMomentum(List<StockPrice> prices) {
    if (prices.length < 30) return 50; // neutral
    final closes = prices.map((p) => p.close).toList();
    double ret(int days) {
      if (closes.length <= days) return 0.0;
      final c = closes.last;
      final p = closes[closes.length - 1 - days];
      return (c - p) / p;
    }

    final r1m = ret(21);
    final r3m = ret(63);

    // Volatility (lower is better for momentum score stability)
    final window = min(60, closes.length);
    final recent = closes.sublist(closes.length - window);
    final mean = recent.reduce((a, b) => a + b) / recent.length;
    final variance = recent.map((v) => pow(v - mean, 2)).reduce((a, b) => a + b) / recent.length;
    final vol = sqrt(variance) / mean;

    final rScore = _mapToScore((r1m * 0.5 + r3m * 0.5) * 100, -20, 30);
    final vScore = _mapToScore(0.2 - vol, -0.1, 0.2); // lower vol better
    return (rScore * 0.75 + vScore * 0.25);
  }

  static double _mapToScore(double value, double min, double max) {
    if (max == min) return 50;
    final norm = ((value - min) / (max - min)).clamp(0.0, 1.0);
    return norm * 100;
  }

  static double _weightedAverage(List<double> values, List<double> weights) {
    double sum = 0, wsum = 0;
    for (int i = 0; i < values.length; i++) {
      sum += values[i] * weights[i];
      wsum += weights[i];
    }
    if (wsum == 0) return 0;
    return (sum / wsum).clamp(0.0, 100.0);
  }

  static double _clamp(double v, double a, double b) => v < a ? a : (v > b ? b : v);
}
