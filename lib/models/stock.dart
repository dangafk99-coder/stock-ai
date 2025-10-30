import 'package:json_annotation/json_annotation.dart';

part 'stock.g.dart';

@JsonSerializable()
class Stock {
  final String symbol;
  final String name;
  final double price;
  final double change;
  final double changePercent;
  final double volume;
  final DateTime lastUpdate;

  Stock({
    required this.symbol,
    required this.name,
    required this.price,
    required this.change,
    required this.changePercent,
    required this.volume,
    required this.lastUpdate,
  });

  factory Stock.fromJson(Map<String, dynamic> json) => _$StockFromJson(json);
  Map<String, dynamic> toJson() => _$StockToJson(this);

  bool get isPositive => change >= 0;
}

@JsonSerializable()
class StockPrice {
  final DateTime date;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;

  StockPrice({
    required this.date,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  factory StockPrice.fromJson(Map<String, dynamic> json) => _$StockPriceFromJson(json);
  Map<String, dynamic> toJson() => _$StockPriceToJson(this);
}

@JsonSerializable()
class TechnicalIndicators {
  final double? rsi;
  final double? macd;
  final double? macdSignal;
  final double? macdHistogram;
  final double? ema12;
  final double? ema26;
  final double? bollingerUpper;
  final double? bollingerMiddle;
  final double? bollingerLower;

  TechnicalIndicators({
    this.rsi,
    this.macd,
    this.macdSignal,
    this.macdHistogram,
    this.ema12,
    this.ema26,
    this.bollingerUpper,
    this.bollingerMiddle,
    this.bollingerLower,
  });

  factory TechnicalIndicators.fromJson(Map<String, dynamic> json) => _$TechnicalIndicatorsFromJson(json);
  Map<String, dynamic> toJson() => _$TechnicalIndicatorsToJson(this);
}

@JsonSerializable()
class AIPrediction {
  final String signal; // 'BUY', 'SELL', 'HOLD'
  final double confidence;
  final double targetPrice;
  final DateTime predictionDate;

  AIPrediction({
    required this.signal,
    required this.confidence,
    required this.targetPrice,
    required this.predictionDate,
  });

  factory AIPrediction.fromJson(Map<String, dynamic> json) => _$AIPredictionFromJson(json);
  Map<String, dynamic> toJson() => _$AIPredictionToJson(this);
}