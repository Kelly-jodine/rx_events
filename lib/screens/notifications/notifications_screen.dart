import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/theme_x.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.bg,
    appBar: AppBar(title: const Text('Notifications'), backgroundColor: AppColors.primary, foregroundColor: Colors.white),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.notifications_none, size: 58, color: context.textMuted),
          const SizedBox(height: 16),
          Text('No server notifications yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: context.textPrimary)),
          const SizedBox(height: 8),
          Text(
            'This screen does not display local sample alerts. Server notifications and push delivery need a notification service, which has not been configured.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.textMuted),
          ),
        ]),
      ),
    ),
  );
}
