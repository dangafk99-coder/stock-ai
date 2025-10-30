import 'package:json_annotation/json_annotation.dart';
import 'stock.dart';

part 'stock_comparison.g.dart';

@JsonSerializable()
class StockComparison {
  final String id;
  final String name;
  final List<String> symbols;
  final DateTime createdAt;
  final DateTime updatedAt;

  StockComparison({
    required this.id,
    required this.name,
    required this.symbols,
    required this.createdAt,
    required this.updatedAt,
  });

  factory StockComparison.fromJson(Map<String, dynamic> json) =>
      _$StockComparisonFromJson(json);

  Map<String, dynamic> toJson() => _$StockComparisonToJson(this);

  StockComparison copyWith({
    String? id,
    String? name,
    List<String>? symbols,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return StockComparison(
      id: id ?? this.id,
      name: name ?? this.name,
      symbols: symbols ?? this.symbols,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Add symbol to comparison
  StockComparison addSymbol(String symbol) {
    if (!symbols.contains(symbol)) {
      return copyWith(
        symbols: [...symbols, symbol],
        updatedAt: DateTime.now(),
      );
    }
    return this;
  }

  // Remove symbol from comparison
  StockComparison removeSymbol(String symbol) {
    return copyWith(
      symbols: symbols.where((s) => s != symbol).toList(),
      updatedAt: DateTime.now(),
    );
  }

  // Get comparison count
  int get comparisonCount => symbols.length;
}

// Data class for displaying comparison metrics
class ComparisonMetrics {
  final String symbol;
  final String name;
  final double price;
  final double change;
  final double changePercent;
  final double volume;
  final double marketCap;
  final double peRatio;

  ComparisonMetrics({
    required this.symbol,
    required this.name,
    required this.price,
    required this.change,
    required this.changePercent,
    required this.volume,
    this.marketCap = 0,
    this.peRatio = 0,
  });

  factory ComparisonMetrics.fromStock(Stock stock) {
    return ComparisonMetrics(
      symbol: stock.symbol,
      name: stock.name,
      price: stock.price,
      change: stock.change,
      changePercent: stock.changePercent,
      volume: stock.volume,
    );
  }
}
