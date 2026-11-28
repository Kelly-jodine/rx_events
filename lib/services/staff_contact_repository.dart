import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_runtime.dart';
import '../models/staff_contact.dart';
import 'active_organization.dart';

/// Stores non-account staff contacts. This repository never grants app access.
class StaffContactRepository {
  SupabaseClient get _client => SupabaseRuntime.client;

  void _requireOwner() {
    if (!ActiveOrganization.isOwner) {
      throw StateError('Only an organization owner can manage staff contacts.');
    }
  }

  Future<List<StaffContact>> list() async {
    _requireOwner();
    final orgId = ActiveOrganization.id;
    if (orgId == null) throw StateError('An organization is required.');
    final rows = await _client
        .from('organization_staff_contacts')
        .select()
        .eq('organization_id', orgId)
        .order('full_name');
    return rows
        .map((row) => StaffContact.fromJson(Map<String, Object?>.from(row)))
        .toList();
  }

  Future<StaffContact> create({
    required String fullName,
    String? email,
    String? phone,
    String? position,
  }) async {
    _requireOwner();
    final orgId = ActiveOrganization.id;
    if (orgId == null) throw StateError('An organization is required.');
    final row = await _client
        .from('organization_staff_contacts')
        .insert({
          'organization_id': orgId,
          'full_name': fullName.trim(),
          'email': email?.trim(),
          'phone': phone?.trim(),
          'position': position?.trim(),
        })
        .select()
        .single();
    return StaffContact.fromJson(Map<String, Object?>.from(row));
  }

  Future<void> setActive(String id, bool active) async {
    _requireOwner();
    final organizationId = ActiveOrganization.id;
    if (organizationId == null) throw StateError('An organization is required.');
    await _client
        .from('organization_staff_contacts')
        .update({'is_active': active})
        .eq('organization_id', organizationId)
        .eq('id', id)
        .select('id')
        .single();
  }

  Future<void> update({
    required String id,
    required String fullName,
    String? email,
    String? phone,
    String? position,
  }) async {
    _requireOwner();
    final organizationId = ActiveOrganization.id;
    if (organizationId == null) throw StateError('An organization is required.');
    await _client
        .from('organization_staff_contacts')
        .update({
          'full_name': fullName.trim(),
          'email': _emptyToNull(email),
          'phone': _emptyToNull(phone),
          'position': _emptyToNull(position),
        })
        .eq('organization_id', organizationId)
        .eq('id', id)
        .select('id')
        .single();
  }

  Future<void> remove(String id) async {
    _requireOwner();
    final organizationId = ActiveOrganization.id;
    if (organizationId == null) throw StateError('An organization is required.');
    await _client
        .from('organization_staff_contacts')
        .delete()
        .eq('organization_id', organizationId)
        .eq('id', id)
        .select('id')
        .single();
  }

  static String? _emptyToNull(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();
}
