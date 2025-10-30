import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_config.dart';
import 'package:flutter/foundation.dart';

class SyncService {
  static bool get enabled => AppConfig.supabaseUrl.isNotEmpty && AppConfig.supabaseAnonKey.isNotEmpty;

  static Future<void> initialize() async {
    if (!enabled) return;
    try {
      await Supabase.initialize(url: AppConfig.supabaseUrl, anonKey: AppConfig.supabaseAnonKey);
    } catch (e) {
      debugPrint('Supabase init error: $e');
    }
  }

  static SupabaseClient? get _client => enabled ? Supabase.instance.client : null;

  static Future<void> saveWatchlist(String deviceId, List<String> symbols) async {
    final c = _client; if (c == null) return;
    await c.from('watchlists').upsert({'device_id': deviceId, 'symbols': symbols});
  }

  static Future<List<String>> loadWatchlist(String deviceId) async {
    final c = _client; if (c == null) return [];
    final Map<String, dynamic>? map = await c.from('watchlists').select().eq('device_id', deviceId).maybeSingle();
    final list = (map?['symbols'] as List?)?.map((e) => e.toString()).toList() ?? [];
    return list.cast<String>();
  }

  static Future<void> savePortfolio(String deviceId, List<Map<String, dynamic>> holdings) async {
    final c = _client; if (c == null) return;
    await c.from('portfolios').upsert({'device_id': deviceId, 'holdings': holdings});
  }

  static Future<List<Map<String, dynamic>>> loadPortfolio(String deviceId) async {
    final c = _client; if (c == null) return [];
    final Map<String, dynamic>? map = await c.from('portfolios').select().eq('device_id', deviceId).maybeSingle();
    final list = (map?['holdings'] as List?)?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ?? [];
    return list.cast<Map<String, dynamic>>();
  }
}