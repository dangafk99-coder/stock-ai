import 'package:json_annotation/json_annotation.dart';

part 'fundamentals.g.dart';

@JsonSerializable()
class Fundamentals {
  final String symbol;
  final String sector; // e.g., 'Banking', 'Real Estate', 'Technology'
  final double marketCap; // VND
  final double pe;
  final double pb;
  final double ps;
  final double roe; // %
  final double roa; // %
  final double netMargin; // %
  final double debtToEquity; // ratio
  final double revenueGrowthYoY; // %
  final double epsGrowthYoY; // %
  final double dividendYield; // %
  final double fcfMargin; // %
  final DateTime updatedAt;

  Fundamentals({
    required this.symbol,
    required this.sector,
    required this.marketCap,
    required this.pe,
    required this.pb,
    required this.ps,
    required this.roe,
    required this.roa,
    required this.netMargin,
    required this.debtToEquity,
    required this.revenueGrowthYoY,
    required this.epsGrowthYoY,
    required this.dividendYield,
    required this.fcfMargin,
    required this.updatedAt,
  });

  factory Fundamentals.fromJson(Map<String, dynamic> json) => _$FundamentalsFromJson(json);
  Map<String, dynamic> toJson() => _$FundamentalsToJson(this);
}
