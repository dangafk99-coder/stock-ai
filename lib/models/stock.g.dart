// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stock.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Stock _$StockFromJson(Map<String, dynamic> json) => Stock(
      symbol: json['symbol'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      change: (json['change'] as num).toDouble(),
      changePercent: (json['changePercent'] as num).toDouble(),
      volume: (json['volume'] as num).toDouble(),
      lastUpdate: DateTime.parse(json['lastUpdate'] as String),
    );

Map<String, dynamic> _$StockToJson(Stock instance) => <String, dynamic>{
      'symbol': instance.symbol,
      'name': instance.name,
      'price': instance.price,
      'change': instance.change,
      'changePercent': instance.changePercent,
      'volume': instance.volume,
      'lastUpdate': instance.lastUpdate.toIso8601String(),
    };

StockPrice _$StockPriceFromJson(Map<String, dynamic> json) => StockPrice(
      date: DateTime.parse(json['date'] as String),
      open: (json['open'] as num).toDouble(),
      high: (json['high'] as num).toDouble(),
      low: (json['low'] as num).toDouble(),
      close: (json['close'] as num).toDouble(),
      volume: (json['volume'] as num).toDouble(),
    );

Map<String, dynamic> _$StockPriceToJson(StockPrice instance) =>
    <String, dynamic>{
      'date': instance.date.toIso8601String(),
      'open': instance.open,
      'high': instance.high,
      'low': instance.low,
      'close': instance.close,
      'volume': instance.volume,
    };

TechnicalIndicators _$TechnicalIndicatorsFromJson(Map<String, dynamic> json) =>
    TechnicalIndicators(
      rsi: (json['rsi'] as num?)?.toDouble(),
      macd: (json['macd'] as num?)?.toDouble(),
      macdSignal: (json['macdSignal'] as num?)?.toDouble(),
      macdHistogram: (json['macdHistogram'] as num?)?.toDouble(),
      ema12: (json['ema12'] as num?)?.toDouble(),
      ema26: (json['ema26'] as num?)?.toDouble(),
      bollingerUpper: (json['bollingerUpper'] as num?)?.toDouble(),
      bollingerMiddle: (json['bollingerMiddle'] as num?)?.toDouble(),
      bollingerLower: (json['bollingerLower'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$TechnicalIndicatorsToJson(
        TechnicalIndicators instance) =>
    <String, dynamic>{
      'rsi': instance.rsi,
      'macd': instance.macd,
      'macdSignal': instance.macdSignal,
      'macdHistogram': instance.macdHistogram,
      'ema12': instance.ema12,
      'ema26': instance.ema26,
      'bollingerUpper': instance.bollingerUpper,
      'bollingerMiddle': instance.bollingerMiddle,
      'bollingerLower': instance.bollingerLower,
    };

AIPrediction _$AIPredictionFromJson(Map<String, dynamic> json) => AIPrediction(
      signal: json['signal'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      targetPrice: (json['targetPrice'] as num).toDouble(),
      predictionDate: DateTime.parse(json['predictionDate'] as String),
    );

Map<String, dynamic> _$AIPredictionToJson(AIPrediction instance) =>
    <String, dynamic>{
      'signal': instance.signal,
      'confidence': instance.confidence,
      'targetPrice': instance.targetPrice,
      'predictionDate': instance.predictionDate.toIso8601String(),
    };
