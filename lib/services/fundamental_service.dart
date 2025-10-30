import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/fundamentals.dart';
import 'cache_service.dart';
import 'stock_service.dart';

class FundamentalService {
  static const String _baseUrl = AppConfig.apiBaseUrl;
  static const bool _useRealAPI = AppConfig.useRealAPI;

  // Simple sector map for VN30 (can be refined or fetched from API)
  static const Map<String, String> sectorMap = {
    'VIC': 'Real Estate', 'VHM': 'Real Estate', 'VRE': 'Retail', 'VNM': 'Consumer', 'SAB': 'Consumer',
    'GAS': 'Energy', 'CTG': 'Banking', 'BID': 'Banking', 'TCB': 'Banking', 'VCB': 'Banking',
    'MWG': 'Retail', 'FPT': 'Technology', 'MSN': 'Consumer', 'PLX': 'Energy', 'POW': 'Energy',
    'HPG': 'Materials', 'VPB': 'Banking', 'TPB': 'Banking', 'MBB': 'Banking', 'HDB': 'Banking',
    'ACB': 'Banking', 'STB': 'Banking', 'EIB': 'Banking', 'LPB': 'Banking', 'PDR': 'Real Estate',
    'GEX': 'Industrials', 'KDH': 'Real Estate', 'DPM': 'Materials', 'VJC': 'Airlines', 'SSI': 'Financials',
  };

  static Future<Fundamentals> getFundamentals(String symbol) async {
    // Try cache first
    final cached = await CacheService.getCachedFundamentals(symbol);
    if (cached is Map<String, dynamic>) {
      return Fundamentals.fromJson(cached);
    }

    if (_useRealAPI) {
      try {
        final resp = await http.get(
          Uri.parse('$_baseUrl/api/fundamentals?symbol=$symbol'),
          headers: {'Accept': 'application/json'},
        ).timeout(const Duration(seconds: 10));
        if (resp.statusCode == 200) {
          final jsonData = json.decode(resp.body) as Map<String, dynamic>;
          final f = Fundamentals.fromJson(jsonData);
          await CacheService.cacheFundamentals(f);
          return f;
        }
      } catch (e) {
        debugPrint('Fundamentals API error: $e');
      }
    }

    // Fallback to mock data
    final f = _generateMockFundamentals(symbol);
    await CacheService.cacheFundamentals(f);
    return f;
  }

  static Fundamentals _generateMockFundamentals(String symbol) {
    final rnd = Random(symbol.hashCode);
    final sector = sectorMap[symbol] ?? 'General';

    // Generate plausible ranges by sector
    double basePE;
    switch (sector) {
      case 'Banking': basePE = 8 + rnd.nextDouble() * 6; break;
      case 'Technology': basePE = 12 + rnd.nextDouble() * 12; break;
      case 'Real Estate': basePE = 6 + rnd.nextDouble() * 8; break;
      default: basePE = 8 + rnd.nextDouble() * 10; break;
    }

    final marketCap = 1e12 + rnd.nextDouble() * 8e12; // 1-9T VND
    final pe = basePE;
    final pb = 0.8 + rnd.nextDouble() * 3.0;
    final ps = 0.5 + rnd.nextDouble() * 2.0;
    final roe = 8 + rnd.nextDouble() * 20; // 8-28%
    final roa = 1 + rnd.nextDouble() * 8; // 1-9%
    final netMargin = 5 + rnd.nextDouble() * 20; // 5-25%
    final debtToEquity = 0.2 + rnd.nextDouble() * 2.0; // 0.2-2.2
    final revenueGrowthYoY = -5 + rnd.nextDouble() * 35; // -5% to 30%
    final epsGrowthYoY = -5 + rnd.nextDouble() * 40; // -5% to 35%
    final dividendYield = rnd.nextDouble() * 5; // 0-5%
    final fcfMargin = -5 + rnd.nextDouble() * 20; // -5% to 15%

    return Fundamentals(
      symbol: symbol,
      sector: sector,
      marketCap: marketCap,
      pe: pe,
      pb: pb,
      ps: ps,
      roe: roe,
      roa: roa,
      netMargin: netMargin,
      debtToEquity: debtToEquity,
      revenueGrowthYoY: revenueGrowthYoY,
      epsGrowthYoY: epsGrowthYoY,
      dividendYield: dividendYield,
      fcfMargin: fcfMargin,
      updatedAt: DateTime.now(),
    );
  }

  static Future<Map<String, Fundamentals>> getFundamentalsForVN30() async {
    final stocks = await StockService.getVN30Stocks();
    final entries = await Future.wait(stocks.map((s) async {
      final f = await getFundamentals(s.symbol);
      return MapEntry(s.symbol, f);
    }));
    return Map<String, Fundamentals>.fromEntries(entries);
  }
}
