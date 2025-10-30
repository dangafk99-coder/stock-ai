// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'watchlist.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

WatchlistItem _$WatchlistItemFromJson(Map<String, dynamic> json) =>
    WatchlistItem(
      symbol: json['symbol'] as String,
      name: json['name'] as String,
      addedAt: DateTime.parse(json['addedAt'] as String),
      notes: json['notes'] as String?,
      targetPrice: (json['targetPrice'] as num?)?.toDouble(),
      isActive: json['isActive'] as bool? ?? true,
    );

Map<String, dynamic> _$WatchlistItemToJson(WatchlistItem instance) =>
    <String, dynamic>{
      'symbol': instance.symbol,
      'name': instance.name,
      'addedAt': instance.addedAt.toIso8601String(),
      'notes': instance.notes,
      'targetPrice': instance.targetPrice,
      'isActive': instance.isActive,
    };

Watchlist _$WatchlistFromJson(Map<String, dynamic> json) => Watchlist(
      id: json['id'] as String,
      userId: json['userId'] as String,
      name: json['name'] as String,
      items: (json['items'] as List<dynamic>)
          .map((e) => WatchlistItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      description: json['description'] as String?,
      isDefault: json['isDefault'] as bool? ?? false,
    );

Map<String, dynamic> _$WatchlistToJson(Watchlist instance) => <String, dynamic>{
      'id': instance.id,
      'userId': instance.userId,
      'name': instance.name,
      'items': instance.items,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
      'description': instance.description,
      'isDefault': instance.isDefault,
    };
