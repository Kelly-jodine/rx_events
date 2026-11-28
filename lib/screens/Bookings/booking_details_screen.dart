import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_x.dart';
import '../../models/reservation.dart';
import '../../services/app_error.dart';
import '../../services/reservation_repository.dart';

class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({super.key});

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  final _repository = ReservationRepository();
  bool _saving = false;

  Reservation? _reservation() {
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is! Map) return null;
    try {
      return Reservation.fromJson(Map<String, Object?>.from(arguments));
    } catch (_) {
      return null;
    }
  }

  Future<void> _setStatus(Reservation reservation, ReservationStatus status) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _repository.updateStatus(reservation.id, status);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reservation ${status.databaseValue}.')),
      );
      Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(userFacingError(error))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reservation = _reservation();
    if (reservation == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Booking details')),
        body: const Center(child: Text('Reservation details are unavailable.')),
      );
    }
    final raw = ModalRoute.of(context)?.settings.arguments;
    final row = raw is Map ? Map<String, Object?>.from(raw) : <String, Object?>{};
    final events = row['events'] is Map
        ? Map<String, Object?>.from(row['events'] as Map)
        : <String, Object?>{};
    final date = reservation.eventStartsAt?.toLocal();
    final status = switch (reservation.status) {
      ReservationStatus.pending => 'Pending',
      ReservationStatus.confirmed => 'Confirmed',
      ReservationStatus.rejected => 'Rejected',
      ReservationStatus.cancelled => 'Cancelled',
    };
    final canReview = reservation.status == ReservationStatus.pending;
    final canCancel = reservation.status == ReservationStatus.confirmed;

    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        title: const Text('Booking details'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            color: context.card,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Reservation', style: TextStyle(color: context.textMuted)),
                const SizedBox(height: 5),
                SelectableText(reservation.id, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: context.textPrimary)),
                const SizedBox(height: 10),
                Text(status, style: TextStyle(color: context.accentStrong, fontWeight: FontWeight.bold)),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          _infoCard(context, 'Guest information', [
            ('Name', reservation.contactName),
            ('Email', reservation.contactEmail),
            ('Phone', reservation.contactPhone ?? 'Not provided'),
          ]),
          const SizedBox(height: 14),
          _infoCard(context, 'Event information', [
            ('Event', reservation.eventTitle ?? events['title']?.toString() ?? 'Event'),
            ('Date', date == null ? 'Not available' : '${date.day}/${date.month}/${date.year}'),
            ('Seats', reservation.quantity.toString()),
          ]),
          const SizedBox(height: 14),
          _infoCard(context, 'Reservation information', [
            ('Created', _dateTime(reservation.createdAt.toLocal())),
            ('Updated', _dateTime(reservation.updatedAt.toLocal())),
            ('Payment', 'Payments are not enabled.'),
          ]),
          const SizedBox(height: 20),
          if (canReview) ...[
            FilledButton.icon(
              onPressed: _saving ? null : () => _setStatus(reservation, ReservationStatus.confirmed),
              icon: const Icon(Icons.check),
              label: Text(_saving ? 'Saving…' : 'Confirm reservation'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _saving ? null : () => _setStatus(reservation, ReservationStatus.rejected),
              icon: const Icon(Icons.close),
              label: const Text('Reject reservation'),
            ),
          ] else if (canCancel)
            OutlinedButton.icon(
              onPressed: _saving ? null : () => _setStatus(reservation, ReservationStatus.cancelled),
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Cancel reservation'),
            ),
        ],
      ),
    );
  }

  static String _dateTime(DateTime date) => '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  static Widget _infoCard(BuildContext context, String title, List<(String, String)> rows) => Card(
    color: context.card,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: context.textPrimary)),
        const SizedBox(height: 10),
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              SizedBox(width: 90, child: Text(label, style: const TextStyle(color: Colors.grey))),
              Expanded(child: Text(value, style: TextStyle(color: context.textPrimary))),
            ]),
          ),
      ]),
    ),
  );
}
