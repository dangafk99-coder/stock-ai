// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'backtesting.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PredictionHistory _$PredictionHistoryFromJson(Map<String, dynamic> json) =>
    PredictionHistory(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      signal: json['signal'] as String,
      confidence: (json['confidence'] as num).toDouble(),
      targetPrice: (json['targetPrice'] as num).toDouble(),
      actualPrice: (json['actualPrice'] as num).toDouble(),
      isProfitable: json['isProfitable'] as bool,
      profitPercent: (json['profitPercent'] as num).toDouble(),
      predictionDate: DateTime.parse(json['predictionDate'] as String),
      actualDate: json['actualDate'] == null
          ? null
          : DateTime.parse(json['actualDate'] as String),
      notes: json['notes'] as String,
    );

Map<String, dynamic> _$PredictionHistoryToJson(PredictionHistory instance) =>
    <String, dynamic>{
      'id': instance.id,
      'symbol': instance.symbol,
      'signal': instance.signal,
      'confidence': instance.confidence,
      'targetPrice': instance.targetPrice,
      'actualPrice': instance.actualPrice,
      'isProfitable': instance.isProfitable,
      'profitPercent': instance.profitPercent,
      'predictionDate': instance.predictionDate.toIso8601String(),
      'actualDate': instance.actualDate?.toIso8601String(),
      'notes': instance.notes,
    };

BacktestResult _$BacktestResultFromJson(Map<String, dynamic> json) =>
    BacktestResult(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      totalPredictions: (json['totalPredictions'] as num).toInt(),
      correctPredictions: (json['correctPredictions'] as num).toInt(),
      accuracy: (json['accuracy'] as num).toDouble(),
      totalProfit: (json['totalProfit'] as num).toDouble(),
      profitPercent: (json['profitPercent'] as num).toDouble(),
      maxDrawdown: (json['maxDrawdown'] as num).toDouble(),
      sharpeRatio: (json['sharpeRatio'] as num).toDouble(),
      predictions: (json['predictions'] as List<dynamic>)
          .map((e) => PredictionHistory.fromJson(e as Map<String, dynamic>))
          .toList(),
      strategy: json['strategy'] as String,
    );

Map<String, dynamic> _$BacktestResultToJson(BacktestResult instance) =>
    <String, dynamic>{
      'id': instance.id,
      'symbol': instance.symbol,
      'startDate': instance.startDate.toIso8601String(),
      'endDate': instance.endDate.toIso8601String(),
      'totalPredictions': instance.totalPredictions,
      'correctPredictions': instance.correctPredictions,
      'accuracy': instance.accuracy,
      'totalProfit': instance.totalProfit,
      'profitPercent': instance.profitPercent,
      'maxDrawdown': instance.maxDrawdown,
      'sharpeRatio': instance.sharpeRatio,
      'predictions': instance.predictions,
      'strategy': instance.strategy,
    };
