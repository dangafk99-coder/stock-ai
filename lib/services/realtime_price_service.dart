// Realtime price streaming services
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/price_tick.dart';

abstract class RealtimePriceService {
  Stream<PriceTick> streamPrices(List<String> symbols);
}

class FinnhubWebSocketService implements RealtimePriceService {
  final String apiKey; // set via secure storage/env
  FinnhubWebSocketService(this.apiKey);

  @override
  Stream<PriceTick> streamPrices(List<String> symbols) async* {
    final uri = Uri.parse('wss://ws.finnhub.io?token=$apiKey');
    final socket = await WebSocket.connect(uri.toString());

    for (final s in symbols) {
      socket.add(jsonEncode({'type': 'subscribe', 'symbol': s}));
    }

    final controller = StreamController<PriceTick>(onCancel: () async {
      for (final s in symbols) {
        socket.add(jsonEncode({'type': 'unsubscribe', 'symbol': s}));
      }
      await socket.close();
    });

    socket.listen((event) {
      final data = jsonDecode(event as String) as Map<String, dynamic>;
      if (data['type'] == 'trade' && data['data'] is List) {
        for (final d in (data['data'] as List)) {
          final m = d as Map<String, dynamic>;
          // Finnhub trade payload: p=price, s=symbol, t=ms
          controller.add(PriceTick(
            symbol: (m['s'] as String),
            price: (m['p'] as num).toDouble(),
            volume: (m['v'] as num?)?.toInt() ?? 0,
            time: DateTime.fromMillisecondsSinceEpoch((m['t'] as num).toInt()),
          ));
        }
      }
    }, onError: controller.addError, onDone: controller.close);

    yield* controller.stream;
  }
}

class SupabaseRealtimeService implements RealtimePriceService {
  final SupabaseClient supabase;
  final String table; // e.g. 'prices_ticks'
  SupabaseRealtimeService(this.supabase, {required this.table});

  @override
  Stream<PriceTick> streamPrices(List<String> symbols) {
    final channel = supabase.channel('public:$table');
    final controller = StreamController<PriceTick>(onCancel: () async {
      await channel.unsubscribe();
    });

    channel.onPostgresChanges(
      event: PostgresChangeEvent.insert,
      schema: 'public',
      table: table,
      callback: (payload) {
        final row = payload.newRecord;
        if (symbols.isEmpty || symbols.contains(row['symbol'])) {
          controller.add(PriceTick(
            symbol: row['symbol'] as String,
            price: (row['price'] as num).toDouble(),
            volume: (row['volume'] as num?)?.toInt() ?? 0,
            time: DateTime.parse(row['time'] as String),
          ));
        }
      },
    );
    channel.subscribe();

    return controller.stream;
  }
}
