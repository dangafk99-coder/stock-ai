enum AlertType { priceAbove, priceBelow, changeUp, changeDown }

class AlertRule {
  final String id;
  final String symbol;
  final AlertType type;
  final double value; // price or percent (e.g., 5 for 5%)
  final bool isActive;
  final DateTime createdAt;
  final DateTime? triggeredAt;

  AlertRule({
    required this.id,
    required this.symbol,
    required this.type,
    required this.value,
    this.isActive = true,
    required this.createdAt,
    this.triggeredAt,
  });

  factory AlertRule.fromJson(Map<String, dynamic> json) {
    final typeStr = (json['type'] as String?) ?? 'priceAbove';
    final parsedType = AlertType.values.firstWhere(
      (t) => t.name == typeStr,
      orElse: () => AlertType.priceAbove,
    );
    return AlertRule(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      type: parsedType,
      value: (json['value'] as num).toDouble(),
      isActive: (json['isActive'] as bool? ?? true),
      createdAt: DateTime.parse(json['createdAt'] as String),
      triggeredAt: json['triggeredAt'] != null ? DateTime.parse(json['triggeredAt'] as String) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'symbol': symbol,
      'type': type.name,
      'value': value,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
      'triggeredAt': triggeredAt?.toIso8601String(),
    };
  }
}
