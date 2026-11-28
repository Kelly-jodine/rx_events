import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_runtime.dart';
import '../models/profile.dart';

class ProfileRepository {
  SupabaseClient get _client => SupabaseRuntime.client;

  Future<Profile?> getCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final row = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (row == null) return null;
    return Profile.fromJson(Map<String, Object?>.from(row));
  }

  Future<Profile> saveCurrentProfile({
    required String displayName,
    String? phone,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('A signed-in user is required.');

    final values = {
      'display_name': displayName.trim(),
      'phone': phone?.trim().isEmpty == true ? null : phone?.trim(),
    };
    final current = await _client
        .from('profiles')
        .select('id')
        .eq('id', user.id)
        .maybeSingle();
    final row = current == null
        ? await _client
              .from('profiles')
              .insert({
          'id': user.id,
          ...values,
        })
        .select()
        .single()
        : await _client
              .from('profiles')
              .update(values)
              .eq('id', user.id)
              .select()
              .single();
    return Profile.fromJson(Map<String, Object?>.from(row));
  }

  Future<String> uploadAvatar({
    required Uint8List bytes,
    required String extension,
    required String contentType,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('A signed-in user is required.');
    final path = '${user.id}/avatar.$extension';
    await _client.storage.from('profile-avatars').uploadBinary(
      path,
      bytes,
      fileOptions: FileOptions(contentType: contentType, upsert: true),
    );
    await _client
        .from('profiles')
        .update({'avatar_path': path})
        .eq('id', user.id)
        .select('id')
        .single();
    return path;
  }

  Future<String?> avatarUrl(String? path) async {
    if (path == null || path.isEmpty) return null;
    return _client.storage.from('profile-avatars').createSignedUrl(path, 3600);
  }
}
