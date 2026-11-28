import 'package:flutter/material.dart';

class PaymentsNotEnabledScreen extends StatelessWidget {
  const PaymentsNotEnabledScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Payments')),
    body: const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.payments_outlined, size: 52),
            SizedBox(height: 16),
            Text(
              'Online payments are not enabled',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'Rx Events does not collect or simulate payments. Payment processing will be added only after a provider is selected.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}
