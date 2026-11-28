import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/theme/theme_x.dart';
import '../../services/active_organization.dart';
import '../../services/app_error.dart';
import '../../services/auth_repository.dart';
import '../../services/password_policy.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String selectedLanguage = 'English';

  Map<String, String> _sessionProfile = const {};

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeController.isDarkMode.value;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {
              Navigator.pushNamed(context, AppRoutes.notifications);
            },
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileCard(),

            const SizedBox(height: 8),

            _buildSectionTitle('Account'),

            _buildSettingsCard(
              children: [
                _buildSettingsTile(
                  icon: Icons.person_outline,
                  title: 'Edit Profile',
                  subtitle: 'Update your personal information',
                  onTap: () async {
                    final updatedProfile = await Navigator.pushNamed<Object?>(
                      context,
                      AppRoutes.editProfile,
                    );

                    if (!context.mounted ||
                        updatedProfile is! Map<String, String>) {
                      return;
                    }

                    setState(() {
                      _sessionProfile = updatedProfile;
                    });
                  },
                ),
                _buildDivider(),
                _buildSettingsTile(
                  icon: Icons.lock_outline,
                  title: 'Change Password',
                  subtitle: 'Update your account password',
                  onTap: _showChangePasswordDialog,
                ),
                _buildDivider(),
                _buildSettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy & Security',
                  subtitle: 'Manage your privacy & security settings',
                  onTap: _showPrivacyDialog,
                ),
              ],
            ),

            const SizedBox(height: 8),

            if (ActiveOrganization.isOwner) ...[
              _buildSectionTitle('Organization'),
              _buildSettingsCard(
                children: [
                  _buildSettingsTile(
                    icon: Icons.business_outlined,
                    title: 'Organization settings',
                    subtitle: 'Update your organization name',
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.organizationSettings,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],

            _buildSectionTitle('Preferences'),

            _buildSettingsCard(
              children: [
                _buildSettingsTile(
                  icon: Icons.notifications_none,
                  title: 'Notifications',
                  subtitle: 'Server notifications are not configured',
                  onTap: () {
                    Navigator.pushNamed(context, AppRoutes.notifications);
                  },
                ),
                _buildDivider(),
                _buildSettingsTile(
                  icon: Icons.language,
                  title: 'Language',
                  subtitle: 'English is currently available',
                  trailing: Text(
                    selectedLanguage,
                    style: TextStyle(
                      color: context.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onTap: _showLanguageDialog,
                ),
                _buildDivider(),
                _buildSettingsTile(
                  icon: Icons.brightness_6_outlined,
                  title: 'Theme',
                  subtitle: 'Choose your app theme',
                  trailing: Text(
                    isDark ? 'Dark' : 'Light',
                    style: TextStyle(
                      color: context.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  onTap: _showThemeDialog,
                ),
              ],
            ),

            const SizedBox(height: 8),

            _buildSectionTitle('Support'),

            _buildSettingsCard(
              children: [
                _buildSettingsTile(
                  icon: Icons.help_outline,
                  title: 'Help & Support',
                  subtitle: 'Get help & contact support',
                  onTap: _showHelpDialog,
                ),
                _buildDivider(),
                _buildSettingsTile(
                  icon: Icons.menu,
                  title: 'Terms & Conditions',
                  subtitle: 'Read our terms & conditions',
                  onTap: _showTermsDialog,
                ),
                _buildDivider(),
                _buildSettingsTile(
                  icon: Icons.alternate_email,
                  title: 'About',
                  subtitle: 'App version 1.0.0',
                  onTap: _showAboutDialog,
                ),
              ],
            ),

            const SizedBox(height: 10),

            _buildLogoutButton(),

            const SizedBox(height: 12),
          ],
        ),
      ),

      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildProfileCard() {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        Navigator.pushNamed(context, AppRoutes.profile);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.tintSurface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.dark,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 28),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _sessionProfile['name'] ??
                        AuthRepository().currentUser?.userMetadata?['display_name']?.toString() ??
                        'User',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ActiveOrganization.membership?.role.databaseValue ?? 'Member',
                    style: TextStyle(
                      color: context.accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _sessionProfile['email'] ?? AuthRepository().currentUser?.email ?? '',
                    style: TextStyle(fontSize: 10, color: context.textMuted),
                  ),
                ],
              ),
            ),

            const Icon(Icons.chevron_right, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 4, bottom: 5),
      child: Text(
        title,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildSettingsCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: context.tintSurface,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 17, color: context.accentStrong),
            ),

            const SizedBox(width: 9),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 9,
                      color: Theme.of(
                        context,
                      ).textTheme.bodySmall?.color?.withValues(alpha: 0.7),
                    ),
                  ),
                ],
              ),
            ),

            if (trailing != null) ...[trailing, const SizedBox(width: 4)],

            const Icon(Icons.chevron_right, size: 17),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      thickness: 0.6,
      indent: 47,
      endIndent: 0,
      color: Colors.grey.withValues(alpha: 0.35),
    );
  }

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 40,
      child: ElevatedButton.icon(
        onPressed: _showLogoutDialog,
        icon: const Icon(Icons.logout, size: 18),
        label: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Logout',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
            Text('Sign out of your account', style: TextStyle(fontSize: 8)),
          ],
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFFCACA),
          foregroundColor: Colors.red,
          elevation: 0,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  Widget _buildBottomNavigationBar() {
    return BottomNavigationBar(
      currentIndex: 3,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: Colors.grey,
      onTap: (index) {
        switch (index) {
          case 0:
            Navigator.pushReplacementNamed(context, AppRoutes.dashboard);
            break;

          case 1:
            Navigator.pushReplacementNamed(context, AppRoutes.events);
            break;

          case 2:
            Navigator.pushNamed(context, AppRoutes.createEvent);
            break;

          case 3:
            break;
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          activeIcon: Icon(Icons.dashboard),
          label: 'Dashboard',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.event_outlined),
          activeIcon: Icon(Icons.event),
          label: 'Events',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.add_circle_outline),
          activeIcon: Icon(Icons.add_circle),
          label: 'Create',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          activeIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }

  void _showLanguageDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Language'),
        content: const Text('Only English is available in this build.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _buildChoiceTile({
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      title: Text(title),
      trailing: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: selected ? context.accent : Colors.grey,
      ),
    );
  }

  void _showThemeDialog() {
    final isDark = ThemeController.isDarkMode.value;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Choose Theme'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildChoiceTile(
                title: 'Light',
                selected: !isDark,
                onTap: () {
                  if (ThemeController.isDarkMode.value) {
                    ThemeController.toggleTheme();
                  }

                  setState(() {});
                  Navigator.pop(dialogContext);
                },
              ),
              _buildChoiceTile(
                title: 'Dark',
                selected: isDark,
                onTap: () {
                  if (!ThemeController.isDarkMode.value) {
                    ThemeController.toggleTheme();
                  }

                  setState(() {});
                  Navigator.pop(dialogContext);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showChangePasswordDialog() {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Change Password'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current Password',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New Password',
                    prefixIcon: Icon(Icons.lock_reset),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm Password',
                    prefixIcon: Icon(Icons.lock_reset),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final current = currentPasswordController.text;
                final next = newPasswordController.text;
                final confirm = confirmPasswordController.text;

                if (current.isEmpty || next.isEmpty || confirm.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please fill in all three fields.'),
                    ),
                  );
                  return;
                }

                if (!PasswordPolicy.isValid(next)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(PasswordPolicy.errorMessage),
                    ),
                  );
                  return;
                }

                if (next != confirm) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Passwords do not match.')),
                  );
                  return;
                }

                try {
                  await AuthRepository().changePassword(
                    currentPassword: current,
                    newPassword: next,
                  );
                  if (!mounted || !dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Password updated.')),
                  );
                } catch (error) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(userFacingError(error))),
                    );
                  }
                }
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    ).whenComplete(() {
      currentPasswordController.dispose();
      newPasswordController.dispose();
      confirmPasswordController.dispose();
    });
  }

  static const List<Map<String, String>> _termsSections = [
    {
      'heading': 'Use of the platform',
      'body':
          'Rx Events helps organizers maintain event and organization records. '
          'Keep the information you enter accurate and use the app only for '
          'lawful purposes.',
    },
    {
      'heading': 'Event management responsibilities',
      'body':
          'Organizers are responsible for their event details, schedules, '
          'venue rules and attendee communication. Event records are stored '
          'in the configured Supabase project.',
    },
    {
      'heading': 'Booking information',
      'body':
          'Reservation records and their status are maintained by the '
          'organizer. Availability depends on the event capacity and the '
          'configured reservation workflow.',
    },
    {
      'heading': 'Payments',
      'body':
          'Online payment processing is not part of this MVP. Rx Events does '
          'not collect or record payment transactions.',
    },
    {
      'heading': 'Account security',
      'body':
          'Keep your login details private. You are responsible for activity '
          'performed through your account. Access to organization records is '
          'controlled by authenticated membership and database policies.',
    },
    {
      'heading': 'Updates to these terms',
      'body':
          'This product information may change as the application develops. '
          'It is not a substitute for formal legal terms.',
    },
  ];

  void _showTermsDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Terms & Conditions'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final section in _termsSections) ...[
                    Text(
                      section['heading'] ?? '',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      section['body'] ?? '',
                      style: const TextStyle(fontSize: 12, height: 1.5),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    'Product information only. Not formal legal terms.',
                    style: TextStyle(
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                      color: dialogContext.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: 'Rx Events',
      applicationVersion: '1.0.0',
      applicationIcon: Icon(Icons.event, color: context.accent, size: 40),
      children: const [
        Text(
          'Rx Events is an event management application '
          'designed to help organizers manage events, '
          'bookings, attendees and more.',
        ),
      ],
    );
  }

  void _showPrivacyDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Privacy & Security'),
        content: const Text(
          'Two-factor authentication, attendee privacy preferences, and notification preferences are not configured in this MVP. Supabase row-level security still controls access to organization data.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showHelpDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Help & Support'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quick help',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
              SizedBox(height: 6),
              Text(
                '• Create an event from the + Create button.\n'
                '• Open an event card to review, edit, or cancel it.\n'
                '• Reports show event and reservation counts. Payment, push notification, and data export services are not enabled.',
                style: TextStyle(fontSize: 12, height: 1.5),
              ),
              SizedBox(height: 12),
              Text('Support contact has not been configured.', style: TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _signOut();
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _signOut() async {
    try {
      await AuthRepository().signOut();
      ActiveOrganization.clear();
      if (mounted) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          AppRoutes.login,
          (route) => false,
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(userFacingError(error))),
        );
      }
    }
  }
}
