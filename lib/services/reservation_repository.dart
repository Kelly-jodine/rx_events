import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_runtime.dart';
import '../models/reservation.dart';
import '../models/reservation_attendee.dart';
import 'active_organization.dart';

class ReservationSummary {
  const ReservationSummary({
    required this.reservationCount,
    required this.seatCount,
    required this.attendeeCount,
  });

  final int reservationCount;
  final int seatCount;
  final int attendeeCount;
}

class ReservationRepository {
  SupabaseClient get _client => SupabaseRuntime.client;

  void _requireOwner() {
    if (!ActiveOrganization.isOwner) {
      throw StateError('Only an organization owner can manage reservations.');
    }
  }

  Future<List<Reservation>> list() async {
    _requireOwner();
    final orgId = ActiveOrganization.id;
    if (orgId == null) throw StateError('An organization is required.');
    final rows = await _client
        .from('event_reservations')
        .select(
          '*,events!inner(title,starts_at,location,organization_id),'
          'reservation_attendees(id,checked_in_at)',
        )
        .eq('events.organization_id', orgId)
        .order('created_at', ascending: false);
    return rows
        .map((row) => Reservation.fromJson(Map<String, Object?>.from(row)))
        .toList();
  }

  Future<ReservationSummary> summaryForEvent(String eventId) async {
    _requireOwner();
    final rows = await _client
        .from('event_reservations')
        .select('quantity,status,reservation_attendees(id)')
        .eq('event_id', eventId);
    final activeRows = rows.where(
      (row) => row['status'] == 'pending' || row['status'] == 'confirmed',
    );
    return ReservationSummary(
      reservationCount: rows.length,
      seatCount: activeRows.fold<int>(
        0,
        (sum, row) => sum + (row['quantity'] as int? ?? 0),
      ),
      attendeeCount: rows.fold<int>(0, (sum, row) {
        final attendees = row['reservation_attendees'];
        return sum + (attendees is List ? attendees.length : 0);
      }),
    );
  }

  Future<Reservation> create({
    required String eventId,
    required String contactName,
    required String contactEmail,
    String? contactPhone,
    required int quantity,
  }) async {
    _requireOwner();
    final row = await _client
        .from('event_reservations')
        .insert({
          'event_id': eventId,
          'contact_name': contactName.trim(),
          'contact_email': contactEmail.trim(),
          'contact_phone': contactPhone?.trim(),
          'quantity': quantity,
          'status': ReservationStatus.pending.databaseValue,
        })
        .select('*,events(title,starts_at)')
        .single();
    return Reservation.fromJson(Map<String, Object?>.from(row));
  }

  Future<void> updateStatus(String id, ReservationStatus status) async {
    _requireOwner();
    await _client
        .from('event_reservations')
        .update({'status': status.databaseValue})
        .eq('id', id)
        .select('id')
        .single();
  }

  Future<List<ReservationAttendee>> listAttendees({String? eventId}) async {
    _requireOwner();
    final orgId = ActiveOrganization.id;
    if (orgId == null) throw StateError('An organization is required.');
    var query = _client
        .from('reservation_attendees')
        .select(
          '*,event_reservations!inner(id,event_id,contact_name,contact_email,'
          'contact_phone,quantity,status,events!inner(title,organization_id))',
        )
        .eq('event_reservations.events.organization_id', orgId);
    if (eventId != null) {
      query = query.eq('event_reservations.event_id', eventId);
    }
    final rows = await query.order('created_at', ascending: false);
    return rows
        .map((row) => ReservationAttendee.fromJson(Map<String, Object?>.from(row)))
        .toList();
  }

  Future<ReservationAttendee> addAttendee({
    required String reservationId,
    required String fullName,
    String? email,
    String? phone,
  }) async {
    _requireOwner();
    final row = await _client
        .from('reservation_attendees')
        .insert({
          'reservation_id': reservationId,
          'full_name': fullName.trim(),
          'email': email?.trim(),
          'phone': phone?.trim(),
        })
        .select()
        .single();
    return ReservationAttendee.fromJson(Map<String, Object?>.from(row));
  }

  Future<void> setCheckedIn(String attendeeId, bool checkedIn) async {
    _requireOwner();
    await _client
        .from('reservation_attendees')
        .update({
          'checked_in_at': checkedIn ? DateTime.now().toUtc().toIso8601String() : null,
        })
        .eq('id', attendeeId)
        .select('id')
        .single();
  }
}
