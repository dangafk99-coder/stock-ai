import 'package:json_annotation/json_annotation.dart';

part 'stock_screener.g.dart';

@JsonSerializable()
class ScreenerFilter {
  final String id;
  final String name;
  final String? description;
  final double? minPrice;
  final double? maxPrice;
  final double? minChange;
  final double? maxChange;
  final double? minVolume;
  final String sortBy; // 'price', 'change', 'volume', 'symbol'
  final bool sortAscending;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  ScreenerFilter({
    required this.id,
    required this.name,
    this.description,
    this.minPrice,
    this.maxPrice,
    this.minChange,
    this.maxChange,
    this.minVolume,
    this.sortBy = 'symbol',
    this.sortAscending = true,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ScreenerFilter.fromJson(Map<String, dynamic> json) =>
      _$ScreenerFilterFromJson(json);

  Map<String, dynamic> toJson() => _$ScreenerFilterToJson(this);

  ScreenerFilter copyWith({
    String? id,
    String? name,
    String? description,
    double? minPrice,
    double? maxPrice,
    double? minChange,
    double? maxChange,
    double? minVolume,
    String? sortBy,
    bool? sortAscending,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ScreenerFilter(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      minChange: minChange ?? this.minChange,
      maxChange: maxChange ?? this.maxChange,
      minVolume: minVolume ?? this.minVolume,
      sortBy: sortBy ?? this.sortBy,
      sortAscending: sortAscending ?? this.sortAscending,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Create a default screener for gainers
  static ScreenerFilter gainersScreener() {
    return ScreenerFilter(
      id: 'screener_gainers',
      name: 'Cổ phiếu tăng giá',
      description: 'Các cổ phiếu có mức tăng > 0%',
      minChange: 0.01,
      sortBy: 'change',
      sortAscending: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  // Create a default screener for losers
  static ScreenerFilter losersScreener() {
    return ScreenerFilter(
      id: 'screener_losers',
      name: 'Cổ phiếu giảm giá',
      description: 'Các cổ phiếu có mức giảm < 0%',
      maxChange: -0.01,
      sortBy: 'change',
      sortAscending: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  // Create a default screener for high volume
  static ScreenerFilter highVolumeScreener() {
    return ScreenerFilter(
      id: 'screener_high_volume',
      name: 'Khối lượng giao dịch cao',
      description: 'Các cổ phiếu có khối lượng giao dịch > 1 triệu',
      minVolume: 1000000,
      sortBy: 'volume',
      sortAscending: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }
}
