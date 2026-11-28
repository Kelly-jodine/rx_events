import 'package:flutter/material.dart';

import 'payments_not_enabled_screen.dart';

/// Kept for route compatibility; no payment records or transactions exist.
class PaymentDetailsScreen extends StatelessWidget {
  const PaymentDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) => const PaymentsNotEnabledScreen();
}
