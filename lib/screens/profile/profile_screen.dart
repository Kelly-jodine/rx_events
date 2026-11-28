import 'package:flutter/material.dart';

import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_controller.dart';
import '../../core/theme/theme_x.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  // Profile edits are held in memory for this demo session only.
  Map<String, String> _sessionProfile = const {};

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeController.isDarkMode.value;

    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(
        backgroundColor: context.bg,
        foregroundColor: context.textPrimary,
        elevation: 0,
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _profileHero(isDark),
              const SizedBox(height: 16),
              _buildStats(),
              const SizedBox(height: 28),

              _sectionHeading('Personal information'),
              const SizedBox(height: 10),
              _profileAction(
                icon: Icons.person_outline_rounded,
                title: 'Edit profile',
                subtitle: 'Name, email and phone number',
                onTap: _editProfile,
              ),
              _profileAction(
                icon: Icons.lock_outline_rounded,
                title: 'Change password',
                subtitle: 'Keep your account secure',
                onTap: _showChangePasswordDialog,
              ),
              _profileAction(
                icon: Icons.notifications_none_rounded,
                title: 'Notifications',
                subtitle: 'View your activity and updates',
                onTap: () => Navigator.pushNamed(
                    context, AppRoutes.notifications),
              ),

              const SizedBox(height: 22),
              _sectionHeading('Preferences'),
              const SizedBox(height: 10),
              _darkModeTile(),

              const SizedBox(height: 22),
              _sectionHeading('Account & support'),
              const SizedBox(height: 10),
              _profileAction(
                icon: Icons.shield_outlined,
                title: 'Account & security',
                subtitle: 'Review account security settings',
                onTap: () => Navigator.pushNamed(context, AppRoutes.settings),
              ),
              _profileAction(
                icon: Icons.file_download_outlined,
                title: 'Download my data',
                subtitle: 'Prepare a copy of your demo information',
                onTap: _showDownloadDataDialog,
              ),
              _profileAction(
                icon: Icons.support_agent_outlined,
                title: 'Help & support',
                subtitle: 'Tips and contact information',
                onTap: _showHelpDialog,
              ),

              const SizedBox(height: 18),
              _logoutButton(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _bottomNavigationBar(),
    );
  }

  Future<void> _editProfile() async {
    final result = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.editProfile,
    );

    if (!mounted || result is! Map<String, String>) return;

    setState(() => _sessionProfile = result);
    _showMessage('Profile updated for this session.');
  }

  Widget _profileHero(bool isDark) {
    final name = _sessionProfile['name'] ?? 'Hilda';
    final email = _sessionProfile['email'] ?? 'hilda@rxevents.com';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF202C43), Color(0xFF172033)]
              : [
                  AppColors.primary.withValues(alpha: .12),
                  context.card,
                ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: .08)
              : AppColors.primary.withValues(alpha: .16),
        ),
      ),
      child: Column(
        children: [
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: .45),
                    width: 2,
                  ),
                ),
                child: CircleAvatar(
                  radius: 43,
                  backgroundColor: context.tintSurface,
                  child: Text(
                    name.isNotEmpty ? name.trim()[0].toUpperCase() : 'H',
                    style: TextStyle(
                      color: context.accentStrong,
                      fontSize: 31,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 1,
                right: 1,
                child: Container(
                  width: 17,
                  height: 17,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(color: context.card, width: 3),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            name,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: context.tintSurface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'EVENT ORGANIZER',
              style: TextStyle(
                color: context.accentStrong,
                fontSize: 9,
                letterSpacing: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 9),
          Text(
            email,
            style: TextStyle(color: context.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _editProfile,
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit profile'),
            style: OutlinedButton.styleFrom(
              foregroundColor: context.accent,
              side: BorderSide(color: context.accent.withValues(alpha: .4)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            value: '24',
            label: 'Events',
            icon: Icons.event_outlined,
            onTap: () => Navigator.pushNamed(context, AppRoutes.events),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            value: '486',
            label: 'Attendees',
            icon: Icons.people_outline_rounded,
            onTap: () => Navigator.pushNamed(context, AppRoutes.attendees),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            value: '₹6K',
            label: 'Revenue',
            icon: Icons.payments_outlined,
            onTap: () => Navigator.pushNamed(context, AppRoutes.payments),
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required String value,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: context.card,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: context.outline),
          ),
          child: Column(
            children: [
              Icon(icon, color: context.accent, size: 22),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  color: context.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(label,
                  style: TextStyle(color: context.textMuted, fontSize: 10)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeading(String title) {
    return Text(
      title,
      style: TextStyle(
        color: context.textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _profileAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: context.outline),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
        leading: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: context.tintSurface,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: context.accent, size: 21),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: context.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            subtitle,
            style: TextStyle(color: context.textMuted, fontSize: 10),
          ),
        ),
        trailing: Icon(Icons.chevron_right_rounded,
            color: context.textFaint, size: 22),
      ),
    );
  }

  Widget _darkModeTile() {
    final isDark = ThemeController.isDarkMode.value;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: context.card,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: context.outline),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: context.tintSurface,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(Icons.dark_mode_outlined, color: context.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Dark mode',
                    style: TextStyle(
                        color: context.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text('Choose your app appearance',
                    style: TextStyle(color: context.textMuted, fontSize: 10)),
              ],
            ),
          ),
          Switch(
            value: isDark,
            activeThumbColor: context.accent,
            onChanged: (value) {
              ThemeController.setDarkMode(value);
              setState(() {});
            },
          ),
        ],
      ),
    );
  }

  Widget _logoutButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _showLogoutDialog,
        icon: const Icon(Icons.logout_rounded),
        label: const Text('Log out',
            style: TextStyle(fontWeight: FontWeight.w700)),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red,
          side: BorderSide(color: Colors.red.withValues(alpha: .5)),
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15)),
        ),
      ),
    );
  }

  Widget _bottomNavigationBar() {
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
            activeIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard'),
        BottomNavigationBarItem(
            icon: Icon(Icons.event_outlined),
            activeIcon: Icon(Icons.event_rounded),
            label: 'Events'),
        BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline_rounded),
            activeIcon: Icon(Icons.add_circle_rounded),
            label: 'Create'),
        BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            activeIcon: Icon(Icons.person_rounded),
            label: 'Profile'),
      ],
    );
  }

  void _showChangePasswordDialog() {
    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change password'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _passwordField(_currentPasswordController, 'Current password'),
              const SizedBox(height: 12),
              _passwordField(_newPasswordController, 'New password'),
              const SizedBox(height: 12),
              _passwordField(_confirmPasswordController, 'Confirm new password'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (_currentPasswordController.text.isEmpty ||
                  _newPasswordController.text.isEmpty ||
                  _confirmPasswordController.text.isEmpty) {
                _showMessage('Please complete all password fields.');
                return;
              }
              if (_newPasswordController.text.length < 8) {
                _showMessage('New password must be at least 8 characters.');
                return;
              }
              if (_newPasswordController.text !=
                  _confirmPasswordController.text) {
                _showMessage('New passwords do not match.');
                return;
              }

              Navigator.pop(dialogContext);
              _showMessage(
                'Password checked for this demo session only. '
                'It has not been changed or stored.',
              );
            },
            child: const Text('Validate'),
          ),
        ],
      ),
    );
  }

  Widget _passwordField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      obscureText: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline_rounded),
        border: const OutlineInputBorder(),
      ),
    );
  }

  void _showDownloadDataDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Download my data'),
        content: const Text(
          'A demo data summary can include profile information, '
          '24 events, 128 bookings, 486 attendees and payment history. '
          'No export file is created by this demo action yet.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _showMessage('Demo export preview opened. No file was created.');
            },
            child: const Text('Preview'),
          ),
        ],
      ),
    );
  }

  void _showHelpDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Help & support'),
        content: const Text(
          'Quick help\\n'
          '• Create an event using the Create button.\\n'
          '• Open an event to view, edit or share it.\\n'
          '• Use Reports to review revenue and event performance.\\n\\n'
          'Contact\\n'
          'support@rxevents.com\\n'
          '+91 98765 43210',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Are you sure you want to log out of Rx Events?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Stay'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.login,
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}
