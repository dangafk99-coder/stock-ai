import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/stock_list_screen.dart';
import 'services/cache_service.dart';
import 'config/app_theme.dart';
import 'services/notification_service.dart';
import 'services/sync_service.dart';
import 'services/background_tasks.dart';
import 'services/auth_service.dart';
import 'supabase_init.dart';
import 'config/supabase_config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive cache
  await CacheService.initialize();
  // Initialize notifications
  await NotificationService.initialize();
  // Initialize optional sync
  await SyncService.initialize();
  
  // Initialize Supabase if credentials provided via --dart-define
  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    await initializeSupabase(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
  
  // Register background tasks for all platforms
  await registerBackgroundTasks();
  
  runApp(
    const ProviderScope(
      overrides: [],
      child: MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Check auth status on app start
    final authAsyncValue = ref.watch(authCheckProvider);

    return MaterialApp(
      title: 'Stock Prophet VN',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      debugShowCheckedModeBanner: false,
      home: authAsyncValue.when(
        loading: () => const SplashScreen(),
        error: (err, stack) => const LoginScreen(),
        data: (isAuthenticated) {
          if (isAuthenticated) {
            return const StockListScreen();
          } else {
            return const LoginScreen();
          }
        },
      ),
    );
  }
}

// Provider to check auth status on app start
final authCheckProvider = FutureProvider<bool>((ref) async {
  // Small delay to ensure Supabase is initialized
  await Future.delayed(const Duration(milliseconds: 500));

  // Check if user is authenticated
  final isAuth = AuthService.isAuthenticated();

  return isAuth;
});
