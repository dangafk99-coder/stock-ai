# Authentication System Setup Guide

## Overview

The Stock Prophet VN app now includes a complete authentication system using Supabase with support for:
- Email/Password authentication
- Google OAuth
- Apple OAuth (iOS only)

## Files Created

### Core Files
1. **lib/models/user.dart** - User model with JSON serialization
2. **lib/services/auth_service.dart** - Authentication service with Supabase integration
3. **lib/providers/auth_provider.dart** - Riverpod state management for auth
4. **lib/screens/login_screen.dart** - Login UI
5. **lib/screens/register_screen.dart** - Registration UI

### Updated Files
- **lib/main.dart** - Updated to check auth status and route accordingly
- **lib/screens/stock_list_screen.dart** - Added logout functionality

## Setup Instructions

### 1. Configure Supabase Project

First, create a Supabase project and enable the following:

#### Enable Email/Password Auth
1. Go to Supabase Dashboard → Authentication → Providers
2. Enable "Email" provider
3. Configure email templates if needed

#### Enable Google OAuth
1. Go to Google Cloud Console → Create OAuth 2.0 credentials (Web Application)
2. Add redirect URL: `https://YOUR_SUPABASE_PROJECT.supabase.co/auth/v1/callback`
3. Copy Client ID and Client Secret
4. In Supabase Dashboard → Authentication → Providers → Google
5. Enable and add the credentials

#### Enable Apple OAuth (Optional)
1. Go to Supabase Dashboard → Authentication → Providers → Apple
2. Enable and follow the instructions for Apple Sign In
3. Need Apple Developer account with services configured

### 2. Configure Environment Variables

Create/update your `.env` file with:
```
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_ANON_KEY=your-anon-public-key
```

### 3. Build and Run with Environment Variables

```bash
# For email/password auth (basic setup)
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-public-key

# For real API (optional)
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your-anon-public-key \
  --dart-define=USE_REAL_API=true \
  --dart-define=API_BASE_URL=https://your-api.workers.dev
```

### 4. Database Setup (Optional)

If you want to store additional user profile data, create a `profiles` table:

```sql
CREATE TABLE profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  email VARCHAR(255) NOT NULL,
  full_name VARCHAR(255),
  phone_number VARCHAR(20),
  profile_image_url TEXT,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

CREATE TRIGGER update_profiles_updated_at
  BEFORE UPDATE ON profiles
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();
```

## Usage

### AuthService API

```dart
// Sign up
final user = await AuthService.signUp(
  email: 'user@example.com',
  password: 'password123',
  fullName: 'John Doe',
);

// Sign in
final user = await AuthService.signIn(
  email: 'user@example.com',
  password: 'password123',
);

// Sign in with Google
final user = await AuthService.signInWithGoogle();

// Sign in with Apple
final user = await AuthService.signInWithApple();

// Sign out
await AuthService.signOut();

// Get current user
final user = AuthService.getCurrentUser();

// Check if authenticated
final isAuth = AuthService.isAuthenticated();

// Reset password
await AuthService.resetPassword(email: 'user@example.com');

// Update profile
final user = await AuthService.updateProfile(
  userId: 'user-id',
  fullName: 'Jane Doe',
  phoneNumber: '+1234567890',
);
```

### Using with Riverpod

```dart
// In any widget:
final authState = ref.watch(authProvider);

// Sign up
await ref.read(authProvider.notifier).signUp(
  email: 'user@example.com',
  password: 'password123',
  fullName: 'John Doe',
);

// Sign in
await ref.read(authProvider.notifier).signIn(
  email: 'user@example.com',
  password: 'password123',
);

// Sign out
await ref.read(authProvider.notifier).signOut();

// Check auth state
print(authState.isAuthenticated); // bool
print(authState.isLoading); // bool
print(authState.error); // String?
print(authState.user); // User?
```

## Features

### Login Screen
- Email/password input with validation
- Password visibility toggle
- Google OAuth button
- Apple OAuth button (iOS only)
- Link to registration
- Forgot password link (placeholder)
- Error message display
- Loading state

### Registration Screen
- Full name, email, password inputs
- Password confirmation
- Terms agreement checkbox
- Form validation
- Link back to login
- Error handling

### Stock List Screen
- Added user menu with profile and logout options
- Logout confirmation dialog
- Automatic navigation to login on logout

### Authentication Flow
1. App checks auth status on startup
2. If authenticated → shows StockListScreen
3. If not authenticated → shows LoginScreen
4. Login/Register handles all OAuth flows
5. Logout clears session and returns to login

## Error Handling

All auth methods throw `AuthException` with user-friendly Vietnamese error messages:

```dart
try {
  await AuthService.signIn(email: email, password: password);
} on AuthException catch (e) {
  // e.message contains Vietnamese error message
  print(e.message);
}
```

## Session Management

- Sessions are automatically managed by Supabase
- Call `AuthService.refreshSession()` to refresh the auth token
- Use `AuthService.getAuthStateStream()` to listen to auth changes
- Currently only email verification is available (check with `AuthService.isEmailVerified()`)

## Testing

To test the authentication:

1. **Email/Password Auth**
   - Sign up with any email/password
   - Should show success message
   - Navigate to login screen
   - Login with same credentials

2. **Google OAuth**
   - Requires Google account
   - Will open Google sign-in flow
   - Should automatically sign in on success

3. **Apple OAuth** (iOS only)
   - Requires Apple account
   - Will show Apple sign-in flow
   - Should automatically sign in on success

4. **Logout**
   - From stock list screen, open user menu
   - Click "Đăng xuất"
   - Confirm in dialog
   - Should navigate back to login screen

## Next Steps

1. Deploy Supabase backend
2. Set up proper email templates for email verification
3. Implement forgot password screen
4. Add user profile edit screen
5. Sync user portfolio/watchlist with cloud database
6. Add role-based access control if needed

## Troubleshooting

### "Supabase not initialized" error
- Make sure SUPABASE_URL and SUPABASE_ANON_KEY are set via --dart-define
- Check that Supabase credentials are valid

### OAuth not working
- Verify redirect URLs are configured in Supabase
- For Google: Check OAuth credentials are correct
- For Apple: Check Apple services are enabled

### Email validation failing
- Check email format: user@domain.com
- Verify email is not already registered

## Security Notes

- Never expose SUPABASE_ANON_KEY in version control (use .env)
- Passwords are sent directly to Supabase (use HTTPS/TLS)
- Tokens are managed automatically by Supabase
- Consider implementing Row Level Security (RLS) for user data tables
