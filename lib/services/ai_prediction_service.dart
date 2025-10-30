import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'dart:convert';
import 'dart:math' as math;
import '../models/stock.dart';
import 'technical_analysis_service.dart';

class AIPredictionService {
  static Interpreter? _interpreter;
  static bool _isInitialized = false;
  static double _temperature = 1.0;

  // Model configuration
  static const int _sequenceLength = 60;
  static const int _numFeatures = 18;
  static const int _numClasses = 3;
  
  // Labels
  static const Map<int, String> _labels = {
    0: 'SELL',
    1: 'HOLD', 
    2: 'BUY'
  };

  /// Initialize TensorFlow Lite model
  static Future<bool> initialize({String modelPath = 'assets/models/stock_lstm_model.tflite'}) async {
    try {
      if (_isInitialized) return true;

      // Load model from assets
      _interpreter = await Interpreter.fromAsset(modelPath);
      
      // Get input and output details
      final inputTensors = _interpreter!.getInputTensors();
      final outputTensors = _interpreter!.getOutputTensors();
      
      debugPrint('AI Model loaded successfully!');
      debugPrint('Input shape: ${inputTensors.first.shape}');
      debugPrint('Output shape: ${outputTensors.first.shape}');
      
      // Try load temperature from model_info.json
      try {
        final infoStr = await rootBundle.loadString('assets/models/model_info.json');
        if (infoStr.isNotEmpty) {
          final map = jsonDecode(infoStr) as Map<String, dynamic>;
          _temperature = (map['temperature'] as num?)?.toDouble() ?? 1.0;
        }
      } catch (_) {}
      
      _isInitialized = true;
      return true;
    } catch (e) {
      debugPrint('Error loading AI model: $e');
      return false;
    }
  }

  /// Predict stock direction using AI model
  static Future<AIPrediction?> predictStock(String symbol, List<StockPrice> priceHistory) async {
    if (!_isInitialized) {
      final initialized = await initialize();
      if (!initialized) {
        // Heuristic fallback using technical analysis when model can't be loaded
        if (priceHistory.isEmpty) {
          return _createFallbackPrediction('Model not available and no data');
        }
        final analysis = TechnicalAnalysisService.generateSignals(priceHistory);
        final overallSignal = (analysis['signal'] as String?) ?? 'HOLD';
        final strength = (analysis['strength'] as num?)?.toDouble() ?? 0.5;
        final confidence = (0.4 + (strength - 0.5).abs()).clamp(0.3, 0.8);
        final currentPrice = priceHistory.last.close;
        final targetPrice = _calculateTargetPrice(currentPrice, overallSignal, confidence);
        return AIPrediction(
          signal: overallSignal,
          confidence: confidence,
          targetPrice: targetPrice,
          predictionDate: DateTime.now(),
        );
      }
    }

    try {
      // Check if we have enough data
      if (priceHistory.length < _sequenceLength) {
        return _createFallbackPrediction('Insufficient data for prediction');
      }

      // Prepare features
      final features = _prepareFeatures(priceHistory);
      if (features.isEmpty) {
        return _createFallbackPrediction('Unable to prepare features');
      }

      // Take the last 60 days for prediction
      final inputSequence = features.length >= _sequenceLength 
          ? features.sublist(features.length - _sequenceLength)
          : features;

      // Pad with zeros if needed
      while (inputSequence.length < _sequenceLength) {
        inputSequence.insert(0, List.filled(_numFeatures, 0.0));
      }

      // Convert to input tensor [1, 60, _numFeatures]
      final input = Float32List(_sequenceLength * _numFeatures);
      for (int i = 0; i < _sequenceLength; i++) {
        for (int j = 0; j < _numFeatures; j++) {
          input[i * _numFeatures + j] = inputSequence[i][j].toDouble();
        }
      }

      // Reshape input
      final inputTensor = input.reshape([1, _sequenceLength, _numFeatures]);
      final output = List.filled(1 * _numClasses, 0.0).reshape([1, _numClasses]);

      // Run inference
      _interpreter!.run(inputTensor, output);

      // Process output
      var predictions = List<double>.from(output[0] as List<double>);
      if (_temperature != 1.0) {
        predictions = _applyTemperature(predictions, _temperature);
      }
      final maxIndex = _getMaxIndex(predictions);
      // Decision thresholding: low confidence -> HOLD
      final maxProb = predictions[maxIndex];
      String signal = _labels[maxIndex] ?? 'HOLD';
      if (maxProb < 0.45) {
        signal = 'HOLD';
      }
      final confidence = maxProb;
      
      // Calculate target price based on current price and prediction
      final currentPrice = priceHistory.last.close;
      final targetPrice = _calculateTargetPrice(currentPrice, signal, confidence);

      return AIPrediction(
        signal: signal,
        confidence: confidence,
        targetPrice: targetPrice,
        predictionDate: DateTime.now(),
      );

    } catch (e) {
      debugPrint('Error during AI prediction: $e');
      return _createFallbackPrediction('Prediction error: $e');
    }
  }

  /// Prepare features from price history
  static List<List<double>> _prepareFeatures(List<StockPrice> prices) {
    try {
      final features = <List<double>>[];
      
      // Calculate technical indicators
      
      for (int i = 0; i < prices.length; i++) {
        final currentPrices = prices.sublist(0, i + 1);
        
        // Basic price features
        final close = prices[i].close;
        final volume = prices[i].volume;
        
        // Calculate RSI
        double? rsi;
        if (i >= 14) {
          rsi = TechnicalAnalysisService.calculateRSI(currentPrices);
        }
        
        // Calculate EMAs
        final ema12 = TechnicalAnalysisService.calculateEMA(currentPrices, period: 12);
        final ema26 = TechnicalAnalysisService.calculateEMA(currentPrices, period: 26);
        
        // Calculate MACD
        final macd = TechnicalAnalysisService.calculateMACD(currentPrices);
        
        // Simple moving averages
        double sma5 = close;
        double sma20 = close;
        
        if (i >= 4) {
          sma5 = currentPrices.sublist(i - 4, i + 1)
              .map((p) => p.close)
              .reduce((a, b) => a + b) / 5;
        }
        
        if (i >= 19) {
          sma20 = currentPrices.sublist(i - 19, i + 1)
              .map((p) => p.close)
              .reduce((a, b) => a + b) / 20;
        }

        // Price changes
        final priceChange = i > 0 ? (close - prices[i-1].close) / prices[i-1].close : 0.0;
        final priceChange5d = i >= 5 ? (close - prices[i-5].close) / prices[i-5].close : 0.0;

        // Bollinger Bands
        final bollinger = TechnicalAnalysisService.calculateBollingerBands(currentPrices);
        final bbUpper = bollinger['upper']?.isNotEmpty == true ? bollinger['upper']!.last : close * 1.02;
        final bbMiddle = bollinger['middle']?.isNotEmpty == true ? bollinger['middle']!.last : close;
        final bbLower = bollinger['lower']?.isNotEmpty == true ? bollinger['lower']!.last : close * 0.98;

        // Volume SMA
        double volumeSma = volume;
        if (i >= 19) {
          volumeSma = currentPrices.sublist(i - 19, i + 1)
              .map((p) => p.volume)
              .reduce((a, b) => a + b) / 20;
        }

        // ATR (14) percent
        double? atrPct;
        if (currentPrices.length >= 15) {
          double trMax(double h, double l, double pc) => [
            (h - l).abs(),
            (h - pc).abs(),
            (l - pc).abs(),
          ].reduce((a, b) => a > b ? a : b);
          final trs = <double>[];
          for (int k = currentPrices.length - 14; k < currentPrices.length; k++) {
            final prevClose = k > 0 ? currentPrices[k - 1].close : currentPrices[k].close;
            trs.add(trMax(currentPrices[k].high, currentPrices[k].low, prevClose));
          }
          final atr = trs.reduce((a, b) => a + b) / trs.length;
          atrPct = (atr / close).clamp(0.0, double.infinity);
        }
        // OBV
        double obv = 0.0;
        for (int k = 1; k < currentPrices.length; k++) {
          final diff = currentPrices[k].close - currentPrices[k - 1].close;
          final sign = diff > 0 ? 1.0 : (diff < 0 ? -1.0 : 0.0);
          obv += sign * currentPrices[k].volume;
        }
        // Stochastic %K (14)
        double? stochK;
        if (currentPrices.length >= 14) {
          final last14 = currentPrices.sublist(currentPrices.length - 14);
          final hh = last14.map((p) => p.high).reduce((a, b) => a > b ? a : b);
          final ll = last14.map((p) => p.low).reduce((a, b) => a < b ? a : b);
          stochK = ((close - ll) / ((hh - ll) == 0 ? 1 : (hh - ll)) * 100).clamp(0.0, 100.0);
        }

        // Create feature vector [18 features]
        final featureVector = [
          _normalize(close, 1000, 1000000),           // 0: close price
          _normalize(volume, 0, 50000000),            // 1: volume
          _normalize(sma5, 1000, 1000000),            // 2: SMA 5
          _normalize(sma20, 1000, 1000000),           // 3: SMA 20
          _normalize(ema12.isNotEmpty ? ema12.last : close, 1000, 1000000),  // 4: EMA 12
          _normalize(ema26.isNotEmpty ? ema26.last : close, 1000, 1000000),  // 5: EMA 26
          _normalize(macd['macd']?.isNotEmpty == true ? macd['macd']!.last : 0, -10000, 10000), // 6: MACD
          _normalize(macd['signal']?.isNotEmpty == true ? macd['signal']!.last : 0, -10000, 10000), // 7: MACD Signal
          _normalize(rsi ?? 50, 0, 100),              // 8: RSI
          _normalize(bbUpper, 1000, 1000000),         // 9: Bollinger Upper
          _normalize(bbMiddle, 1000, 1000000),        // 10: Bollinger Middle
          _normalize(bbLower, 1000, 1000000),         // 11: Bollinger Lower
          _normalize(volumeSma, 0, 50000000),         // 12: Volume SMA
          _normalize(priceChange, -0.1, 0.1),         // 13: Price change
          _normalize(priceChange5d, -0.2, 0.2),       // 14: Price change 5d
          _normalize(atrPct ?? 0.0, 0.0, 0.2),        // 15: ATR pct
          _normalize(obv, -1000000000, 1000000000),   // 16: OBV
          _normalize(stochK ?? 50, 0, 100),           // 17: Stoch %K
        ];

        features.add(featureVector);
      }

      return features;
    } catch (e) {
      debugPrint('Error preparing features: $e');
      return [];
    }
  }

  /// Normalize value to 0-1 range
  static double _normalize(double value, double min, double max) {
    if (max == min) return 0.5;
    return ((value - min) / (max - min)).clamp(0.0, 1.0);
  }

  /// Get index of maximum value
  static int _getMaxIndex(List<double> predictions) {
    double maxValue = predictions[0];
    int maxIndex = 0;
    
    for (int i = 1; i < predictions.length; i++) {
      if (predictions[i] > maxValue) {
        maxValue = predictions[i];
        maxIndex = i;
      }
    }
    
    return maxIndex;
  }

  static List<double> _applyTemperature(List<double> probs, double T) {
    final powed = probs.map((p) => math.pow(p, 1.0 / T).toDouble()).toList();
    final s = powed.fold<double>(0.0, (a, b) => a + b);
    return s == 0 ? probs : powed.map((v) => v / s).toList();
  }

  /// Calculate target price based on prediction
  static double _calculateTargetPrice(double currentPrice, String signal, double confidence) {
    switch (signal) {
      case 'BUY':
        // Target 3-7% increase based on confidence
        final increase = 0.03 + (confidence * 0.04);
        return currentPrice * (1 + increase);
      case 'SELL':
        // Target 3-7% decrease based on confidence
        final decrease = 0.03 + (confidence * 0.04);
        return currentPrice * (1 - decrease);
      case 'HOLD':
      default:
        // Target ±1% based on confidence
        final change = (confidence - 0.5) * 0.02;
        return currentPrice * (1 + change);
    }
  }

  /// Create fallback prediction when AI model fails
  static AIPrediction _createFallbackPrediction(String reason) {
    return AIPrediction(
      signal: 'HOLD',
      confidence: 0.5,
      targetPrice: 0.0, // Will be set based on current price
      predictionDate: DateTime.now(),
    );
  }

  /// Get prediction confidence level text
  static String getConfidenceText(double confidence) {
    if (confidence >= 0.8) return 'Rất cao';
    if (confidence >= 0.6) return 'Cao';
    if (confidence >= 0.4) return 'Trung bình';
    return 'Thấp';
  }

  /// Get prediction color based on signal
  static int getSignalColor(String signal) {
    switch (signal) {
      case 'BUY':
        return 0xFF4CAF50; // Green
      case 'SELL':
        return 0xFFF44336; // Red
      case 'HOLD':
      default:
        return 0xFFFF9800; // Orange
    }
  }

  /// Generate detailed explanation for the prediction
  static String generateExplanation(AIPrediction prediction, List<StockPrice> priceHistory) {
    if (priceHistory.isEmpty) return 'Không đủ dữ liệu để phân tích';

    final currentPrice = priceHistory.last.close;
    final priceChange = priceHistory.length > 1 
        ? ((currentPrice - priceHistory[priceHistory.length - 2].close) / priceHistory[priceHistory.length - 2].close) * 100
        : 0.0;

    final confidenceText = getConfidenceText(prediction.confidence);
    
    String explanation = 'AI dự đoán ${prediction.signal} với độ tin cậy $confidenceText (${(prediction.confidence * 100).toStringAsFixed(1)}%). ';
    
    switch (prediction.signal) {
      case 'BUY':
        explanation += 'Mô hình nhận diện các tín hiệu tích cực từ dữ liệu giá và khối lượng, ';
        explanation += 'cho thấy khả năng tăng giá trong 3-5 ngày tới. ';
        if (priceChange > 0) {
          explanation += 'Xu hướng tăng hiện tại hỗ trợ cho dự đoán này.';
        }
        break;
      case 'SELL':
        explanation += 'Mô hình phát hiện các tín hiệu tiêu cực, ';
        explanation += 'dự báo khả năng giảm giá trong thời gian tới. ';
        if (priceChange < 0) {
          explanation += 'Xu hướng giảm gần đây củng cố dự đoán này.';
        }
        break;
      case 'HOLD':
        explanation += 'Thị trường đang trong trạng thái cân bằng, ';
        explanation += 'chưa có tín hiệu rõ ràng cho việc mua hoặc bán. ';
        explanation += 'Nên theo dõi thêm để đưa ra quyết định phù hợp.';
        break;
    }

    return explanation;
  }

  /// Dispose resources
  static void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isInitialized = false;
  }

  /// FOR TESTING ONLY: Set a mock interpreter
  @visibleForTesting
  static void debugSetInterpreter(Interpreter interpreter) {
    _interpreter = interpreter;
    _isInitialized = true;
  }
}