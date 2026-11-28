import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_x.dart';
import '../../models/event.dart';
import '../../models/reservation.dart';
import '../../services/app_error.dart';
import '../../services/event_repository.dart';
import '../../services/reservation_repository.dart';

class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  final _repository = ReservationRepository();
  final _searchController = TextEditingController();
  List<Reservation> _reservations = const [];
  List<Event> _events = const [];
  String selectedFilter = 'All';
  String searchQuery = '';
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
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<Object>([
        _repository.list(),
        EventRepository().list(status: EventStatus.published),
      ]);
      if (mounted) {
        setState(() {
          _reservations = results[0] as List<Reservation>;
          _events = results[1] as List<Event>;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = userFacingError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Reservation> get _filtered {
    final query = searchQuery.trim().toLowerCase();
    return _reservations.where((reservation) {
      final statusMatches = selectedFilter == 'All' ||
          reservation.status.databaseValue == selectedFilter.toLowerCase();
      final text = [
        reservation.id,
        reservation.contactName,
        reservation.contactEmail,
        reservation.eventTitle ?? '',
      ].join(' ').toLowerCase();
      return statusMatches && text.contains(query);
    }).toList();
  }

  Future<void> _chooseFilter() async {
    const filters = ['All', 'Pending', 'Confirmed', 'Rejected', 'Cancelled'];
    final value = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: filters
              .map((filter) => ListTile(
                    title: Text(filter),
                    trailing: selectedFilter == filter
                        ? const Icon(Icons.check)
                        : null,
                    onTap: () => Navigator.pop(context, filter),
                  ))
              .toList(),
        ),
      ),
    );
    if (value != null && mounted) setState(() => selectedFilter = value);
  }

  void _openDetails(Reservation reservation) {
    final args = reservation.toJson()
      ..['events'] = {
        'title': reservation.eventTitle,
        'starts_at': reservation.eventStartsAt?.toUtc().toIso8601String(),
      };
    Navigator.pushNamed(context, AppRoutes.bookingDetails, arguments: args)
        .then((_) => _load());
  }

  Future<void> _createReservation() async {
    if (_events.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Create and publish an event before recording a reservation.'),
      ));
      return;
    }
    final name = TextEditingController();
    final email = TextEditingController();
    final phone = TextEditingController();
    final quantity = TextEditingController(text: '1');
    var eventId = _events.first.id;
    final submit = await showDialog<bool>(context: context, builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text('Record a reservation'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            initialValue: eventId,
            decoration: const InputDecoration(labelText: 'Published event'),
            items: _events.map((event) => DropdownMenuItem(value: event.id, child: Text(event.title, overflow: TextOverflow.ellipsis))).toList(),
            onChanged: (value) { if (value != null) setDialogState(() => eventId = value); },
          ),
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Guest name')),
          TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Guest email')),
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone (optional)')),
          TextField(controller: quantity, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Seats')),
          const SizedBox(height: 8),
          const Text('The reservation is saved as pending. Capacity is checked by the database.', style: TextStyle(color: Colors.grey, fontSize: 12)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Save reservation')),
        ],
      ),
    ));
    if (submit == true) {
      final seatCount = int.tryParse(quantity.text.trim());
      if (name.text.trim().isEmpty || email.text.trim().isEmpty || seatCount == null || seatCount <= 0) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a guest name, email, and positive seat count.')));
      } else {
        try {
          await _repository.create(
            eventId: eventId,
            contactName: name.text,
            contactEmail: email.text,
            contactPhone: phone.text,
            quantity: seatCount,
          );
          await _load();
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reservation recorded as pending.')));
        } catch (error) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(userFacingError(error))));
        }
      }
    }
    name.dispose(); email.dispose(); phone.dispose(); quantity.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        title: const Text('Bookings'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
          IconButton(onPressed: _createReservation, icon: const Icon(Icons.add), tooltip: 'Record reservation'),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Manage bookings', style: TextStyle(
              fontSize: 25, fontWeight: FontWeight.bold, color: context.textPrimary,
            )),
            const SizedBox(height: 6),
            const Text('Reservations received for your events.', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 18),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Search by guest, email, or event',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: context.card,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _chooseFilter,
              icon: const Icon(Icons.filter_list),
              label: Text(selectedFilter),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? _MessageState(message: _error!, action: _load)
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: _filtered.isEmpty
                              ? ListView(children: const [
                                  SizedBox(height: 130),
                                  _EmptyBookings(),
                                ])
                              : ListView.separated(
                                  itemCount: _filtered.length,
                                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                                  itemBuilder: (context, index) => _bookingCard(_filtered[index]),
                                ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bookingCard(Reservation reservation) {
    final startsAt = reservation.eventStartsAt?.toLocal();
    final statusColor = switch (reservation.status) {
      ReservationStatus.confirmed => context.accentStrong,
      ReservationStatus.pending => context.warningText,
      _ => context.textMuted,
    };
    return Card(
      color: context.card,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openDetails(reservation),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.confirmation_number_outlined, color: context.accent),
              const SizedBox(width: 10),
              Expanded(child: Text(reservation.contactName, style: TextStyle(fontWeight: FontWeight.bold, color: context.textPrimary))),
              Text(_statusLabel(reservation.status), style: TextStyle(color: statusColor, fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 10),
            Text(reservation.eventTitle ?? 'Event', style: TextStyle(color: context.textPrimary)),
            const SizedBox(height: 6),
            Text('${reservation.quantity} seat${reservation.quantity == 1 ? '' : 's'} • ${startsAt == null ? 'Date unavailable' : _date(startsAt)}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 6),
            Text(reservation.contactEmail, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ]),
        ),
      ),
    );
  }

  static String _date(DateTime date) => '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  static String _statusLabel(ReservationStatus status) => switch (status) {
    ReservationStatus.pending => 'Pending',
    ReservationStatus.confirmed => 'Confirmed',
    ReservationStatus.rejected => 'Rejected',
    ReservationStatus.cancelled => 'Cancelled',
  };
}

class _MessageState extends StatelessWidget {
  const _MessageState({required this.message, required this.action});
  final String message;
  final VoidCallback action;
  @override
  Widget build(BuildContext context) => Center(child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [Text(message, textAlign: TextAlign.center), const SizedBox(height: 12), OutlinedButton(onPressed: action, child: const Text('Retry'))],
  ));
}

class _EmptyBookings extends StatelessWidget {
  const _EmptyBookings();
  @override
  Widget build(BuildContext context) => const Center(child: Column(children: [
    Icon(Icons.event_busy_outlined, size: 52, color: Colors.grey),
    SizedBox(height: 10),
    Text('No reservations found.', style: TextStyle(color: Colors.grey)),
  ]));
}
