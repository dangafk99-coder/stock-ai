// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stock_events.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

StockEvent _$StockEventFromJson(Map<String, dynamic> json) => StockEvent(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      eventType: json['eventType'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      eventDate: DateTime.parse(json['eventDate'] as String),
      announcementDate: json['announcementDate'] == null
          ? null
          : DateTime.parse(json['announcementDate'] as String),
      value: (json['value'] as num?)?.toDouble(),
      currency: json['currency'] as String? ?? 'VND',
      isUpcoming: json['isUpcoming'] as bool,
      source: json['source'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$StockEventToJson(StockEvent instance) =>
    <String, dynamic>{
      'id': instance.id,
      'symbol': instance.symbol,
      'eventType': instance.eventType,
      'title': instance.title,
      'description': instance.description,
      'eventDate': instance.eventDate.toIso8601String(),
      'announcementDate': instance.announcementDate?.toIso8601String(),
      'value': instance.value,
      'currency': instance.currency,
      'isUpcoming': instance.isUpcoming,
      'source': instance.source,
      'createdAt': instance.createdAt.toIso8601String(),
    };
