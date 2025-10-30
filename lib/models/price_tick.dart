// Models for realtime prices
import 'dart:convert';

class PriceTick {
  final String symbol;
  final double price;
  final int volume;
  final DateTime time;

  PriceTick({required this.symbol, required this.price, required this.volume, required this.time});

  factory PriceTick.fromJson(Map<String, dynamic> j) => PriceTick(
        symbol: j['symbol'] as String,
        price: (j['price'] as num).toDouble(),
        volume: (j['volume'] as num?)?.toInt() ?? 0,
        time: DateTime.fromMillisecondsSinceEpoch(((j['time'] ?? j['t']) as num).toInt()),
      );

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'price': price,
        'volume': volume,
        'time': time.millisecondsSinceEpoch,
      };

  @override
  String toString() => jsonEncode(toJson());
}
