import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_x.dart';
import '../../models/event.dart';
import '../../models/reservation.dart';
import '../../models/reservation_attendee.dart';
import '../../services/app_error.dart';
import '../../services/event_repository.dart';
import '../../services/reservation_repository.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  static const _periods = ['This Week', 'This Month', 'This Quarter', 'This Year', 'All Time'];
  String selectedPeriod = 'This Month';
  List<Event> _events = const [];
  List<Reservation> _reservations = const [];
  List<ReservationAttendee> _attendees = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await Future.wait<Object>([
        EventRepository().list(),
        ReservationRepository().list(),
        ReservationRepository().listAttendees(),
      ]);
      if (mounted) {
        setState(() {
          _events = data[0] as List<Event>;
          _reservations = data[1] as List<Reservation>;
          _attendees = data[2] as List<ReservationAttendee>;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = userFacingError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  DateTime? get _periodStart {
    final now = DateTime.now();
    return switch (selectedPeriod) {
      'This Week' => DateTime(now.year, now.month, now.day - now.weekday + 1),
      'This Month' => DateTime(now.year, now.month),
      'This Quarter' => DateTime(now.year, ((now.month - 1) ~/ 3) * 3 + 1),
      'This Year' => DateTime(now.year),
      _ => null,
    };
  }

  List<Event> get _periodEvents => _events.where((event) => _inPeriod(event.startsAt)).toList();
  List<Reservation> get _periodReservations => _reservations.where((row) => _inPeriod(row.createdAt)).toList();
  bool _inPeriod(DateTime value) => _periodStart == null || !value.isBefore(_periodStart!);

  int get _confirmedSeats => _periodReservations
      .where((row) => row.status == ReservationStatus.confirmed)
      .fold(0, (sum, row) => sum + row.quantity);
  int get _pendingReservations => _periodReservations.where((row) => row.status == ReservationStatus.pending).length;
  int get _checkedIn => _attendees.where((row) => row.checkedInAt != null && _inPeriod(row.checkedInAt!)).length;

  Map<String, int> get _reservationsPerEvent {
    final counts = <String, int>{};
    for (final reservation in _periodReservations) {
      counts.update(reservation.eventId, (value) => value + reservation.quantity, ifAbsent: () => reservation.quantity);
    }
    return counts;
  }

  Future<void> _choosePeriod() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: _periods.map((period) => ListTile(
        title: Text(period),
        trailing: selectedPeriod == period ? const Icon(Icons.check) : null,
        onTap: () => Navigator.pop(context, period),
      )).toList())),
    );
    if (result != null && mounted) setState(() => selectedPeriod = result);
  }

  @override
  Widget build(BuildContext context) {
    final counts = _reservationsPerEvent;
    final ranked = _periodEvents.toList()..sort((a, b) => (counts[b.id] ?? 0).compareTo(counts[a.id] ?? 0));
    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(title: const Text('Reports'), backgroundColor: context.appBarSurface, foregroundColor: context.textPrimary),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!, textAlign: TextAlign.center), const SizedBox(height: 12), OutlinedButton(onPressed: _load, child: const Text('Retry'))])))
              : RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(18), children: [
                  Card(color: context.card, child: ListTile(
                    leading: Icon(Icons.analytics_outlined, color: context.accent),
                    title: const Text('Organizer activity'),
                    subtitle: const Text('Counts are based on saved events and reservations. No payment data is available.'),
                  )),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(onPressed: _choosePeriod, icon: const Icon(Icons.calendar_month_outlined), label: Text(selectedPeriod)),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 1.65,
                    children: [
                      _metric(context, 'Events', _periodEvents.length, Icons.event_outlined),
                      _metric(context, 'Published', _periodEvents.where((e) => e.status == EventStatus.published).length, Icons.public_outlined),
                      _metric(context, 'Reservations', _periodReservations.length, Icons.confirmation_number_outlined),
                      _metric(context, 'Pending', _pendingReservations, Icons.schedule_outlined),
                      _metric(context, 'Confirmed seats', _confirmedSeats, Icons.people_outline),
                      _metric(context, 'Checked in', _checkedIn, Icons.how_to_reg_outlined),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text('Events by reservations', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: context.textPrimary)),
                  const SizedBox(height: 8),
                  if (ranked.isEmpty)
                    const Card(child: Padding(padding: EdgeInsets.all(20), child: Text('No events in this period.')))
                  else
                    ...ranked.take(10).map((event) => Card(
                      color: context.card,
                      child: ListTile(
                        title: Text(event.title),
                        subtitle: Text('${event.status.databaseValue} • ${event.startsAt.toLocal().day}/${event.startsAt.toLocal().month}/${event.startsAt.toLocal().year}'),
                        trailing: Text('${counts[event.id] ?? 0} seats'),
                        onTap: () => Navigator.pushNamed(context, AppRoutes.eventDetails, arguments: event.toJson()),
                      ),
                    )),
                  const SizedBox(height: 16),
                  Text('Cancelled events: ${_periodEvents.where((e) => e.status == EventStatus.cancelled).length} • Drafts: ${_periodEvents.where((e) => e.status == EventStatus.draft).length}', style: TextStyle(color: context.textMuted)),
                ])),
    );
  }

  Widget _metric(BuildContext context, String label, int value, IconData icon) => Card(
    color: context.card,
    child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Icon(icon, color: AppColors.primary),
      Text('$value', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: context.textPrimary)),
      Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
    ])),
  );
}
