// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stock_comparison.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StockComparison _$StockComparisonFromJson(Map<String, dynamic> json) =>
    StockComparison(
      id: json['id'] as String,
      name: json['name'] as String,
      symbols:
          (json['symbols'] as List<dynamic>).map((e) => e as String).toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$StockComparisonToJson(StockComparison instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'symbols': instance.symbols,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
