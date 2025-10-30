import 'dart:math';
import '../models/stock.dart';

class TechnicalAnalysisService {
  /// Calculate RSI (Relative Strength Index)
  static double? calculateRSI(List<StockPrice> prices, {int period = 14}) {
    if (prices.length < period + 1) return null;

    double avgGain = 0;
    double avgLoss = 0;

    // Calculate initial average gain and loss
    for (int i = 1; i <= period; i++) {
      final change = prices[i].close - prices[i - 1].close;
      if (change > 0) {
        avgGain += change;
      } else {
        avgLoss += change.abs();
      }
    }
    
    avgGain /= period;
    avgLoss /= period;

    if (avgLoss == 0) return 100;

    final rs = avgGain / avgLoss;
    final rsi = 100 - (100 / (1 + rs));
    
    return rsi;
  }

  /// Calculate EMA (Exponential Moving Average)
  static List<double> calculateEMA(List<StockPrice> prices, {int period = 12}) {
    if (prices.isEmpty) return [];

    final ema = <double>[];
    final multiplier = 2.0 / (period + 1);

    // First EMA is just SMA
    double sum = 0;
    for (int i = 0; i < min(period, prices.length); i++) {
      sum += prices[i].close;
    }
    ema.add(sum / min(period, prices.length));

    // Calculate rest of EMA values
    for (int i = 1; i < prices.length; i++) {
      final currentEMA = (prices[i].close * multiplier) + (ema[i - 1] * (1 - multiplier));
      ema.add(currentEMA);
    }

    return ema;
  }

  /// Calculate MACD (Moving Average Convergence Divergence)
  static Map<String, List<double>> calculateMACD(List<StockPrice> prices) {
    final ema12 = calculateEMA(prices, period: 12);
    final ema26 = calculateEMA(prices, period: 26);

    if (ema12.length != ema26.length) {
      return {'macd': [], 'signal': [], 'histogram': []};
    }

    final macd = <double>[];
    for (int i = 0; i < ema12.length; i++) {
      macd.add(ema12[i] - ema26[i]);
    }

    // Calculate signal line (9-period EMA of MACD)
    final signal = _calculateEMAFromValues(macd, period: 9);
    
    // Calculate histogram
    final histogram = <double>[];
    final minLength = min(macd.length, signal.length);
    for (int i = 0; i < minLength; i++) {
      histogram.add(macd[i] - signal[i]);
    }

    return {
      'macd': macd,
      'signal': signal,
      'histogram': histogram,
    };
  }

  /// Calculate Bollinger Bands
  static Map<String, List<double>> calculateBollingerBands(
    List<StockPrice> prices, {
    int period = 20,
    double multiplier = 2.0,
  }) {
    if (prices.length < period) {
      return {'upper': [], 'middle': [], 'lower': []};
    }

    final upper = <double>[];
    final middle = <double>[];
    final lower = <double>[];

    for (int i = period - 1; i < prices.length; i++) {
      // Calculate SMA (middle band)
      double sum = 0;
      for (int j = i - period + 1; j <= i; j++) {
        sum += prices[j].close;
      }
      final sma = sum / period;
      middle.add(sma);

      // Calculate standard deviation
      double variance = 0;
      for (int j = i - period + 1; j <= i; j++) {
        variance += pow(prices[j].close - sma, 2);
      }
      final stdDev = sqrt(variance / period);

      upper.add(sma + (multiplier * stdDev));
      lower.add(sma - (multiplier * stdDev));
    }

    return {
      'upper': upper,
      'middle': middle,
      'lower': lower,
    };
  }

  /// Calculate Williams %R
  static double? calculateWilliamsR(List<StockPrice> prices, {int period = 14}) {
    if (prices.length < period) return null;

    final recentPrices = prices.takeLast(period).toList();
    final highest = recentPrices.map((p) => p.high).reduce(max);
    final lowest = recentPrices.map((p) => p.low).reduce(min);
    final currentClose = prices.last.close;

    if (highest == lowest) return -50; // Avoid division by zero

    final williamsR = ((highest - currentClose) / (highest - lowest)) * -100;
    return williamsR;
  }

  /// Generate trading signals based on technical indicators
  static Map<String, dynamic> generateSignals(List<StockPrice> prices) {
    if (prices.length < 50) {
      return {
        'signal': 'HOLD',
        'strength': 0.5,
        'reasons': ['Insufficient data for analysis'],
        'indicators': {},
      };
    }

    final rsi = calculateRSI(prices);
    final macd = calculateMACD(prices);
    final bollinger = calculateBollingerBands(prices);
    final williamsR = calculateWilliamsR(prices);

    final signals = <String>[];
    final reasons = <String>[];
    double strength = 0.5; // Neutral

    // RSI signals
    if (rsi != null) {
      if (rsi < 30) {
        signals.add('BUY');
        reasons.add('RSI oversold (${rsi.toStringAsFixed(1)})');
        strength += 0.2;
      } else if (rsi > 70) {
        signals.add('SELL');
        reasons.add('RSI overbought (${rsi.toStringAsFixed(1)})');
        strength -= 0.2;
      }
    }

    // MACD signals
    if (macd['macd']!.isNotEmpty && macd['signal']!.isNotEmpty) {
      final currentMACD = macd['macd']!.last;
      final currentSignal = macd['signal']!.last;
      final histogram = macd['histogram']!.last;

      if (currentMACD > currentSignal && histogram > 0) {
        signals.add('BUY');
        reasons.add('MACD bullish crossover');
        strength += 0.15;
      } else if (currentMACD < currentSignal && histogram < 0) {
        signals.add('SELL');
        reasons.add('MACD bearish crossover');
        strength -= 0.15;
      }
    }

    // Bollinger Bands signals
    if (bollinger['upper']!.isNotEmpty) {
      final currentPrice = prices.last.close;
      final upperBand = bollinger['upper']!.last;
      final lowerBand = bollinger['lower']!.last;

      if (currentPrice <= lowerBand) {
        signals.add('BUY');
        reasons.add('Price at lower Bollinger Band');
        strength += 0.1;
      } else if (currentPrice >= upperBand) {
        signals.add('SELL');
        reasons.add('Price at upper Bollinger Band');
        strength -= 0.1;
      }
    }

    // Williams %R signals
    if (williamsR != null) {
      if (williamsR <= -80) {
        signals.add('BUY');
        reasons.add('Williams %R oversold');
        strength += 0.05;
      } else if (williamsR >= -20) {
        signals.add('SELL');
        reasons.add('Williams %R overbought');
        strength -= 0.05;
      }
    }

    // Determine overall signal
    final buyCount = signals.where((s) => s == 'BUY').length;
    final sellCount = signals.where((s) => s == 'SELL').length;

    String overallSignal;
    if (buyCount > sellCount) {
      overallSignal = 'BUY';
    } else if (sellCount > buyCount) {
      overallSignal = 'SELL';
    } else {
      overallSignal = 'HOLD';
    }

    // Clamp strength between 0 and 1
    strength = strength.clamp(0.0, 1.0);

    return {
      'signal': overallSignal,
      'strength': strength,
      'reasons': reasons.isEmpty ? ['No clear signals'] : reasons,
      'indicators': {
        'rsi': rsi,
        'macd': macd['macd']?.last,
        'macdSignal': macd['signal']?.last,
        'macdHistogram': macd['histogram']?.last,
        'williamsR': williamsR,
        'bollingerUpper': bollinger['upper']?.last,
        'bollingerMiddle': bollinger['middle']?.last,
        'bollingerLower': bollinger['lower']?.last,
      },
    };
  }

  /// Calculate RSI values for all data points
  static List<double> calculateRSIValues(List<StockPrice> prices, {int period = 14}) {
    if (prices.length < period + 1) return [];

    final rsiValues = <double>[];

    for (int i = period; i < prices.length; i++) {
      double avgGain = 0;
      double avgLoss = 0;

      // Calculate average gain and loss for this period
      for (int j = i - period + 1; j <= i; j++) {
        final change = prices[j].close - prices[j - 1].close;
        if (change > 0) {
          avgGain += change;
        } else {
          avgLoss += change.abs();
        }
      }

      avgGain /= period;
      avgLoss /= period;

      if (avgLoss == 0) {
        rsiValues.add(100);
      } else {
        final rs = avgGain / avgLoss;
        final rsi = 100 - (100 / (1 + rs));
        rsiValues.add(rsi);
      }
    }

    return rsiValues;
  }

  /// Calculate MACD values for all data points
  static Map<String, List<double>> calculateMACDValues(List<StockPrice> prices) {
    return calculateMACD(prices);
  }

  // Helper method to calculate EMA from values
  static List<double> _calculateEMAFromValues(List<double> values, {int period = 9}) {
    if (values.isEmpty) return [];

    final ema = <double>[];
    final multiplier = 2.0 / (period + 1);

    // First EMA is just the first value or SMA
    ema.add(values.first);

    for (int i = 1; i < values.length; i++) {
      final currentEMA = (values[i] * multiplier) + (ema[i - 1] * (1 - multiplier));
      ema.add(currentEMA);
    }

    return ema;
  }
}

extension ListExtension<T> on List<T> {
  List<T> takeLast(int count) {
    if (count >= length) return this;
    return sublist(length - count);
  }
}