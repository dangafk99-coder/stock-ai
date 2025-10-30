// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'factor_scores.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

FactorScores _$FactorScoresFromJson(Map<String, dynamic> json) => FactorScores(
      symbol: json['symbol'] as String,
      sector: json['sector'] as String,
      growthScore: (json['growthScore'] as num).toDouble(),
      qualityScore: (json['qualityScore'] as num).toDouble(),
      valuationScore: (json['valuationScore'] as num).toDouble(),
      momentumScore: (json['momentumScore'] as num).toDouble(),
      compositeScore: (json['compositeScore'] as num).toDouble(),
      sectorRank: (json['sectorRank'] as num).toInt(),
      sectorSize: (json['sectorSize'] as num).toInt(),
      fairValue: (json['fairValue'] as num).toDouble(),
      marginOfSafety: (json['marginOfSafety'] as num).toDouble(),
      computedAt: DateTime.parse(json['computedAt'] as String),
      details: json['details'] as Map<String, dynamic>? ?? const {},
    );

Map<String, dynamic> _$FactorScoresToJson(FactorScores instance) =>
    <String, dynamic>{
      'symbol': instance.symbol,
      'sector': instance.sector,
      'growthScore': instance.growthScore,
      'qualityScore': instance.qualityScore,
      'valuationScore': instance.valuationScore,
      'momentumScore': instance.momentumScore,
      'compositeScore': instance.compositeScore,
      'sectorRank': instance.sectorRank,
      'sectorSize': instance.sectorSize,
      'fairValue': instance.fairValue,
      'marginOfSafety': instance.marginOfSafety,
      'computedAt': instance.computedAt.toIso8601String(),
      'details': instance.details,
    };
