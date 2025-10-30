import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import '../models/user.dart' as app_user;

class AuthException implements Exception {
  final String message;
  AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  static final _supabase = Supabase.instance.client;

  /// Sign up with email and password
  static Future<app_user.User?> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
        },
      );

      final user = response.user;
      if (user == null) {
        throw AuthException('Không thể tạo tài khoản. Vui lòng thử lại.');
      }

      return app_user.User(
        id: user.id,
        email: user.email ?? email,
        fullName: fullName,
        createdAt: user.createdAt as DateTime? ?? DateTime.now(),
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      debugPrint('Sign up error: $e');
      throw AuthException('Lỗi đăng ký: ${e.toString()}');
    }
  }

  /// Sign in with email and password
  static Future<app_user.User?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      // Demo/Test account for development
      if (email == 'admin@demo.com' && password == 'admin123') {
        return app_user.User(
          id: 'demo-admin-001',
          email: 'admin@demo.com',
          fullName: 'Admin Demo',
          phoneNumber: '+84 123 456 789',
          profileImageUrl: null,
          createdAt: DateTime(2024, 1, 1),
        );
      }

      if (email == 'user@demo.com' && password == 'user123') {
        return app_user.User(
          id: 'demo-user-001',
          email: 'user@demo.com',
          fullName: 'Test User',
          phoneNumber: '+84 987 654 321',
          profileImageUrl: null,
          createdAt: DateTime(2024, 6, 15),
        );
      }

      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = response.user;
      if (user == null) {
        throw AuthException('Không thể đăng nhập. Vui lòng kiểm tra thông tin.');
      }

      return app_user.User(
        id: user.id,
        email: user.email ?? '',
        fullName: user.userMetadata?['full_name'] as String?,
        phoneNumber: user.userMetadata?['phone'] as String?,
        profileImageUrl: user.userMetadata?['avatar_url'] as String?,
        createdAt: user.createdAt as DateTime? ?? DateTime.now(),
      );
    } on AuthException {
      rethrow;
    } catch (e) {
      debugPrint('Sign in error: $e');
      throw AuthException('Lỗi đăng nhập: ${e.toString()}');
    }
  }

  /// Sign in with Google OAuth
  static Future<app_user.User?> signInWithGoogle() async {
    try {
      final response = await _supabase.auth.signInWithOAuth(
        OAuthProvider.google,
      );

      if (!response) {
        throw AuthException('Đăng nhập Google thất bại');
      }

      final user = _supabase.auth.currentUser;
      if (user == null) {
        throw AuthException('Không thể lấy thông tin người dùng');
      }

      return app_user.User(
        id: user.id,
        email: user.email ?? '',
        fullName: user.userMetadata?['full_name'] as String?,
        phoneNumber: user.userMetadata?['phone'] as String?,
        profileImageUrl: user.userMetadata?['avatar_url'] as String?,
        createdAt: user.createdAt as DateTime? ?? DateTime.now(),
      );
    } catch (e) {
      debugPrint('Google sign in error: $e');
      throw AuthException('Lỗi đăng nhập Google: ${e.toString()}');
    }
  }

  /// Sign in with Apple OAuth
  static Future<app_user.User?> signInWithApple() async {
    try {
      final response = await _supabase.auth.signInWithOAuth(
        OAuthProvider.apple,
      );

      if (!response) {
        throw AuthException('Đăng nhập Apple thất bại');
      }

      final user = _supabase.auth.currentUser;
      if (user == null) {
        throw AuthException('Không thể lấy thông tin người dùng');
      }

      return app_user.User(
        id: user.id,
        email: user.email ?? '',
        fullName: user.userMetadata?['full_name'] as String?,
        phoneNumber: user.userMetadata?['phone'] as String?,
        profileImageUrl: user.userMetadata?['avatar_url'] as String?,
        createdAt: user.createdAt as DateTime? ?? DateTime.now(),
      );
    } catch (e) {
      debugPrint('Apple sign in error: $e');
      throw AuthException('Lỗi đăng nhập Apple: ${e.toString()}');
    }
  }

  /// Sign out
  static Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      debugPrint('Sign out error: $e');
      throw AuthException('Lỗi đăng xuất: ${e.toString()}');
    }
  }

  /// Get current user
  static app_user.User? getCurrentUser() {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;
    return app_user.User(
      id: user.id,
      email: user.email ?? '',
      fullName: user.userMetadata?['full_name'] as String?,
      phoneNumber: user.userMetadata?['phone'] as String?,
      profileImageUrl: user.userMetadata?['avatar_url'] as String?,
      createdAt: user.createdAt as DateTime? ?? DateTime.now(),
    );
  }

  /// Reset password (send reset email)
  static Future<void> resetPassword({required String email}) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
    } catch (e) {
      debugPrint('Password reset error: $e');
      throw AuthException('Lỗi đặt lại mật khẩu: ${e.toString()}');
    }
  }

  /// Update user profile
  static Future<app_user.User?> updateProfile({
    required String userId,
    String? fullName,
    String? phoneNumber,
  }) async {
    try {
      final updateData = <String, dynamic>{};

      if (fullName != null) {
        updateData['data'] = {
          'full_name': fullName,
        };
      }

      final response = await _supabase.auth.updateUser(
        UserAttributes(
          data: updateData['data'] as Map<String, dynamic>?,
        ),
      );

      if (response.user == null) {
        throw AuthException('Không thể cập nhật hồ sơ');
      }

      final user = response.user!;
      return app_user.User(
        id: user.id,
        email: user.email ?? '',
        fullName: user.userMetadata?['full_name'] as String?,
        phoneNumber: user.userMetadata?['phone'] as String?,
        profileImageUrl: user.userMetadata?['avatar_url'] as String?,
        createdAt: user.createdAt as DateTime? ?? DateTime.now(),
      );
    } catch (e) {
      debugPrint('Update profile error: $e');
      throw AuthException('Lỗi cập nhật hồ sơ: ${e.toString()}');
    }
  }

  /// Check if user is authenticated
  static bool isAuthenticated() {
    return _supabase.auth.currentUser != null;
  }

  /// Get auth state stream
  static Stream<AuthState> getAuthStateStream() {
    return _supabase.auth.onAuthStateChange;
  }

  /// Verify email (check if email is confirmed)
  static bool isEmailVerified() {
    final user = _supabase.auth.currentUser;
    return user?.emailConfirmedAt != null;
  }

  /// Refresh session
  static Future<bool> refreshSession() async {
    try {
      final session = _supabase.auth.currentSession;
      if (session == null) return false;

      await _supabase.auth.refreshSession();
      return true;
    } catch (e) {
      debugPrint('Session refresh error: $e');
      return false;
    }
  }
}
