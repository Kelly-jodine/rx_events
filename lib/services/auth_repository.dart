import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_runtime.dart';
import 'password_policy.dart';

class AuthRepository {
  SupabaseClient get _client => SupabaseRuntime.client;

  Session? get currentSession =>
      SupabaseRuntime.isConfigured ? _client.auth.currentSession : null;
  User? get currentUser =>
      SupabaseRuntime.isConfigured ? _client.auth.currentUser : null;
  Stream<AuthState> get changes => SupabaseRuntime.isConfigured
      ? _client.auth.onAuthStateChange
      : const Stream<AuthState>.empty();

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) => _client.auth.signInWithPassword(
    email: email.trim(),
    password: password,
  );

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String displayName,
  }) {
    _validateNewPassword(password);
    return _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'display_name': displayName.trim()},
      emailRedirectTo: SupabaseRuntime.authRedirectUrl,
    );
  }

  Future<void> sendPasswordReset(String email) =>
      _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: SupabaseRuntime.authRedirectUrl,
      );

  Future<void> updatePassword(String password) {
    _validateNewPassword(password);
    return _client.auth.updateUser(UserAttributes(password: password));
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _validateNewPassword(newPassword);
    final user = _client.auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw StateError('An email password account is required.');
    }
    await _client.auth.signInWithPassword(
      email: email,
      password: currentPassword,
    );
    await updatePassword(newPassword);
  }

  Future<void> signOut() => _client.auth.signOut();

  static void _validateNewPassword(String password) {
    if (!PasswordPolicy.isValid(password)) {
      throw ArgumentError(PasswordPolicy.errorMessage);
    }
  }
}
