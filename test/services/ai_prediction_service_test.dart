import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stock_prophet_vn/models/stock.dart';
import 'package:stock_prophet_vn/services/ai_prediction_service.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

// Mocks
class MockInterpreter extends Mock implements Interpreter {}
class MockTensor extends Mock implements Tensor {}

void main() {
  group('AIPredictionService', () {
    late MockInterpreter mockInterpreter;

    // Helper to create a list of stock prices
    List<StockPrice> generatePriceHistory(int count, double startPrice) {
      return List.generate(count, (index) {
        final price = startPrice + index * 100;
        return StockPrice(
          date: DateTime.now().subtract(Duration(days: count - index)),
          open: price,
          high: price + 50,
          low: price - 50,
          close: price,
          volume: 100000.0 + index * 1000,
        );
      });
    }

    setUp(() {
      mockInterpreter = MockInterpreter();
      
      // Mock the interpreter's input and output tensors
      final inputTensor = MockTensor();
      when(() => inputTensor.shape).thenReturn([1, 60, 18]);
      final outputTensor = MockTensor();
      when(() => outputTensor.shape).thenReturn([1, 3]);

      when(() => mockInterpreter.getInputTensors()).thenReturn([inputTensor]);
      when(() => mockInterpreter.getOutputTensors()).thenReturn([outputTensor]);
      when(() => mockInterpreter.close()).thenAnswer((_) async {});

      // Mock the run method
      // The `any()` matcher is used for the input and output buffers.
      when(() => mockInterpreter.run(any(), any())).thenAnswer((invocation) {
        final output = invocation.positionalArguments[1] as List<List<dynamic>>;
        // Simulate a strong "BUY" signal
        output[0] = <double>[0.1, 0.2, 0.7];
      });

      // Mock the static initialize method to use our mock interpreter
      AIPredictionService.debugSetInterpreter(mockInterpreter);

      // Mock rootBundle for model_info.json
      TestWidgetsFlutterBinding.ensureInitialized();
      TestWidgetsFlutterBinding.instance.defaultBinaryMessenger.setMockMessageHandler('flutter/assets', (ByteData? message) async {
        final String key = utf8.decode(message!.buffer.asUint8List());
        if (key == 'assets/models/model_info.json') {
          return utf8.encoder.convert('{"temperature": 1.0}').buffer.asByteData();
        }
        return null;
      });
    });

    tearDown(() {
      AIPredictionService.dispose();
      TestWidgetsFlutterBinding.instance.defaultBinaryMessenger.setMockMessageHandler('flutter/assets', null);
    });

    test('predictStock returns a valid prediction when model is initialized and has enough data', () async {
      // Arrange
      final priceHistory = generatePriceHistory(100, 50000); // 100 days of data

      // Act
      final prediction = await AIPredictionService.predictStock('FPT', priceHistory);

      // Assert
      expect(prediction, isNotNull);
      expect(prediction!.signal, 'BUY'); // Because we mocked the output to be [0.1, 0.2, 0.7]
      expect(prediction.confidence, greaterThan(0.6)); // Confidence should be the max probability
      expect(prediction.targetPrice, greaterThan(priceHistory.last.close)); // Buy signal should have a higher target price
      
      // Verify that the interpreter's run method was called
      verify(() => mockInterpreter.run(any(), any())).called(1);
    });

    test('predictStock returns fallback prediction if data is insufficient', () async {
      // Arrange
      final priceHistory = generatePriceHistory(50, 50000); // Only 50 days of data, less than required 60

      // Act
      final prediction = await AIPredictionService.predictStock('FPT', priceHistory);

      // Assert
      expect(prediction, isNotNull);
      // The fallback mechanism might use technical analysis, but for this test, we check if it didn't run the interpreter.
      // A simple check is that it returns a non-error state.
      // A more robust test would mock TechnicalAnalysisService, but this is a good start.
      expect(prediction!.signal, isNotEmpty);

      // Verify that the interpreter's run method was NOT called
      verifyNever(() => mockInterpreter.run(any(), any()));
    });

     test('predictStock defaults to HOLD if confidence is too low', () async {
      // Arrange
      // Change the mock interpreter's output for this specific test
      when(() => mockInterpreter.run(any(), any())).thenAnswer((invocation) {
        final output = invocation.positionalArguments[1] as List<List<dynamic>>;
        // Simulate a weak "BUY" signal (confidence < 0.45)
        output[0] = <double>[0.3, 0.25, 0.44];
      });

      final priceHistory = generatePriceHistory(100, 50000);

      // Act
      final prediction = await AIPredictionService.predictStock('FPT', priceHistory);

      // Assert
      expect(prediction, isNotNull);
      expect(prediction!.signal, 'HOLD'); // Should default to HOLD
      verify(() => mockInterpreter.run(any(), any())).called(1);
    });
  });
}
