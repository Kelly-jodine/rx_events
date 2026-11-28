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

class AttendeesScreen extends StatefulWidget {
  const AttendeesScreen({super.key});

  @override
  State<AttendeesScreen> createState() => _AttendeesScreenState();
}

class _AttendeesScreenState extends State<AttendeesScreen> {
  final _repository = ReservationRepository();
  final _searchController = TextEditingController();
  List<ReservationAttendee> _attendees = const [];
  List<Reservation> _reservations = const [];
  List<Event> _events = const [];
  String? _selectedEventId;
  String selectedFilter = 'All';
  String _search = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Object>([
        _repository.listAttendees(),
        _repository.list(),
        EventRepository().list(),
      ]);
      if (!mounted) return;
      setState(() {
        _attendees = results[0] as List<ReservationAttendee>;
        _reservations = results[1] as List<Reservation>;
        _events = results[2] as List<Event>;
        if (_selectedEventId == null && _events.isNotEmpty) {
          _selectedEventId = _events.first.id;
        }
      });
    } catch (error) {
      if (mounted) setState(() => _error = userFacingError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, String> _routeData(ReservationAttendee attendee) {
    final reservation = attendee.reservation ?? const <String, Object?>{};
    final event = reservation['events'] is Map
        ? Map<String, Object?>.from(reservation['events'] as Map)
        : const <String, Object?>{};
    return {
      'id': attendee.id,
      'name': attendee.fullName,
      'email': attendee.email ?? '',
      'phone': attendee.phone ?? '',
      'event': event['title']?.toString() ?? 'Event',
      'booking': reservation['id']?.toString() ?? attendee.reservationId,
      'reservation_id': attendee.reservationId,
      'checked_in_at': attendee.checkedInAt?.toIso8601String() ?? '',
      'reservation_status': reservation['status']?.toString() ?? '',
      'quantity': reservation['quantity']?.toString() ?? '1',
    };
  }

  List<ReservationAttendee> get _visibleAttendees => _attendees.where((attendee) {
    final reservation = attendee.reservation ?? const <String, Object?>{};
    final eventId = reservation['event_id']?.toString();
    final selectedMatches = _selectedEventId == null || eventId == _selectedEventId;
    final checked = attendee.checkedInAt != null;
    final statusMatches = selectedFilter == 'All' ||
        (selectedFilter == 'Checked in' ? checked : !checked);
    final query = _search.trim().toLowerCase();
    final event = reservation['events'] is Map
        ? Map<String, Object?>.from(reservation['events'] as Map)
        : const <String, Object?>{};
    final text = '${attendee.fullName} ${attendee.email ?? ''} ${event['title'] ?? ''}'.toLowerCase();
    return selectedMatches && statusMatches && text.contains(query);
  }).toList();

  List<ReservationAttendee> get _forSelectedEvent => _attendees.where((attendee) {
    final reservation = attendee.reservation ?? const <String, Object?>{};
    return _selectedEventId == null || reservation['event_id'] == _selectedEventId;
  }).toList();

  Future<void> _addAttendee() async {
    final eligible = _reservations.where((reservation) =>
      (_selectedEventId == null || reservation.eventId == _selectedEventId) &&
      (reservation.status == ReservationStatus.pending || reservation.status == ReservationStatus.confirmed)
    ).toList();
    if (eligible.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Create a pending or confirmed reservation before adding its attendees.'),
      ));
      return;
    }
    final name = TextEditingController();
    final email = TextEditingController();
    final phone = TextEditingController();
    var reservationId = eligible.first.id;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(builder: (context, setDialogState) => AlertDialog(
        title: const Text('Add participant'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            initialValue: reservationId,
            decoration: const InputDecoration(labelText: 'Reservation'),
            items: eligible.map((item) => DropdownMenuItem(
              value: item.id,
              child: Text('${item.contactName} • ${item.eventTitle ?? 'Event'}', overflow: TextOverflow.ellipsis),
            )).toList(),
            onChanged: (value) { if (value != null) setDialogState(() => reservationId = value); },
          ),
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Full name')),
          TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email (optional)')),
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone (optional)')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Add')),
        ],
      )),
    );
    if (!mounted) {
      name.dispose();
      email.dispose();
      phone.dispose();
      return;
    }
    try {
      if (saved == true) {
        if (name.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Enter the participant name.')),
          );
        } else {
          await _repository.addAttendee(
            reservationId: reservationId,
            fullName: name.text,
            email: email.text,
            phone: phone.text,
          );
          await _load();
        }
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(userFacingError(error))),
        );
      }
    } finally {
      name.dispose();
      email.dispose();
      phone.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleAttendees;
    final checkedCount = _forSelectedEvent.where((row) => row.checkedInAt != null).length;
    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        title: const Text('Participants'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh), tooltip: 'Refresh'),
          IconButton(onPressed: _addAttendee, icon: const Icon(Icons.person_add_alt_1), tooltip: 'Add participant'),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!, textAlign: TextAlign.center), const SizedBox(height: 12), OutlinedButton(onPressed: _load, child: const Text('Retry'))])))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(padding: const EdgeInsets.all(18), children: [
                    DropdownButtonFormField<String?>(
                      initialValue: _selectedEventId,
                      decoration: const InputDecoration(labelText: 'Event', border: OutlineInputBorder()),
                      items: [
                        const DropdownMenuItem<String?>(value: null, child: Text('All events')),
                        ..._events.map((event) => DropdownMenuItem<String?>(value: event.id, child: Text(event.title))),
                      ],
                      onChanged: (value) => setState(() => _selectedEventId = value),
                    ),
                    const SizedBox(height: 12),
                    Card(color: context.card, child: Padding(padding: const EdgeInsets.all(16), child: Text('${_forSelectedEvent.length} listed • $checkedCount checked in', style: TextStyle(color: context.textPrimary, fontWeight: FontWeight.w600)))),
                    const SizedBox(height: 12),
                    TextField(controller: _searchController, onChanged: (value) => setState(() => _search = value), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search participants', border: OutlineInputBorder())),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, children: ['All', 'Checked in', 'Not checked in'].map((filter) => ChoiceChip(label: Text(filter), selected: selectedFilter == filter, onSelected: (_) => setState(() => selectedFilter = filter))).toList()),
                    const SizedBox(height: 12),
                    if (visible.isEmpty)
                      const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('No participants match this selection.')))
                    else
                      ...visible.map((attendee) => Card(
                        color: context.card,
                        child: ListTile(
                          leading: CircleAvatar(child: Text(attendee.fullName.isEmpty ? '?' : attendee.fullName[0].toUpperCase())),
                          title: Text(attendee.fullName),
                          subtitle: Text('${_eventTitle(attendee)}\n${attendee.email ?? 'No email'}', maxLines: 2, overflow: TextOverflow.ellipsis),
                          isThreeLine: true,
                          trailing: Icon(attendee.checkedInAt == null ? Icons.radio_button_unchecked : Icons.check_circle, color: attendee.checkedInAt == null ? Colors.grey : context.accent),
                          onTap: () => Navigator.pushNamed(context, AppRoutes.attendeeDetails, arguments: _routeData(attendee)).then((_) => _load()),
                        ),
                      )),
                  ]),
                ),
    );
  }

  String _eventTitle(ReservationAttendee attendee) {
    final reservation = attendee.reservation ?? const <String, Object?>{};
    final event = reservation['events'];
    return event is Map ? event['title']?.toString() ?? 'Event' : 'Event';
  }
}
