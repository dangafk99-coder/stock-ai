import 'package:supabase_flutter/supabase_flutter.dart';

/// Call this during app startup before using Supabase providers.
Future<void> initializeSupabase({required String url, required String anonKey}) async {
  await Supabase.initialize(url: url, anonKey: anonKey);
}
