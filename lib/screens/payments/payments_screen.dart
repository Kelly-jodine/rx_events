import 'package:flutter/material.dart';

import 'payments_not_enabled_screen.dart';

/// Kept as a compatibility route while payment processing is out of scope.
class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) => const PaymentsNotEnabledScreen();
}
