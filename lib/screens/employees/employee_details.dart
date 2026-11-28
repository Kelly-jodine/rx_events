import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_x.dart';
import '../../models/staff_contact.dart';
import '../../services/app_error.dart';
import '../../services/staff_contact_repository.dart';

class EmployeeDetailsScreen extends StatefulWidget {
  const EmployeeDetailsScreen({super.key});

  @override
  State<EmployeeDetailsScreen> createState() => _EmployeeDetailsScreenState();
}

class _EmployeeDetailsScreenState extends State<EmployeeDetailsScreen> {
  StaffContact? _contact;
  bool _loaded = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map) {
      try { _contact = StaffContact.fromJson(Map<String, Object?>.from(args)); } catch (_) { }
    }
  }

  Future<void> _edit() async {
    final contact = _contact;
    if (contact == null) return;
    final name = TextEditingController(text: contact.fullName);
    final email = TextEditingController(text: contact.email ?? '');
    final phone = TextEditingController(text: contact.phone ?? '');
    final position = TextEditingController(text: contact.position ?? '');
    final saved = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Edit staff contact'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Full name')),
        TextField(controller: email, decoration: const InputDecoration(labelText: 'Email')),
        TextField(controller: phone, decoration: const InputDecoration(labelText: 'Phone')),
        TextField(controller: position, decoration: const InputDecoration(labelText: 'Position')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Save')),
      ],
    ));
    if (saved == true) {
      if (name.text.trim().isEmpty) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a name.')));
      } else {
        try {
          await StaffContactRepository().update(id: contact.id, fullName: name.text, email: email.text, phone: phone.text, position: position.text);
          if (mounted) {
            setState(
              () => _contact = StaffContact(
                id: contact.id,
                organizationId: contact.organizationId,
                fullName: name.text.trim(),
                email: _optional(email.text),
                phone: _optional(phone.text),
                position: _optional(position.text),
                isActive: contact.isActive,
                createdAt: contact.createdAt,
                updatedAt: contact.updatedAt,
                createdBy: contact.createdBy,
              ),
            );
          }
        } catch (error) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(userFacingError(error)))); }
      }
    }
    name.dispose(); email.dispose(); phone.dispose(); position.dispose();
  }

  Future<void> _setActive(bool active) async {
    final contact = _contact;
    if (contact == null || _saving) return;
    setState(() => _saving = true);
    try {
      await StaffContactRepository().setActive(contact.id, active);
      if (mounted) {
        setState(
          () => _contact = StaffContact(
            id: contact.id,
            organizationId: contact.organizationId,
            fullName: contact.fullName,
            email: contact.email,
            phone: contact.phone,
            position: contact.position,
            isActive: active,
            createdAt: contact.createdAt,
            updatedAt: contact.updatedAt,
            createdBy: contact.createdBy,
          ),
        );
      }
    } catch (error) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(userFacingError(error)))); }
    finally { if (mounted) setState(() => _saving = false); }
  }

  Future<void> _remove() async {
    final contact = _contact;
    if (contact == null) return;
    final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Remove contact?'),
      content: const Text('This removes the staff contact record. It does not affect a user account.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Keep')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Remove')),
      ],
    ));
    if (confirmed != true) return;
    try {
      await StaffContactRepository().remove(contact.id);
      if (mounted) Navigator.pop(context);
    } catch (error) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(userFacingError(error)))); }
  }

  @override
  Widget build(BuildContext context) {
    final contact = _contact;
    if (contact == null) return Scaffold(appBar: AppBar(title: const Text('Staff contact')), body: const Center(child: Text('Contact details are unavailable.')));
    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(title: const Text('Staff contact'), backgroundColor: AppColors.primary, foregroundColor: Colors.white, actions: [IconButton(onPressed: _edit, icon: const Icon(Icons.edit_outlined))]),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Card(color: AppColors.primary, child: Padding(padding: const EdgeInsets.all(22), child: Column(children: [
          CircleAvatar(radius: 38, child: Text(contact.fullName[0].toUpperCase(), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold))),
          const SizedBox(height: 12),
          Text(contact.fullName, style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
          Text(contact.position ?? 'Staff contact', style: const TextStyle(color: Colors.white70)),
        ]))),
        const SizedBox(height: 14),
        Card(color: context.card, child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Contact details', style: TextStyle(fontWeight: FontWeight.bold, color: context.textPrimary)),
          const SizedBox(height: 12),
          _row('Email', contact.email ?? 'Not provided'),
          _row('Phone', contact.phone ?? 'Not provided'),
          _row('Position', contact.position ?? 'Not specified'),
          _row('Added', '${contact.createdAt.toLocal().day}/${contact.createdAt.toLocal().month}/${contact.createdAt.toLocal().year}'),
          _row('App access', 'None — contact record only'),
        ]))),
        const SizedBox(height: 16),
        OutlinedButton.icon(onPressed: _saving ? null : () => _setActive(!contact.isActive), icon: Icon(contact.isActive ? Icons.person_off_outlined : Icons.person_add_alt_1), label: Text(_saving ? 'Saving…' : contact.isActive ? 'Deactivate contact' : 'Activate contact')),
        TextButton.icon(onPressed: _remove, icon: const Icon(Icons.delete_outline), label: const Text('Remove contact'), style: TextButton.styleFrom(foregroundColor: context.dangerText)),
      ]),
    );
  }

  static String? _optional(String value) => value.trim().isEmpty ? null : value.trim();
  Widget _row(String label, String value) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [SizedBox(width: 95, child: Text(label, style: const TextStyle(color: Colors.grey))), Expanded(child: Text(value, style: TextStyle(color: context.textPrimary)))]));
}
