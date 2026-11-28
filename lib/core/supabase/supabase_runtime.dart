import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Credentials are supplied at build time and are public client credentials.
/// Never pass a `service_role` or `sb_secret_` key to this application.
class SupabaseRuntime {
  SupabaseRuntime._();

  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const authRedirectUrl = String.fromEnvironment(
    'SUPABASE_AUTH_REDIRECT_URL',
    defaultValue: 'com.rxevents://auth-callback',
  );

  static bool _initialized = false;
  static String? _configurationError;

  static bool get isConfigured => _initialized;
  static String? get configurationError => _configurationError;
  static SupabaseClient get client {
    if (!_initialized) {
      throw StateError('Supabase has not been configured for this build.');
    }
    return Supabase.instance.client;
  }

  static Future<void> initialize() async {
    if (url.isEmpty || publishableKey.isEmpty) {
      _configurationError =
          'Supabase is not configured. Provide SUPABASE_URL and '
          'SUPABASE_PUBLISHABLE_KEY at build time.';
      return;
    }

    final uri = Uri.tryParse(url);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.scheme != 'https' && uri.scheme != 'http')) {
      _configurationError = 'SUPABASE_URL must be a valid HTTP(S) URL.';
      return;
    }

    if (_isSecretKey(publishableKey)) {
      _configurationError =
          'A server-only Supabase key was supplied. Use the publishable key.';
      return;
    }
    if (publishableKey.trim() != publishableKey ||
        !_isSupportedPublicKey(publishableKey)) {
      _configurationError =
          'SUPABASE_PUBLISHABLE_KEY must be a Supabase publishable key or '
          'a legacy anon key.';
      return;
    }

    final redirectUri = Uri.tryParse(authRedirectUrl);
    if (redirectUri == null ||
        redirectUri.scheme != 'com.rxevents' ||
        redirectUri.host != 'auth-callback') {
      _configurationError =
          'SUPABASE_AUTH_REDIRECT_URL must match '
          'com.rxevents://auth-callback on Android.';
      return;
    }

    try {
      await Supabase.initialize(url: url, publishableKey: publishableKey);
      _initialized = true;
      _configurationError = null;
    } catch (_) {
      // Do not include credential values or SDK request details in UI errors.
      _configurationError =
          'Supabase could not be initialized. Check the configured URL and '
          'publishable key.';
    }
  }

  static bool _isSecretKey(String key) {
    if (key.startsWith('sb_secret_')) return true;
    return _legacyJwtRole(key) == 'service_role';
  }

  static bool _isSupportedPublicKey(String key) {
    const publishablePrefix = 'sb_publishable_';
    if (key.startsWith(publishablePrefix)) {
      return key.length > publishablePrefix.length;
    }

    // Older Supabase projects use JWT-shaped anon/service_role keys.
    return _legacyJwtRole(key) == 'anon';
  }

  static String? _legacyJwtRole(String key) {
    final parts = key.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is Map && payload['role'] is String) {
        return payload['role'] as String;
      }
      return null;
    } on FormatException {
      return null;
    }
  }
}
