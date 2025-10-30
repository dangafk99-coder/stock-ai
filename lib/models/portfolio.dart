class Holding {
  final String symbol;
  final double quantity;
  final double averageCost;

  Holding({
    required this.symbol,
    required this.quantity,
    required this.averageCost,
  });

  Holding copyWith({double? quantity, double? averageCost}) {
    return Holding(
      symbol: symbol,
      quantity: quantity ?? this.quantity,
      averageCost: averageCost ?? this.averageCost,
    );
  }

  factory Holding.fromJson(Map<String, dynamic> json) {
    return Holding(
      symbol: json['symbol'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      averageCost: (json['averageCost'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'averageCost': averageCost,
      };
}