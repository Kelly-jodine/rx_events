import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_runtime.dart';
import '../models/event.dart';
import 'active_organization.dart';

class EventRepository {
  SupabaseClient get _client => SupabaseRuntime.client;

  String get _organizationId {
    final id = ActiveOrganization.id;
    if (id == null) throw StateError('Create or select an organization first.');
    return id;
  }

  void _requireOwner() {
    if (!ActiveOrganization.isOwner) {
      throw StateError('Only an organization owner can manage events.');
    }
  }

  Future<List<Event>> list({EventStatus? status, String? search}) async {
    var query = _client
        .from('events')
        .select()
        .eq('organization_id', _organizationId);
    if (status != null) query = query.eq('status', status.databaseValue);
    if (search != null && search.trim().isNotEmpty) {
      query = query.ilike('title', '%${search.trim()}%');
    }
    final rows = await query.order('starts_at');
    return rows
        .map((row) => Event.fromJson(Map<String, Object?>.from(row)))
        .toList();
  }

  Future<Event> getById(String id) async {
    final row = await _client
        .from('events')
        .select()
        .eq('organization_id', _organizationId)
        .eq('id', id)
        .single();
    return Event.fromJson(Map<String, Object?>.from(row));
  }

  Future<Event> create({
    required String title,
    String? description,
    required DateTime startsAt,
    required DateTime endsAt,
    required String timezone,
    String? location,
    int? capacity,
    required EventStatus status,
    String? imagePath,
  }) async {
    _requireOwner();
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('A signed-in user is required.');
    final row = await _client
        .from('events')
        .insert({
          'organization_id': _organizationId,
          'created_by': user.id,
          'title': title.trim(),
          'description': _emptyToNull(description),
          'starts_at': startsAt.toUtc().toIso8601String(),
          'ends_at': endsAt.toUtc().toIso8601String(),
          'timezone': timezone,
          'location': _emptyToNull(location),
          'capacity': capacity,
          'status': status.databaseValue,
          'image_path': imagePath,
        })
        .select()
        .single();
    return Event.fromJson(Map<String, Object?>.from(row));
  }

  Future<Event> update({
    required String id,
    required String title,
    String? description,
    required DateTime startsAt,
    required DateTime endsAt,
    required String timezone,
    String? location,
    int? capacity,
    required EventStatus status,
    String? imagePath,
  }) async {
    _requireOwner();
    final previous = await _client
        .from('events')
        .select('image_path')
        .eq('organization_id', _organizationId)
        .eq('id', id)
        .single();
    final previousImagePath = previous['image_path'] as String?;
    final row = await _client
        .from('events')
        .update({
          'title': title.trim(),
          'description': _emptyToNull(description),
          'starts_at': startsAt.toUtc().toIso8601String(),
          'ends_at': endsAt.toUtc().toIso8601String(),
          'timezone': timezone,
          'location': _emptyToNull(location),
          'capacity': capacity,
          'status': status.databaseValue,
          'image_path': imagePath,
        })
        .eq('organization_id', _organizationId)
        .eq('id', id)
        .select()
        .single();
    final event = Event.fromJson(Map<String, Object?>.from(row));
    if (previousImagePath != null && previousImagePath != imagePath) {
      try {
        await deleteImage(previousImagePath);
      } catch (_) {
        // The database update has succeeded; an orphaned old image is harmless.
      }
    }
    return event;
  }

  Future<void> cancel(String id) async {
    _requireOwner();
    await _client
        .from('events')
        .update({'status': EventStatus.cancelled.databaseValue})
        .eq('organization_id', _organizationId)
        .eq('id', id)
        .select('id')
        .single();
  }

  Future<String> uploadImage(String eventId, XFile image) async {
    _requireOwner();
    final requestedExtension = image.name.contains('.')
        ? image.name.split('.').last.toLowerCase()
        : 'jpg';
    final extension = const {'jpg', 'jpeg', 'png', 'webp'}
            .contains(requestedExtension)
        ? requestedExtension
        : 'jpg';
    final contentType = switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    final path = '$_organizationId/$eventId/${DateTime.now().microsecondsSinceEpoch}.$extension';
    await _client.storage.from('event-images').uploadBinary(
      path,
      await image.readAsBytes(),
      fileOptions: FileOptions(contentType: contentType),
    );
    return path;
  }

  Future<void> deleteImage(String path) async {
    _requireOwner();
    await _client.storage.from('event-images').remove([path]);
  }

  Future<String?> signedImageUrl(String? path) async {
    if (path == null || path.isEmpty || path.startsWith('assets/')) return path;
    return _client.storage.from('event-images').createSignedUrl(path, 3600);
  }

  static String? _emptyToNull(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();
}
