import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_x.dart';
import '../../services/app_error.dart';
import '../../services/reservation_repository.dart';

class AttendeeDetailsScreen extends StatefulWidget {
  const AttendeeDetailsScreen({super.key});

  @override
  State<AttendeeDetailsScreen> createState() => _AttendeeDetailsScreenState();
}

class _AttendeeDetailsScreenState extends State<AttendeeDetailsScreen> {
  bool? _checkedOverride;
  bool _saving = false;

  Future<void> _toggle(String id, bool checked) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ReservationRepository().setCheckedIn(id, !checked);
      if (mounted) setState(() => _checkedOverride = !checked);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(userFacingError(error))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final arguments = ModalRoute.of(context)?.settings.arguments;
    final attendee = arguments is Map
        ? Map<String, String>.from(arguments)
        : const <String, String>{};
    final id = attendee['id'] ?? '';
    final name = attendee['name'] ?? 'Participant';
    final checkedIn = _checkedOverride ?? (attendee['checked_in_at']?.isNotEmpty == true);
    final isConfirmed = attendee['reservation_status'] == 'confirmed';
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();

    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(title: const Text('Participant details'), backgroundColor: AppColors.primary, foregroundColor: Colors.white),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Card(color: AppColors.primary, child: Padding(padding: const EdgeInsets.all(22), child: Column(children: [
          CircleAvatar(radius: 38, child: Text(initial, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold))),
          const SizedBox(height: 12),
          Text(name, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(checkedIn ? 'Checked in' : 'Not checked in', style: const TextStyle(color: Colors.white70)),
        ]))),
        const SizedBox(height: 14),
        _info(context, 'Contact information', [
          ('Email', attendee['email']?.isEmpty == true ? 'Not provided' : attendee['email'] ?? 'Not provided'),
          ('Phone', attendee['phone']?.isEmpty == true ? 'Not provided' : attendee['phone'] ?? 'Not provided'),
        ]),
        const SizedBox(height: 14),
        _info(context, 'Registration', [
          ('Event', attendee['event'] ?? 'Event'),
          ('Reservation', attendee['booking'] ?? 'Not available'),
          ('Seats reserved', attendee['quantity'] ?? '1'),
          ('Reservation status', attendee['reservation_status'] ?? 'Not available'),
        ]),
        const SizedBox(height: 20),
        if (id.isNotEmpty)
          FilledButton.icon(
            onPressed: _saving || (!checkedIn && !isConfirmed) ? null : () => _toggle(id, checkedIn),
            icon: Icon(checkedIn ? Icons.undo : Icons.login),
            label: Text(_saving ? 'Saving…' : checkedIn ? 'Undo check-in' : 'Check in participant'),
          ),
        if (!isConfirmed && !checkedIn)
          const Padding(padding: EdgeInsets.only(top: 8), child: Text('Confirm the reservation before checking in this participant.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey))),
      ]),
    );
  }

  static Widget _info(BuildContext context, String title, List<(String, String)> items) => Card(
    color: context.card,
    child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: context.textPrimary)),
      const SizedBox(height: 10),
      for (final (label, value) in items)
        Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(color: Colors.grey))),
          Expanded(child: Text(value, style: TextStyle(color: context.textPrimary))),
        ])),
    ])),
  );
}
