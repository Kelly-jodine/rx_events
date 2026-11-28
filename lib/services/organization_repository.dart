import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_runtime.dart';
import '../models/organization.dart';
import '../models/organization_member.dart';
import 'active_organization.dart';

class OrganizationMembership {
  const OrganizationMembership({
    required this.organization,
    required this.membership,
  });

  final Organization organization;
  final OrganizationMember membership;
}

class OrganizationRepository {
  SupabaseClient get _client => SupabaseRuntime.client;

  Future<List<OrganizationMembership>> getMyOrganizations() async {
    final user = _client.auth.currentUser;
    if (user == null) return const [];

    final rows = await _client
        .from('organization_members')
        .select(
          'organization_id,user_id,role,created_at,'
          'organizations!inner(id,name,created_by,created_at,updated_at)',
        )
        .eq('user_id', user.id)
        .order('created_at');

    return rows.map((row) {
      final membership = OrganizationMember.fromJson(
        Map<String, Object?>.from(row),
      );
      final joined = row['organizations'];
      if (joined is! Map) {
        throw const FormatException('Organization relation is missing.');
      }
      final organization = Organization.fromJson(
        Map<String, Object?>.from(joined),
      );
      return OrganizationMembership(
        organization: organization,
        membership: membership,
      );
    }).toList();
  }

  Future<Organization> createOrganization(String name) async {
    final result = await _client.rpc(
      'create_organization',
      params: {'p_name': name.trim()},
    );
    final row = result is List ? result.first : result;
    if (row is! Map) {
      throw const FormatException('Organization creation returned no record.');
    }
    final organization = Organization.fromJson(Map<String, Object?>.from(row));
    final memberships = await getMyOrganizations();
    final created = memberships.where(
      (entry) => entry.organization.id == organization.id,
    );
    if (created.isEmpty) {
      throw StateError('The organization was created but membership was not returned.');
    }
    ActiveOrganization.set(
      organization: created.first.organization,
      membership: created.first.membership,
    );
    return created.first.organization;
  }

  Future<void> updateName(String name) async {
    final organizationId = ActiveOrganization.id;
    if (organizationId == null || !ActiveOrganization.isOwner) {
      throw StateError('Organization owner access is required.');
    }
    await _client
        .from('organizations')
        .update({'name': name.trim()})
        .eq('id', organizationId);
    final updated = await _client
        .from('organizations')
        .select()
        .eq('id', organizationId)
        .single();
    final membership = ActiveOrganization.membership;
    if (membership != null) {
      ActiveOrganization.set(
        organization: Organization.fromJson(Map<String, Object?>.from(updated)),
        membership: membership,
      );
    }
  }

  Future<void> loadActiveOrganization() async {
    if (ActiveOrganization.id != null) return;
    final memberships = await getMyOrganizations();
    if (memberships.isNotEmpty) {
      ActiveOrganization.set(
        organization: memberships.first.organization,
        membership: memberships.first.membership,
      );
    }
  }
}
