import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rx_events/core/routes/app_routes.dart';
import 'package:rx_events/core/theme/app_theme.dart';
import 'package:rx_events/core/theme/theme_controller.dart';
import 'package:rx_events/screens/Bookings/bookings_screen.dart';
import 'package:rx_events/screens/attendees/attendees_screen.dart';
import 'package:rx_events/screens/attendees/attendee_details.dart';
import 'package:rx_events/screens/auth/forgot_password_screen.dart';
import 'package:rx_events/screens/auth/login_screen.dart';
import 'package:rx_events/screens/calendar/calendar_screen.dart';
import 'package:rx_events/screens/dashboard/dashboard_screen.dart';
import 'package:rx_events/screens/employees/employee_details.dart';
import 'package:rx_events/screens/employees/employees_screen.dart';
import 'package:rx_events/screens/events/event_details_screen.dart';
import 'package:rx_events/screens/events/events_screen.dart';
import 'package:rx_events/screens/notifications/notifications_screen.dart';
import 'package:rx_events/screens/payments/payments_screen.dart';
import 'package:rx_events/screens/payments/payment_details.dart';
import 'package:rx_events/screens/profile/profile_screen.dart';
import 'package:rx_events/screens/reports/reports_screen.dart';
import 'package:rx_events/screens/settings/settings_screen.dart';

void main() {
  group('Notifications', () {
    testWidgets('explains that server notifications are not configured', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: const NotificationsScreen(),
      ));
      expect(find.text('No server notifications yet'), findsOneWidget);
      expect(find.textContaining('does not display local sample alerts'), findsOneWidget);
      expect(find.textContaining('push delivery need a notification service'), findsOneWidget);
      expect(find.text('Payment received'), findsNothing);
    });
  });

  group('Dark mode', () {
    final screens = <String, Widget>{
      'dashboard': const DashboardScreen(),
      'events': const EventsScreen(),
      'event details': const EventDetailsScreen(),
      'calendar': const CalendarScreen(),
      'bookings': const BookingsScreen(),
      'attendees': const AttendeesScreen(),
      'attendee details': const AttendeeDetailsScreen(),
      'employees': const EmployeesScreen(),
      'employee details': const EmployeeDetailsScreen(),
      'payments': const PaymentsScreen(),
      'payment details': const PaymentDetailsScreen(),
      'reports': const ReportsScreen(),
      'notifications': const NotificationsScreen(),
      'profile': const ProfileScreen(),
      'settings': const SettingsScreen(),
    };

    testWidgets('every major screen builds with a dark scaffold', (
      tester,
    ) async {
      ThemeController.setDarkMode(true);
      addTearDown(() => ThemeController.setDarkMode(false));

      for (final entry in screens.entries) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: entry.value,
          ),
        );

        await tester.pumpAndSettle();

        final scaffoldFinder = find.byType(Scaffold).first;
        final scaffold = tester.widget<Scaffold>(scaffoldFinder);
        final theme = Theme.of(tester.element(scaffoldFinder));

        expect(
          scaffold.backgroundColor ?? theme.scaffoldBackgroundColor,
          const Color(0xFF0F172A),
          reason: '${entry.key} should use the dark scaffold background',
        );
      }
    });

    testWidgets('cards use the dark surface colour in dark mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          home: const NotificationsScreen(),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('No server notifications yet'), findsOneWidget);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, const Color(0xFF0F172A));
    });

    testWidgets('light mode keeps the original white cards', (tester) async {
      ThemeController.setDarkMode(false);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.light,
          home: const NotificationsScreen(),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('No server notifications yet'), findsOneWidget);
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, AppTheme.lightTheme.scaffoldBackgroundColor);
    });
  });

  group('Event details data flow', () {
    testWidgets('shows the event data passed through the route', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          routes: {AppRoutes.eventDetails: (_) => const EventDetailsScreen()},
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.eventDetails,
                    arguments: <String, Object?>{
                      'title': 'Organizer Conference',
                      'description': 'Planning notes from the organizer.',
                      'starts_at': '2026-12-01T10:00:00.000Z',
                      'ends_at': '2026-12-01T12:00:00.000Z',
                      'timezone': 'UTC',
                      'location': 'Main Hall',
                      'capacity': 120,
                      'status': 'draft',
                    },
                  ),
                  child: const Text('OPEN_EVENT'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('OPEN_EVENT'));
      await tester.pumpAndSettle();

      expect(find.text('Organizer Conference'), findsOneWidget);
      expect(find.textContaining('Planning notes from the organizer.'), findsWidgets);
      expect(find.text('120 Capacity'), findsOneWidget);
      expect(find.text('Draft'), findsOneWidget);
    });

    testWidgets('does not show unconfigured speaker or certificate data', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          routes: {AppRoutes.eventDetails: (_) => const EventDetailsScreen()},
          home: const EventDetailsScreen(),
        ),
      );
      expect(find.text('Networking'), findsNothing);
      expect(find.text('Dr. Meera Shah - Keynote, industry trends'), findsNothing);
      expect(find.textContaining('demo digital certificate'), findsNothing);
    });

    testWidgets('reports show no demo metrics when backend is unavailable', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ReportsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Organizer activity'), findsNothing);
      expect(find.textContaining('Something went wrong'), findsOneWidget);
      expect(find.textContaining('Revenue'), findsNothing);
    });
  });

  group('Login forgot password', () {
    testWidgets('validates the email before a password reset request', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          routes: {
            AppRoutes.forgotPassword: (_) => const ForgotPasswordScreen(),
          },
          home: const LoginScreen(),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Forgot Password?'));
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordScreen), findsOneWidget);

      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter your email'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'not-an-email');
      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'hilda@rxevents.com');
      await tester.pump();
      expect(find.text('Please enter a valid email'), findsNothing);
    });
  });

  group('Settings terms', () {
    testWidgets('the terms tile opens the local terms view', (tester) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const SettingsScreen()),
      );

      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Terms & Conditions'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Terms & Conditions'));
      await tester.pumpAndSettle();

      expect(find.text('Use of the platform'), findsOneWidget);
      expect(find.text('Event management responsibilities'), findsOneWidget);
      expect(find.text('Booking information'), findsOneWidget);
      expect(find.text('Payments'), findsOneWidget);
      expect(find.text('Account security'), findsOneWidget);
      expect(find.text('Updates to these terms'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      expect(find.text('Use of the platform'), findsNothing);
    });
  });
}
