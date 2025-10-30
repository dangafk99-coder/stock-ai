import 'package:json_annotation/json_annotation.dart';

part 'factor_scores.g.dart';

@JsonSerializable()
class FactorScores {
  final String symbol;
  final String sector;
  final double growthScore; // 0-100
  final double qualityScore; // 0-100
  final double valuationScore; // 0-100
  final double momentumScore; // 0-100
  final double compositeScore; // 0-100
  final int sectorRank; // 1 = best
  final int sectorSize; // number of peers
  final double fairValue; // VND
  final double marginOfSafety; // (-inf, 1]
  final DateTime computedAt;
  final Map<String, dynamic> details; // optional sub-metrics for UI

  FactorScores({
    required this.symbol,
    required this.sector,
    required this.growthScore,
    required this.qualityScore,
    required this.valuationScore,
    required this.momentumScore,
    required this.compositeScore,
    required this.sectorRank,
    required this.sectorSize,
    required this.fairValue,
    required this.marginOfSafety,
    required this.computedAt,
    this.details = const {},
  });

  factory FactorScores.fromJson(Map<String, dynamic> json) => _$FactorScoresFromJson(json);
  Map<String, dynamic> toJson() => _$FactorScoresToJson(this);
}
