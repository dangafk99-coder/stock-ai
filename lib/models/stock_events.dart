import 'package:json_annotation/json_annotation.dart';
import 'package:flutter/material.dart';

part 'stock_events.g.dart';

@JsonSerializable()
class StockEvent {
  final String id;
  final String symbol;
  final String eventType; // 'DIVIDEND', 'EARNINGS', 'SPLIT', 'DHODAI', 'RIGHTS', 'OTHER'
  final String title;
  final String? description;
  final DateTime eventDate;
  final DateTime? announcementDate;
  final double? value; // For dividend amount, split ratio, etc
  final String? currency; // VND, USD, etc
  final bool isUpcoming;
  final String source; // Where the info came from
  final DateTime createdAt;

  StockEvent({
    required this.id,
    required this.symbol,
    required this.eventType,
    required this.title,
    this.description,
    required this.eventDate,
    this.announcementDate,
    this.value,
    this.currency = 'VND',
    required this.isUpcoming,
    required this.source,
    required this.createdAt,
  });

  factory StockEvent.fromJson(Map<String, dynamic> json) =>
      _$StockEventFromJson(json);

  Map<String, dynamic> toJson() => _$StockEventToJson(this);

  StockEvent copyWith({
    String? id,
    String? symbol,
    String? eventType,
    String? title,
    String? description,
    DateTime? eventDate,
    DateTime? announcementDate,
    double? value,
    String? currency,
    bool? isUpcoming,
    String? source,
    DateTime? createdAt,
  }) {
    return StockEvent(
      id: id ?? this.id,
      symbol: symbol ?? this.symbol,
      eventType: eventType ?? this.eventType,
      title: title ?? this.title,
      description: description ?? this.description,
      eventDate: eventDate ?? this.eventDate,
      announcementDate: announcementDate ?? this.announcementDate,
      value: value ?? this.value,
      currency: currency ?? this.currency,
      isUpcoming: isUpcoming ?? this.isUpcoming,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // Helper getters
  String getEventTypeDisplayName() {
    switch (eventType) {
      case 'DIVIDEND':
        return 'Cổ tức';
      case 'EARNINGS':
        return 'Kết quả kinh doanh';
      case 'SPLIT':
        return 'Tách cổ phiếu';
      case 'DHODAI':
        return 'Đại hội cổ đông';
      case 'RIGHTS':
        return 'Quyền phát hành';
      default:
        return 'Sự kiện khác';
    }
  }

  Color getEventTypeColor() {
    switch (eventType) {
      case 'DIVIDEND':
        return Colors.green;
      case 'EARNINGS':
        return Colors.blue;
      case 'SPLIT':
        return Colors.purple;
      case 'DHODAI':
        return Colors.orange;
      case 'RIGHTS':
        return Colors.teal;
      default:
        return Colors.grey;
    }
  }

  IconData getEventTypeIcon() {
    switch (eventType) {
      case 'DIVIDEND':
        return Icons.trending_up;
      case 'EARNINGS':
        return Icons.assessment;
      case 'SPLIT':
        return Icons.account_balance;
      case 'DHODAI':
        return Icons.people;
      case 'RIGHTS':
        return Icons.card_giftcard;
      default:
        return Icons.event;
    }
  }
}
