import 'package:json_annotation/json_annotation.dart';

part 'watchlist.g.dart';

@JsonSerializable()
class WatchlistItem {
  final String symbol;
  final String name;
  final DateTime addedAt;
  final String? notes;
  final double? targetPrice;
  final bool isActive;

  WatchlistItem({
    required this.symbol,
    required this.name,
    required this.addedAt,
    this.notes,
    this.targetPrice,
    this.isActive = true,
  });

  factory WatchlistItem.fromJson(Map<String, dynamic> json) =>
      _$WatchlistItemFromJson(json);

  Map<String, dynamic> toJson() => _$WatchlistItemToJson(this);

  WatchlistItem copyWith({
    String? symbol,
    String? name,
    DateTime? addedAt,
    String? notes,
    double? targetPrice,
    bool? isActive,
  }) {
    return WatchlistItem(
      symbol: symbol ?? this.symbol,
      name: name ?? this.name,
      addedAt: addedAt ?? this.addedAt,
      notes: notes ?? this.notes,
      targetPrice: targetPrice ?? this.targetPrice,
      isActive: isActive ?? this.isActive,
    );
  }
}

@JsonSerializable()
class Watchlist {
  final String id;
  final String userId;
  final String name;
  final List<WatchlistItem> items;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? description;
  final bool isDefault;

  Watchlist({
    required this.id,
    required this.userId,
    required this.name,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.isDefault = false,
  });

  factory Watchlist.fromJson(Map<String, dynamic> json) =>
      _$WatchlistFromJson(json);

  Map<String, dynamic> toJson() => _$WatchlistToJson(this);

  Watchlist copyWith({
    String? id,
    String? userId,
    String? name,
    List<WatchlistItem>? items,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? description,
    bool? isDefault,
  }) {
    return Watchlist(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      items: items ?? this.items,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      description: description ?? this.description,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  // Add item to watchlist
  Watchlist addItem(WatchlistItem item) {
    final items = List<WatchlistItem>.from(this.items);
    if (!items.any((i) => i.symbol == item.symbol)) {
      items.add(item);
    }
    return copyWith(items: items, updatedAt: DateTime.now());
  }

  // Remove item from watchlist
  Watchlist removeItem(String symbol) {
    final items = this.items.where((i) => i.symbol != symbol).toList();
    return copyWith(items: items, updatedAt: DateTime.now());
  }

  // Update item in watchlist
  Watchlist updateItem(WatchlistItem item) {
    final items = this.items.map((i) {
      return i.symbol == item.symbol ? item : i;
    }).toList();
    return copyWith(items: items, updatedAt: DateTime.now());
  }

  // Check if symbol is in watchlist
  bool containsSymbol(String symbol) {
    return items.any((i) => i.symbol == symbol);
  }

  // Get item count
  int get itemCount => items.length;
}
