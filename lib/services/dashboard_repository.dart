import '../models/event.dart';
import '../models/reservation.dart';
import 'active_organization.dart';
import 'event_repository.dart';
import 'reservation_repository.dart';

class DashboardSummary {
  const DashboardSummary({
    required this.events,
    this.reservations,
    this.attendeeCount,
  });

  final List<Event> events;
  final List<Reservation>? reservations;
  final int? attendeeCount;

  int get publishedCount =>
      events.where((event) => event.status == EventStatus.published).length;
  int get draftCount =>
      events.where((event) => event.status == EventStatus.draft).length;
  int get cancelledCount =>
      events.where((event) => event.status == EventStatus.cancelled).length;
  int get upcomingCount => events
      .where(
        (event) =>
            event.status == EventStatus.published &&
            event.startsAt.isAfter(DateTime.now()),
      )
      .length;
  int? get reservationCount => reservations?.length;
  int? get participantCount {
    final currentReservations = reservations;
    if (currentReservations == null) return null;
    return currentReservations
        .where(
          (reservation) =>
              reservation.status == ReservationStatus.pending ||
              reservation.status == ReservationStatus.confirmed,
        )
        .fold<int>(0, (sum, reservation) => sum + reservation.quantity);
  }
}

class DashboardRepository {
  DashboardRepository({
    EventRepository? events,
    ReservationRepository? reservations,
  }) : _events = events ?? EventRepository(),
       _reservations = reservations ?? ReservationRepository();

  final EventRepository _events;
  final ReservationRepository _reservations;

  Future<DashboardSummary> load() async {
    final events = await _events.list();
    // Reservation rows contain personal data and are owner-only by design.
    if (!ActiveOrganization.isOwner) {
      return DashboardSummary(events: events);
    }
    final reservations = await _reservations.list();
    final attendees = await _reservations.listAttendees();
    return DashboardSummary(
      events: events,
      reservations: reservations,
      attendeeCount: attendees.length,
    );
  }
}
