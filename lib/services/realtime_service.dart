import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/stock.dart';
import 'stock_service.dart';

class RealtimeService {
  static Stream<List<Stock>> vn30Stream({Duration pollInterval = const Duration(seconds: 5)}) async* {
    // Try websocket first if enabled
    if (AppConfig.useRealAPI && !kIsWeb) {
      try {
        final wsUrl = AppConfig.apiBaseUrl.replaceFirst('http', 'ws');
        final socket = await WebSocket.connect('$wsUrl/ws');
        yield* socket.map((event) {
          try {
            final data = json.decode(event as String) as List;
            return data.map((e) => Stock.fromJson(e)).toList();
          } catch (_) {
            return <Stock>[];
          }
        });
      } catch (e) {
        debugPrint('WS connect failed, fallback to polling: $e');
      }
    }

    // Polling fallback
    while (true) {
      try {
        if (AppConfig.useRealAPI) {
          final res = await http
              .get(Uri.parse('${AppConfig.apiBaseUrl}/api/stocks'))
              .timeout(const Duration(seconds: 8));
          if (res.statusCode == 200) {
            final List<dynamic> data = json.decode(res.body);
            yield data.map((e) => Stock.fromJson(e)).toList();
          }
        } else {
          // Use local mock service when real API is disabled
          final stocks = await StockService.getVN30Stocks();
          yield stocks;
        }
      } catch (e) {
        debugPrint('Polling error: $e');
      }
      await Future.delayed(pollInterval);
    }
  }
}