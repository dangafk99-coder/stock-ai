// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stock_screener.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ScreenerFilter _$ScreenerFilterFromJson(Map<String, dynamic> json) =>
    ScreenerFilter(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      minPrice: (json['minPrice'] as num?)?.toDouble(),
      maxPrice: (json['maxPrice'] as num?)?.toDouble(),
      minChange: (json['minChange'] as num?)?.toDouble(),
      maxChange: (json['maxChange'] as num?)?.toDouble(),
      minVolume: (json['minVolume'] as num?)?.toDouble(),
      sortBy: json['sortBy'] as String? ?? 'symbol',
      sortAscending: json['sortAscending'] as bool? ?? true,
      isActive: json['isActive'] as bool? ?? true,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$ScreenerFilterToJson(ScreenerFilter instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'minPrice': instance.minPrice,
      'maxPrice': instance.maxPrice,
      'minChange': instance.minChange,
      'maxChange': instance.maxChange,
      'minVolume': instance.minVolume,
      'sortBy': instance.sortBy,
      'sortAscending': instance.sortAscending,
      'isActive': instance.isActive,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
