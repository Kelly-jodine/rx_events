import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase/supabase_runtime.dart';
import '../models/organization_member.dart';
import '../screens/auth/backend_setup_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/organizations/organization_setup_screen.dart';
import '../services/active_organization.dart';
import '../services/organization_repository.dart';

class AuthRouteGuard extends StatefulWidget {
  const AuthRouteGuard({
    required this.child,
    this.ownerOnly = false,
    this.allowNoOrganization = false,
    super.key,
  });

  final Widget child;
  final bool ownerOnly;
  final bool allowNoOrganization;

  @override
  State<AuthRouteGuard> createState() => _AuthRouteGuardState();
}

class _AuthRouteGuardState extends State<AuthRouteGuard> {
  late Future<List<OrganizationMembership>> _memberships;
  String? _loadedUserId;

  @override
  void initState() {
    super.initState();
    _loadMemberships(SupabaseRuntime.isConfigured
        ? SupabaseRuntime.client.auth.currentUser
        : null);
  }

  void _loadMemberships(User? user) {
    if (_loadedUserId != user?.id) ActiveOrganization.clear();
    _loadedUserId = user?.id;
    _memberships = user == null
        ? Future.value(<OrganizationMembership>[])
        : OrganizationRepository().getMyOrganizations();
  }

  @override
  Widget build(BuildContext context) {
    if (!SupabaseRuntime.isConfigured) return const BackendSetupScreen();

    return StreamBuilder<AuthState>(
      stream: SupabaseRuntime.client.auth.onAuthStateChange,
      initialData: AuthState(
        AuthChangeEvent.initialSession,
        SupabaseRuntime.client.auth.currentSession,
      ),
      builder: (context, _) {
        final user = SupabaseRuntime.client.auth.currentUser;
        if (user == null) {
          ActiveOrganization.clear();
          return const LoginScreen();
        }
        if (_loadedUserId != user.id) {
          _loadMemberships(user);
        }
        return FutureBuilder<List<OrganizationMembership>>(
          future: _memberships,
          builder: (context, membershipsSnapshot) {
            if (membershipsSnapshot.hasError) {
              return _LoadError(
                onRetry: () {
                  setState(() => _loadMemberships(user));
                },
              );
            }
            if (membershipsSnapshot.connectionState != ConnectionState.done) {
              return const _LoadingScreen();
            }
            final memberships = membershipsSnapshot.data ?? const [];
            if (memberships.isEmpty) {
              ActiveOrganization.clear();
              return widget.allowNoOrganization
                  ? widget.child
                  : const OrganizationSetupScreen();
            }

            final active = widget.ownerOnly
                ? memberships.firstWhere(
                    (entry) => entry.membership.role == OrganizationMemberRole.owner,
                    orElse: () => memberships.first,
                  )
                : memberships.first;
            ActiveOrganization.set(
              organization: active.organization,
              membership: active.membership,
            );
            if (widget.ownerOnly &&
                active.membership.role != OrganizationMemberRole.owner) {
              return const _OwnerAccessScreen();
            }
            return widget.child;
          },
        );
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(child: CircularProgressIndicator()),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Your organization could not be loaded.'),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    ),
  );
}

class _OwnerAccessScreen extends StatelessWidget {
  const _OwnerAccessScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Owner access required')),
    body: const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Your organization role does not allow this operation. '
          'Ask an organization owner for access.',
          textAlign: TextAlign.center,
        ),
      ),
    ),
  );
}
