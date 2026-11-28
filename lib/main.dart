import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:timezone/data/latest.dart' as timezone_data;

import 'core/supabase/supabase_runtime.dart';
import 'core/routes/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/auth/onboarding_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/reset_password_screen.dart';
import 'screens/organizations/organization_setup_screen.dart';
import 'screens/settings/organization_settings_screen.dart';
import 'screens/payments/payments_not_enabled_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/events/events_screen.dart';
import 'screens/events/event_details_screen.dart';
import 'screens/events/edit_event_screen.dart';
import 'screens/events/create_event_screen.dart';
import 'screens/Bookings/bookings_screen.dart';
import 'screens/Bookings/booking_details_screen.dart';
import 'screens/attendees/attendee_details.dart';
import 'screens/attendees/attendees_screen.dart';
import 'screens/calendar/calendar_screen.dart';
import 'screens/employees/employees_screen.dart';
import 'screens/employees/employee_details.dart';
import 'screens/reports/reports_screen.dart';
import 'screens/notifications/notifications_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/profile/edit_profile_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'widgets/auth_route_guard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  timezone_data.initializeTimeZones();
  await SupabaseRuntime.initialize();
  runApp(const RxEventsApp());
}

class RxEventsApp extends StatefulWidget {
  const RxEventsApp({super.key});

  @override
  State<RxEventsApp> createState() => _RxEventsAppState();
}

class _RxEventsAppState extends State<RxEventsApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    if (SupabaseRuntime.isConfigured) {
      _authSubscription = SupabaseRuntime.client.auth.onAuthStateChange.listen(
        (authState) {
          if (authState.event == AuthChangeEvent.passwordRecovery) {
            _navigatorKey.currentState?.pushNamedAndRemoveUntil(
              AppRoutes.resetPassword,
              (route) => false,
            );
          }
        },
      );
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Widget _protected(
    Widget child, {
    bool ownerOnly = false,
    bool allowNoOrganization = false,
  }) => AuthRouteGuard(
    key: ValueKey('${child.runtimeType}-$ownerOnly'),
    ownerOnly: ownerOnly,
    allowNoOrganization: allowNoOrganization,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: ThemeController.isDarkMode,
      builder: (context, isDarkMode, child) {
        return MaterialApp(
          navigatorKey: _navigatorKey,
          debugShowCheckedModeBanner: false,

          title: 'Rx Events',

          theme: AppTheme.lightTheme,

          darkTheme: AppTheme.darkTheme,

          themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,

          initialRoute: AppRoutes.splash,

          routes: {
            AppRoutes.splash: (context) => const SplashScreen(),
            AppRoutes.onboarding: (context) => const OnboardingScreen(),
            AppRoutes.login: (context) => const LoginScreen(),
            AppRoutes.register: (context) => const RegisterScreen(),
            AppRoutes.forgotPassword: (context) => const ForgotPasswordScreen(),
            AppRoutes.resetPassword: (context) => _protected(
              const ResetPasswordScreen(),
              allowNoOrganization: true,
            ),
            AppRoutes.organizationSetup: (context) => AuthRouteGuard(
              allowNoOrganization: true,
              child: const OrganizationSetupScreen(),
            ),
            AppRoutes.organizationSettings: (context) => _protected(
              const OrganizationSettingsScreen(),
              ownerOnly: true,
            ),
            AppRoutes.dashboard: (context) => _protected(const DashboardScreen()),
            AppRoutes.events: (context) => _protected(const EventsScreen()),
            AppRoutes.eventDetails: (context) => _protected(const EventDetailsScreen()),
            AppRoutes.editEvent: (context) => _protected(const EditEventScreen(), ownerOnly: true),
            AppRoutes.createEvent: (context) => _protected(const CreateEventScreen(), ownerOnly: true),
            AppRoutes.bookings: (context) => _protected(const BookingsScreen(), ownerOnly: true),
            AppRoutes.bookingDetails: (context) => _protected(const BookingDetailsScreen(), ownerOnly: true),
            AppRoutes.attendees: (context) => _protected(const AttendeesScreen(), ownerOnly: true),
            AppRoutes.attendeeDetails: (context) => _protected(const AttendeeDetailsScreen(), ownerOnly: true),
            AppRoutes.calendar: (context) => _protected(const CalendarScreen()),
            AppRoutes.employees: (context) => _protected(const EmployeesScreen(), ownerOnly: true),
            AppRoutes.employeeDetails: (context) => _protected(const EmployeeDetailsScreen(), ownerOnly: true),
            AppRoutes.payments: (context) => _protected(const PaymentsNotEnabledScreen(), ownerOnly: true),
            AppRoutes.paymentDetails: (context) => _protected(const PaymentsNotEnabledScreen(), ownerOnly: true),
            AppRoutes.reports: (context) => _protected(const ReportsScreen(), ownerOnly: true),
            AppRoutes.notifications: (context) => _protected(const NotificationsScreen()),
            AppRoutes.profile: (context) => _protected(const ProfileScreen()),
            AppRoutes.editProfile: (context) => _protected(const EditProfileScreen()),
            AppRoutes.settings: (context) => _protected(const SettingsScreen()),
          },
        );
      },
    );
  }
}
