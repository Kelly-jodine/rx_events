import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_x.dart';
import '../../models/staff_contact.dart';
import '../../services/app_error.dart';
import '../../services/staff_contact_repository.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final _repository = StaffContactRepository();
  final _searchController = TextEditingController();
  List<StaffContact> _contacts = const [];
  String selectedFilter = 'All';
  String _search = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _searchController.dispose(); super.dispose(); }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await _repository.list();
      if (mounted) {
        setState(() => _contacts = rows);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = userFacingError(error));
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  List<StaffContact> get _filtered => _contacts.where((contact) {
    final status = selectedFilter == 'All' ||
        (selectedFilter == 'Active' ? contact.isActive : !contact.isActive);
    final query = _search.trim().toLowerCase();
    final text = '${contact.fullName} ${contact.email ?? ''} ${contact.position ?? ''}'.toLowerCase();
    return status && text.contains(query);
  }).toList();

  Future<void> _addContact() async {
    final name = TextEditingController();
    final email = TextEditingController();
    final phone = TextEditingController();
    final position = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add staff contact'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Full name'),
              ),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email (optional)'),
              ),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone (optional)'),
              ),
              TextField(
                controller: position,
                decoration: const InputDecoration(labelText: 'Position (optional)'),
              ),
              const SizedBox(height: 8),
              const Text(
                'This records contact details only. It does not create an account or grant app access.',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (!mounted) {
      name.dispose();
      email.dispose();
      phone.dispose();
      position.dispose();
      return;
    }
    try {
      if (saved == true) {
        if (name.text.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Enter a name.')),
          );
        } else {
          await _repository.create(
            fullName: name.text,
            email: email.text,
            phone: phone.text,
            position: position.text,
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
      position.dispose();
    }
  }

  Future<void> _open(StaffContact contact) async {
    await Navigator.pushNamed(
      context,
      AppRoutes.employeeDetails,
      arguments: contact.toJson(),
    );
    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.bg,
    appBar: AppBar(
      title: const Text('Staff contacts'),
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      actions: [
        IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        IconButton(onPressed: _addContact, icon: const Icon(Icons.person_add_alt_1)),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!, textAlign: TextAlign.center), const SizedBox(height: 12), OutlinedButton(onPressed: _load, child: const Text('Retry'))])))
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(padding: const EdgeInsets.all(18), children: [
                  Card(color: context.card, child: const Padding(padding: EdgeInsets.all(14), child: Text('Staff contacts are not organization members and do not have application permissions.'))),
                  const SizedBox(height: 12),
                  TextField(controller: _searchController, onChanged: (value) => setState(() => _search = value), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search staff', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: ['All', 'Active', 'Inactive']
                        .map(
                          (filter) => ChoiceChip(
                            label: Text(filter),
                            selected: selectedFilter == filter,
                            onSelected: (_) =>
                                setState(() => selectedFilter = filter),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  if (_filtered.isEmpty)
                    const Padding(padding: EdgeInsets.all(30), child: Center(child: Text('No staff contacts found.')))
                  else
                    ..._filtered.map((contact) => Card(
                      color: context.card,
                      child: ListTile(
                        leading: CircleAvatar(child: Text(contact.fullName.isEmpty ? '?' : contact.fullName[0].toUpperCase())),
                        title: Text(contact.fullName),
                        subtitle: Text('${contact.position ?? 'Staff contact'} • ${contact.isActive ? 'Active' : 'Inactive'}\n${contact.email ?? contact.phone ?? 'No contact details'}'),
                        isThreeLine: true,
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _open(contact),
                      ),
                    )),
                ]),
              ),
  );
}
