// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fundamentals.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Fundamentals _$FundamentalsFromJson(Map<String, dynamic> json) => Fundamentals(
      symbol: json['symbol'] as String,
      sector: json['sector'] as String,
      marketCap: (json['marketCap'] as num).toDouble(),
      pe: (json['pe'] as num).toDouble(),
      pb: (json['pb'] as num).toDouble(),
      ps: (json['ps'] as num).toDouble(),
      roe: (json['roe'] as num).toDouble(),
      roa: (json['roa'] as num).toDouble(),
      netMargin: (json['netMargin'] as num).toDouble(),
      debtToEquity: (json['debtToEquity'] as num).toDouble(),
      revenueGrowthYoY: (json['revenueGrowthYoY'] as num).toDouble(),
      epsGrowthYoY: (json['epsGrowthYoY'] as num).toDouble(),
      dividendYield: (json['dividendYield'] as num).toDouble(),
      fcfMargin: (json['fcfMargin'] as num).toDouble(),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$FundamentalsToJson(Fundamentals instance) =>
    <String, dynamic>{
      'symbol': instance.symbol,
      'sector': instance.sector,
      'marketCap': instance.marketCap,
      'pe': instance.pe,
      'pb': instance.pb,
      'ps': instance.ps,
      'roe': instance.roe,
      'roa': instance.roa,
      'netMargin': instance.netMargin,
      'debtToEquity': instance.debtToEquity,
      'revenueGrowthYoY': instance.revenueGrowthYoY,
      'epsGrowthYoY': instance.epsGrowthYoY,
      'dividendYield': instance.dividendYield,
      'fcfMargin': instance.fcfMargin,
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
