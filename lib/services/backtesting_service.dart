import 'package:flutter/foundation.dart';
import 'dart:math';
import '../models/stock.dart';
import '../models/backtesting.dart';
import '../services/technical_analysis_service.dart';
import 'cache_service.dart';

class BacktestingService {
  static const String _kBacktestsKey = 'backtests';

  /// Run backtest for a stock using technical indicators
  static Future<BacktestResult> runBacktest({
    required String symbol,
    required List<StockPrice> prices,
    required String strategy,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final predictions = <PredictionHistory>[];
      int correctCount = 0;
      double totalProfit = 0;
      double maxDrawdown = 0;

      // Filter prices within date range
      final filteredPrices = prices
          .where((p) => p.date.isAfter(startDate) && p.date.isBefore(endDate))
          .toList();

      if (filteredPrices.length < 2) {
        return _createEmptyResult(symbol, startDate, endDate, strategy);
      }

      // Generate predictions based on strategy
      for (int i = 50; i < filteredPrices.length - 1; i++) {
        final historicalData = filteredPrices.sublist(0, i);
        final currentPrice = filteredPrices[i].close;
        final nextPrice = filteredPrices[i + 1].close;

        final signal = _generateSignal(historicalData, strategy);
        final confidence = _calculateConfidence(historicalData, strategy);
        final targetPrice = _calculateTargetPrice(currentPrice, signal, confidence);

        final profitPercent = ((nextPrice - currentPrice) / currentPrice) * 100;
        final isProfitable = (signal == 'BUY' && profitPercent > 0) ||
            (signal == 'SELL' && profitPercent < 0);

        if (isProfitable) correctCount++;
        totalProfit += profitPercent;

        predictions.add(
          PredictionHistory(
            id: '${symbol}_$i',
            symbol: symbol,
            signal: signal,
            confidence: confidence,
            targetPrice: targetPrice,
            actualPrice: nextPrice,
            isProfitable: isProfitable,
            profitPercent: profitPercent,
            predictionDate: filteredPrices[i].date,
            actualDate: filteredPrices[i + 1].date,
            notes: '$strategy strategy prediction',
          ),
        );
      }

      // Calculate metrics
      final accuracy =
          predictions.isEmpty ? 0 : (correctCount / predictions.length) * 100;
      final avgProfitPercent =
          predictions.isEmpty ? 0 : totalProfit / predictions.length;
      final sharpeRatio = _calculateSharpeRatio(predictions);
      maxDrawdown = _calculateMaxDrawdown(predictions);

      final backtest = BacktestResult(
        id: '${symbol}_${DateTime.now().millisecondsSinceEpoch}',
        symbol: symbol,
        startDate: startDate,
        endDate: endDate,
        totalPredictions: predictions.length,
        correctPredictions: correctCount,
        accuracy: (accuracy).toDouble(),
        totalProfit: totalProfit,
        profitPercent: (avgProfitPercent).toDouble(),
        maxDrawdown: maxDrawdown,
        sharpeRatio: sharpeRatio,
        predictions: predictions,
        strategy: strategy,
      );

      return backtest;
    } catch (e) {
      debugPrint('Error running backtest: $e');
      return _createEmptyResult(symbol, startDate, endDate, strategy);
    }
  }

  /// Save backtest result
  static Future<bool> saveBacktest(
    String userId,
    BacktestResult result,
  ) async {
    try {
      final backtests = await getBacktests(userId);
      backtests.add(result);

      final jsonData = backtests.map((b) => b.toJson()).toList();
      await CacheService.save('${_kBacktestsKey}_$userId', jsonData);
      return true;
    } catch (e) {
      debugPrint('Error saving backtest: $e');
      return false;
    }
  }

  /// Get all backtests for user
  static Future<List<BacktestResult>> getBacktests(String userId) async {
    try {
      final data = await CacheService.get('${_kBacktestsKey}_$userId');
      if (data == null) return [];

      if (data is List) {
        return data
            .map((item) => BacktestResult.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } catch (e) {
      debugPrint('Error loading backtests: $e');
      return [];
    }
  }

  /// Get backtests for specific symbol
  static Future<List<BacktestResult>> getBacktestsForSymbol(
    String userId,
    String symbol,
  ) async {
    final all = await getBacktests(userId);
    return all.where((b) => b.symbol == symbol).toList();
  }

  /// Delete a backtest
  static Future<bool> deleteBacktest(
    String userId,
    String backtestId,
  ) async {
    try {
      final backtests = await getBacktests(userId);
      backtests.removeWhere((b) => b.id == backtestId);

      final jsonData = backtests.map((b) => b.toJson()).toList();
      await CacheService.save('${_kBacktestsKey}_$userId', jsonData);
      return true;
    } catch (e) {
      debugPrint('Error deleting backtest: $e');
      return false;
    }
  }

  // Private helper methods
  static String _generateSignal(List<StockPrice> historicalData, String strategy) {
    if (historicalData.length < 20) return 'HOLD';

    switch (strategy) {
      case 'RSI':
        final rsi = TechnicalAnalysisService.calculateRSI(historicalData);
        if (rsi != null) {
          if (rsi < 30) return 'BUY';
          if (rsi > 70) return 'SELL';
        }
        break;

      case 'MACD':
        final macd = TechnicalAnalysisService.calculateMACD(historicalData);
        if (macd['macd']!.isNotEmpty && macd['signal']!.isNotEmpty) {
          final currentMACD = macd['macd']!.last;
          final currentSignal = macd['signal']!.last;
          if (currentMACD > currentSignal) return 'BUY';
          if (currentMACD < currentSignal) return 'SELL';
        }
        break;

      case 'BOLLINGER':
        final bb = TechnicalAnalysisService.calculateBollingerBands(historicalData);
        if (bb['upper']!.isNotEmpty) {
          final currentPrice = historicalData.last.close;
          final upperBand = bb['upper']!.last;
          final lowerBand = bb['lower']!.last;
          if (currentPrice <= lowerBand) return 'BUY';
          if (currentPrice >= upperBand) return 'SELL';
        }
        break;

      case 'COMBINED':
        // Use combination of all indicators
        final rsi = TechnicalAnalysisService.calculateRSI(historicalData);
        final macd = TechnicalAnalysisService.calculateMACD(historicalData);

        int buySignals = 0;
        int sellSignals = 0;

        if (rsi != null) {
          if (rsi < 30) buySignals++;
          if (rsi > 70) sellSignals++;
        }

        if (macd['macd']!.isNotEmpty && macd['signal']!.isNotEmpty) {
          if (macd['macd']!.last > macd['signal']!.last) buySignals++;
          if (macd['macd']!.last < macd['signal']!.last) sellSignals++;
        }

        if (buySignals > sellSignals) return 'BUY';
        if (sellSignals > buySignals) return 'SELL';
        break;
    }

    return 'HOLD';
  }

  static double _calculateConfidence(
    List<StockPrice> historicalData,
    String strategy,
  ) {
    // Calculate confidence based on indicator strength
    if (historicalData.length < 20) return 0.5;

    switch (strategy) {
      case 'RSI':
        final rsi = TechnicalAnalysisService.calculateRSI(historicalData);
        if (rsi != null) {
          if (rsi < 30) return 0.5 + (30 - rsi) / 100;
          if (rsi > 70) return 0.5 + (rsi - 70) / 100;
        }
        return 0.5;

      case 'MACD':
        final macd = TechnicalAnalysisService.calculateMACD(historicalData);
        if (macd['histogram']!.isNotEmpty) {
          final histogram = macd['histogram']!.last.abs();
          return min(0.5 + (histogram / 10), 1.0);
        }
        return 0.5;

      default:
        return 0.5;
    }
  }

  static double _calculateTargetPrice(
    double currentPrice,
    String signal,
    double confidence,
  ) {
    final priceChange = currentPrice * 0.02 * confidence; // 2% potential move

    if (signal == 'BUY') {
      return currentPrice + priceChange;
    } else if (signal == 'SELL') {
      return currentPrice - priceChange;
    }
    return currentPrice;
  }

  static double _calculateSharpeRatio(List<PredictionHistory> predictions) {
    if (predictions.isEmpty) return 0;

    final returns = predictions.map((p) => p.profitPercent).toList();
    if (returns.isEmpty) return 0;

    final meanReturn = returns.reduce((a, b) => a + b) / returns.length;
    final variance = returns
        .map((r) => pow(r - meanReturn, 2))
        .reduce((a, b) => a + b) /
        returns.length;
    final stdDev = sqrt(variance);

    if (stdDev == 0) return 0;
    return meanReturn / stdDev;
  }

  static double _calculateMaxDrawdown(List<PredictionHistory> predictions) {
    if (predictions.isEmpty) return 0;

    double maxGain = 0;
    double maxDrawdown = 0;

    for (final prediction in predictions) {
      if (prediction.profitPercent > 0) {
        maxGain = max(maxGain, maxGain + prediction.profitPercent);
      } else {
        final drawdown = maxGain + prediction.profitPercent;
        maxDrawdown = max(maxDrawdown, maxGain - drawdown);
      }
    }

    return maxDrawdown;
  }

  static BacktestResult _createEmptyResult(
    String symbol,
    DateTime startDate,
    DateTime endDate,
    String strategy,
  ) {
    return BacktestResult(
      id: '${symbol}_${DateTime.now().millisecondsSinceEpoch}',
      symbol: symbol,
      startDate: startDate,
      endDate: endDate,
      totalPredictions: 0,
      correctPredictions: 0,
      accuracy: 0,
      totalProfit: 0,
      profitPercent: 0,
      maxDrawdown: 0,
      sharpeRatio: 0,
      predictions: [],
      strategy: strategy,
    );
  }
}
