import 'package:flutter/material.dart';

import '../../core/supabase/supabase_runtime.dart';
import '../../core/theme/theme_x.dart';

class BackendSetupScreen extends StatelessWidget {
  const BackendSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bg,
      appBar: AppBar(title: const Text('Connect Rx Events')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined, size: 64, color: context.accent),
              const SizedBox(height: 20),
              Text(
                'Supabase configuration required',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                SupabaseRuntime.configurationError ??
                    'This build has no Supabase project configured.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                'Build with SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY. '
                'Use a publishable client key only; never include a service_role '
                'key in a mobile app.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
