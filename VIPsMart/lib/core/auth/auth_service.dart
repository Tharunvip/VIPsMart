import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// Supabase user/profile model used by VIPsMart roles.
///
/// Profiles live in the `profiles` table keyed by the auth user id.
/// Roles: `customer`, `delivery`, `shop`. `role` is stored in
/// `profiles.role`. Admins can also be flagged with `profiles.is_admin`.
class VipUser {
  const VipUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoURL,
    this.phoneNumber,
    this.role,
    this.registeredRoles = const {},
    this.createdAt,
    this.updatedAt,
  });

  factory VipUser.fromRow(String id, Map<String, dynamic> data) {
    final roles = <String>{};
    final raw = data['registeredRoles'];
    if (raw is List) {
      for (final r in raw) {
        if (r is String) roles.add(r);
      }
    }
    return VipUser(
      uid: id,
      email: data['email'] as String? ?? '',
      displayName: data['displayName'] as String?,
      photoURL: data['photoURL'] as String?,
      phoneNumber: data['phoneNumber'] as String?,
      role: data['role'] as String?,
      registeredRoles: roles,
      createdAt: data['createdAt'],
      updatedAt: data['updatedAt'],
    );
  }

  factory VipUser.fromSession(User user) => VipUser(
    uid: user.id,
    email: user.email ?? '',
    displayName:
        user.userMetadata?['display_name'] as String? ??
        user.userMetadata?['name'] as String?,
    photoURL:
        user.userMetadata?['avatar_url'] as String? ??
        user.userMetadata?['picture'] as String?,
    phoneNumber: user.phone,
  );

  final String uid;
  final String email;
  final String? displayName;
  final String? photoURL;
  final String? phoneNumber;
  final String? role;
  final Set<String> registeredRoles;
  final dynamic createdAt;
  final dynamic updatedAt;

  Map<String, dynamic> toRow() => {
    'id': uid,
    'email': email,
    'displayName': displayName,
    'photoURL': photoURL,
    'phoneNumber': phoneNumber,
    'role': role,
    'registeredRoles': registeredRoles.toList(),
    'updatedAt': DateTime.now().toUtc().toIso8601String(),
  };

  VipUser copyWith({
    String? email,
    String? displayName,
    String? photoURL,
    String? phoneNumber,
    String? role,
    Set<String>? registeredRoles,
  }) => VipUser(
    uid: uid,
    email: email ?? this.email,
    displayName: displayName ?? this.displayName,
    photoURL: photoURL ?? this.photoURL,
    phoneNumber: phoneNumber ?? this.phoneNumber,
    role: role ?? this.role,
    registeredRoles: registeredRoles ?? this.registeredRoles,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}

/// Thrown when the user closes the Google account chooser without selecting
/// an account. Callers should treat it as a silent no-op, not an error.
class AuthCancelledException implements Exception {
  const AuthCancelledException();
}

/// Supabase Auth + profiles user service.
///
/// The service is only usable after [initializeSupabase] has connected the
/// app; until then [available] is false and every method throws [StateError].
class AuthService {
  AuthService({SupabaseClient? client}) : _clientOverride = client;

  final SupabaseClient? _clientOverride;

  static bool _ready = false;

  /// True once [initializeSupabase] has connected the app.
  static bool get available => _ready;

  /// Lets widget tests exercise the Supabase UI paths without a live app.
  @visibleForTesting
  static void debugMarkReadyForTests({required bool ready}) => _ready = ready;

  SupabaseClient get _client => _clientOverride ?? (Supabase.instance.client);

  User? get currentUser {
    if (!_ready) return null;
    try {
      return _client.auth.currentUser;
    } catch (_) {
      // The client can be missing (e.g. initialization failed);
      // treat it the same as "no session".
      return null;
    }
  }

  Stream<User?> get authStateChanges =>
      _client.auth.onAuthStateChange.map((event) => event.session?.user);

  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    _ensureAvailable();
    return _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    _ensureAvailable();
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        if (displayName?.trim().isNotEmpty == true)
          'display_name': displayName!.trim(),
      },
    );
    // Best-effort: keep the display name on the profile row too.
    final user = response.user;
    if (user != null && displayName?.trim().isNotEmpty == true) {
      try {
        await upsertUser(user: user, displayName: displayName!.trim());
      } catch (_) {
        // profiles table may not exist yet; the auth account stands.
      }
    }
    return response;
  }

  Future<User?> reloadCurrentUser() async {
    _ensureAvailable();
    try {
      final response = await _client.auth.refreshSession();
      return response.user;
    } catch (_) {
      // No live session yet (e.g. signup confirmation pending) — fall back to
      // whatever user object the client still holds.
      return _client.auth.currentUser;
    }
  }

  /// Sends a one-time code to the given mobile number (E.164, e.g.
  /// +919876543210). Delivery goes through the MSG91 Send SMS hook configured on the
  /// Supabase project; Supabase generates and verifies the code.
  Future<void> sendPhoneOtp({required String phone}) async {
    _ensureAvailable();
    await _client.auth.signInWithOtp(phone: phone.trim());
  }

  /// Confirms the code sent to the mobile number and signs the user in.
  Future<AuthResponse> verifyPhoneOtp({
    required String phone,
    required String token,
  }) async {
    _ensureAvailable();
    return _client.auth.verifyOTP(
      type: OtpType.sms,
      phone: phone.trim(),
      token: token.trim(),
    );
  }

  /// Confirms a signup email with the 6-digit code from the verification
  /// email. This verifies entirely in-app and never needs the browser
  /// redirect to succeed, so it works even when the email link opens an
  /// unreachable page.
  Future<AuthResponse> verifyEmailOtp({
    required String email,
    required String token,
  }) async {
    _ensureAvailable();
    return _client.auth.verifyOTP(
      type: OtpType.signup,
      email: email.trim(),
      token: token.trim(),
    );
  }

  /// Supabase sends the confirmation link by email automatically; this resends
  /// the signup confirmation for the given address.
  Future<void> resendEmailVerification(String email) async {
    _ensureAvailable();
    await _client.auth.resend(type: OtpType.signup, email: email.trim());
  }

  /// Opens the Google account chooser and signs in to Supabase with the
  /// selected account via OAuth.
  Future<AuthResponse> signInWithGoogle() async {
    _ensureAvailable();
    final result = await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: null,
    );
    if (!result) throw const AuthCancelledException();
    final session = _client.auth.currentSession;
    if (session == null) throw const AuthCancelledException();
    return AuthResponse(session: session);
  }

  Future<void> sendPasswordReset(String email) async {
    _ensureAvailable();
    await _client.auth.resetPasswordForEmail(email.trim());
  }

  Future<void> signOut() async {
    if (!_ready) return;
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Best-effort; local session is cleared below regardless.
    }
  }

  Future<VipUser?> getUserProfile(String uid) async {
    _ensureAvailable();
    final rows = await _client.from('profiles').select().eq('id', uid).limit(1);
    if (rows.isEmpty) return null;
    return VipUser.fromRow(uid, Map<String, dynamic>.from(rows.first as Map));
  }

  Stream<VipUser?> watchUserProfile(String uid) {
    _ensureAvailable();
    return _client
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('id', uid)
        .map((rows) => rows.isEmpty ? null : VipUser.fromRow(uid, rows.first));
  }

  Future<VipUser> upsertUser({
    required User user,
    String? role,
    Set<String> registeredRoles = const {},
    String? displayName,
    String? photoURL,
  }) async {
    _ensureAvailable();
    final existing = await getUserProfile(user.id);
    if (existing != null) {
      final updated = existing.copyWith(
        email: user.email ?? existing.email,
        displayName: displayName ?? existing.displayName,
        photoURL: photoURL ?? existing.photoURL,
        phoneNumber: user.phone,
        role: role,
        registeredRoles: registeredRoles.isNotEmpty ? registeredRoles : null,
      );
      final data = updated.toRow();
      data['id'] = user.id;
      await _client.from('profiles').upsert(data);
      return updated;
    }

    final profile = VipUser(
      uid: user.id,
      email: user.email ?? '',
      displayName:
          displayName ??
          user.userMetadata?['display_name'] as String? ??
          user.userMetadata?['name'] as String?,
      photoURL:
          photoURL ??
          user.userMetadata?['avatar_url'] as String? ??
          user.userMetadata?['picture'] as String?,
      phoneNumber: user.phone,
      role: role,
      registeredRoles: registeredRoles,
    );
    await _client.from('profiles').upsert(profile.toRow());
    return profile;
  }

  Future<void> setUserRole({
    required String uid,
    required String role,
    Set<String> registeredRoles = const {},
  }) async {
    _ensureAvailable();
    await _client.from('profiles').upsert({
      'id': uid,
      'role': role,
      'registeredRoles': registeredRoles.toList(),
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<bool> isAdmin(String uid) async {
    if (!_ready) return false;
    try {
      final rows = await _client
          .from('profiles')
          .select('is_admin')
          .eq('id', uid)
          .limit(1);
      if (rows.isEmpty) return false;
      return (rows.first as Map)['is_admin'] == true;
    } catch (_) {
      return false;
    }
  }

  void _ensureAvailable() {
    if (!_ready) {
      throw StateError(
        'Supabase is not connected. Configure Supabase Authentication to continue.',
      );
    }
  }
}

/// Connects the app to Supabase and marks the auth service ready.
///
/// Returns false when the configuration is missing or initialization fails.
Future<bool> initializeSupabase() async {
  if (AuthService.available) return true;
  try {
    final url = AppConfig.supabaseUrl;
    final key = AppConfig.supabaseAnonKey;
    if (url.isEmpty || key.isEmpty) {
      debugPrint(
        'Supabase not configured: set SUPABASE_URL and SUPABASE_ANON_KEY.',
      );
      return false;
    }
    await Supabase.initialize(url: url, publishableKey: key);
    AuthService._ready = true;
    return true;
  } catch (error) {
    debugPrint('Supabase initialization failed: $error');
    return false;
  }
}

/// Human-friendly copy for the auth failures the UI can surface.
String describeAuthError(Object error) {
  if (error is AuthException) {
    final message = error.message;
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email or password is incorrect.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Verify your email using the link we sent, then sign in again.';
    }
    if (lower.contains('already registered') ||
        lower.contains('already exists')) {
      return 'An account already exists with this email. Try signing in.';
    }
    if (lower.contains('password should be at least') ||
        lower.contains('weak password')) {
      return 'Choose a stronger password — at least 6 characters.';
    }
    if (lower.contains('rate limit') || lower.contains('too many')) {
      return 'Too many attempts. Wait a moment and try again.';
    }
    if (lower.contains('network') || lower.contains('failed host')) {
      return 'You appear to be offline. Check your connection and retry.';
    }
    if (lower.contains('signups not allowed')) {
      return 'New registrations are disabled for this project.';
    }
    if (lower.contains('unsupported provider') ||
        (lower.contains('provider') && lower.contains('not enabled'))) {
      return 'Google sign-in is not enabled for this Supabase project. In the '
          'Supabase Dashboard, open Authentication → Sign In / Providers → '
          'Google, enable it, and configure the Google OAuth client ID and secret.';
    }
    if (lower.contains('invalid') && lower.contains('token')) {
      return 'That code is not valid. Use the newest email we sent and try again.';
    }
    if (lower.contains('expired')) {
      return 'That code has expired. Request a new email and try again.';
    }
    if (lower.contains('otp') || lower.contains('code')) {
      return 'Enter the verification code from your email.';
    }
    if (lower.contains('phone') &&
        (lower.contains('not') ||
            lower.contains('disabled') ||
            lower.contains('provider'))) {
      return 'Mobile login is not enabled yet. Turn on the Phone provider in '
          'Supabase (Authentication → Providers → Phone).';
    }
    if (lower.contains('invalid') && lower.contains('phone')) {
      return 'That mobile number doesn’t look right. Include the country '
          'code, e.g. +91 98765 43210.';
    }
    if (lower.contains('sms') || lower.contains('whatsapp')) {
      return 'Could not send the code to this number. Check the number and '
          'try again.';
    }
    if (message.isNotEmpty) return message;
  }
  if (error is AuthCancelledException) return 'Sign-in was cancelled.';
  if (error is StateError) return error.message;
  return 'Something went wrong. Please try again.';
}
