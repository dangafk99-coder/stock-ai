import 'package:json_annotation/json_annotation.dart';

part 'backtesting.g.dart';

@JsonSerializable()
class PredictionHistory {
  final String id;
  final String symbol;
  final String signal; // 'BUY', 'SELL', 'HOLD'
  final double confidence;
  final double targetPrice;
  final double actualPrice;
  final bool isProfitable;
  final double profitPercent;
  final DateTime predictionDate;
  final DateTime? actualDate;
  final String notes;

  PredictionHistory({
    required this.id,
    required this.symbol,
    required this.signal,
    required this.confidence,
    required this.targetPrice,
    required this.actualPrice,
    required this.isProfitable,
    required this.profitPercent,
    required this.predictionDate,
    this.actualDate,
    required this.notes,
  });

  factory PredictionHistory.fromJson(Map<String, dynamic> json) =>
      _$PredictionHistoryFromJson(json);

  Map<String, dynamic> toJson() => _$PredictionHistoryToJson(this);

  PredictionHistory copyWith({
    String? id,
    String? symbol,
    String? signal,
    double? confidence,
    double? targetPrice,
    double? actualPrice,
    bool? isProfitable,
    double? profitPercent,
    DateTime? predictionDate,
    DateTime? actualDate,
    String? notes,
  }) {
    return PredictionHistory(
      id: id ?? this.id,
      symbol: symbol ?? this.symbol,
      signal: signal ?? this.signal,
      confidence: confidence ?? this.confidence,
      targetPrice: targetPrice ?? this.targetPrice,
      actualPrice: actualPrice ?? this.actualPrice,
      isProfitable: isProfitable ?? this.isProfitable,
      profitPercent: profitPercent ?? this.profitPercent,
      predictionDate: predictionDate ?? this.predictionDate,
      actualDate: actualDate ?? this.actualDate,
      notes: notes ?? this.notes,
    );
  }
}

@JsonSerializable()
class BacktestResult {
  final String id;
  final String symbol;
  final DateTime startDate;
  final DateTime endDate;
  final int totalPredictions;
  final int correctPredictions;
  final double accuracy;
  final double totalProfit;
  final double profitPercent;
  final double maxDrawdown;
  final double sharpeRatio;
  final List<PredictionHistory> predictions;
  final String strategy; // 'RSI', 'MACD', 'BOLLINGER', 'COMBINED'

  BacktestResult({
    required this.id,
    required this.symbol,
    required this.startDate,
    required this.endDate,
    required this.totalPredictions,
    required this.correctPredictions,
    required this.accuracy,
    required this.totalProfit,
    required this.profitPercent,
    required this.maxDrawdown,
    required this.sharpeRatio,
    required this.predictions,
    required this.strategy,
  });

  factory BacktestResult.fromJson(Map<String, dynamic> json) =>
      _$BacktestResultFromJson(json);

  Map<String, dynamic> toJson() => _$BacktestResultToJson(this);

  BacktestResult copyWith({
    String? id,
    String? symbol,
    DateTime? startDate,
    DateTime? endDate,
    int? totalPredictions,
    int? correctPredictions,
    double? accuracy,
    double? totalProfit,
    double? profitPercent,
    double? maxDrawdown,
    double? sharpeRatio,
    List<PredictionHistory>? predictions,
    String? strategy,
  }) {
    return BacktestResult(
      id: id ?? this.id,
      symbol: symbol ?? this.symbol,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      totalPredictions: totalPredictions ?? this.totalPredictions,
      correctPredictions: correctPredictions ?? this.correctPredictions,
      accuracy: accuracy ?? this.accuracy,
      totalProfit: totalProfit ?? this.totalProfit,
      profitPercent: profitPercent ?? this.profitPercent,
      maxDrawdown: maxDrawdown ?? this.maxDrawdown,
      sharpeRatio: sharpeRatio ?? this.sharpeRatio,
      predictions: predictions ?? this.predictions,
      strategy: strategy ?? this.strategy,
    );
  }
}
