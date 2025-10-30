class AppConfig {
  // Read from --dart-define when building/running
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://stock-prophet-vn-api.workers.dev',
  );

  static const bool useRealAPI = bool.fromEnvironment(
    'USE_REAL_API',
    defaultValue: false,
  );
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');
}
