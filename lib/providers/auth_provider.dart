import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user.dart' as app_user;
import '../services/auth_service.dart';

// Auth state
class AuthState {
  final app_user.User? user;
  final bool isLoading;
  final bool isAuthenticated;
  final String? error;

  AuthState({
    this.user,
    this.isLoading = false,
    this.isAuthenticated = false,
    this.error,
  });

  AuthState copyWith({
    app_user.User? user,
    bool? isLoading,
    bool? isAuthenticated,
    String? error,
  }) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      error: error ?? this.error,
    );
  }
}

// Current user provider
final currentUserProvider = StreamProvider<app_user.User?>((ref) {
  return AuthService.getAuthStateStream().map((authState) {
    if (authState.session == null) {
      return null;
    }
    return AuthService.getCurrentUser();
  });
});

// Auth state notifier
class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(AuthState());

  /// Sign up
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final user = await AuthService.signUp(
        email: email,
        password: password,
        fullName: fullName,
      );

      state = state.copyWith(
        user: user,
        isLoading: false,
        isAuthenticated: user != null,
      );

      return user != null;
    } on AuthService catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Sign in
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final user = await AuthService.signIn(
        email: email,
        password: password,
      );

      state = state.copyWith(
        user: user,
        isLoading: false,
        isAuthenticated: user != null,
      );

      return user != null;
    } on AuthService catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Sign in with Google
  Future<bool> signInWithGoogle() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final user = await AuthService.signInWithGoogle();

      state = state.copyWith(
        user: user,
        isLoading: false,
        isAuthenticated: user != null,
      );

      return user != null;
    } on AuthService catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Sign in with Apple
  Future<bool> signInWithApple() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final user = await AuthService.signInWithApple();

      state = state.copyWith(
        user: user,
        isLoading: false,
        isAuthenticated: user != null,
      );

      return user != null;
    } on AuthService catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Sign out
  Future<void> signOut() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      await AuthService.signOut();

      state = state.copyWith(
        user: null,
        isLoading: false,
        isAuthenticated: false,
      );
    } on AuthService catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Check authentication status on app start
  Future<void> checkAuthStatus() async {
    try {
      final user = AuthService.getCurrentUser();
      state = state.copyWith(
        user: user,
        isAuthenticated: user != null,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }

  /// Reset password
  Future<bool> resetPassword({required String email}) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      await AuthService.resetPassword(email: email);
      state = state.copyWith(isLoading: false);
      return true;
    } on AuthService catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  /// Update profile
  Future<bool> updateProfile({
    required String userId,
    String? fullName,
    String? phoneNumber,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final user = await AuthService.updateProfile(
        userId: userId,
        fullName: fullName,
        phoneNumber: phoneNumber,
      );

      state = state.copyWith(
        user: user,
        isLoading: false,
      );

      return true;
    } on AuthService catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }
}

// Auth provider
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
