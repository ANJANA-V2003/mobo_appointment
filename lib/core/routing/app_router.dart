import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:hugeicons/styles/stroke_rounded.dart';

import 'package:mobo_appointment_project/core/routing/app_routes.dart';
import 'package:mobo_appointment_project/features/appointment_type/screens/appointment_type_detail_screen.dart';
import 'package:mobo_appointment_project/features/appointment_type/screens/appointment_types_screen.dart';
import 'package:mobo_appointment_project/features/appointment_type/screens/new_appointment_type_screen.dart';
import 'package:mobo_appointment_project/features/appointments/create_appointments/screen/new_booking_screen.dart';
import 'package:mobo_appointment_project/features/appointments/edit_appointment/screens/edit_appointment_details_screen.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_resource_model.dart';
import 'package:mobo_appointment_project/features/appointments/screens/appointment_chatter_screen.dart';
import 'package:mobo_appointment_project/features/appointments/screens/appointment_details_screen.dart';
import 'package:mobo_appointment_project/features/appointments/screens/appointment_reschedule_screen.dart';
import 'package:mobo_appointment_project/features/appointments/screens/appointment_screen.dart';
import 'package:mobo_appointment_project/features/appointments/widgets/views/appointment_calendar_view.dart';

import 'package:mobo_appointment_project/features/dashboard/dashboard_screen.dart';
import 'package:mobo_appointment_project/features/dashboard/dashboard_tab_screen.dart';
import 'package:mobo_appointment_project/features/dashboard/manager/manager_dashboard.dart';
import 'package:mobo_appointment_project/features/dashboard/staff/search_customer_screen.dart';
import 'package:mobo_appointment_project/features/dashboard/staff/staff_dashboard.dart';

import 'package:mobo_appointment_project/features/get_started/get_started_screen.dart';
import 'package:mobo_appointment_project/features/login/forgot_password/screens/reset_password_screen.dart';
import 'package:mobo_appointment_project/features/login/screens/login_screen_credentials_page.dart';
import 'package:mobo_appointment_project/features/login/screens/login_screen_server_page.dart';
import 'package:mobo_appointment_project/features/profile/screens/profile_details_screen.dart';
import 'package:mobo_appointment_project/features/profile/screens/profile_screen.dart';
import 'package:mobo_appointment_project/features/reporting%20/screens/report_details_screen.dart';
import 'package:mobo_appointment_project/features/reporting%20/screens/reporting_screen.dart';
import 'package:mobo_appointment_project/features/resources/models/resource_booking_model.dart';
import 'package:mobo_appointment_project/features/resources/models/resource_model.dart';
import 'package:mobo_appointment_project/features/resources/screens/resource_availability_screen.dart';
import 'package:mobo_appointment_project/features/resources/screens/resource_details_screen.dart';
import 'package:mobo_appointment_project/features/settings/screens/settings_screen.dart';
import 'package:mobo_appointment_project/features/splash/splash_screen.dart';
import 'package:mobo_appointment_project/features/appointments/models/appointment_booking_model.dart';

// Manager navigation items
final List<BottomNavigationBarItem> managerItems = [
  const BottomNavigationBarItem(
    icon: HugeIcon(icon: HugeIconsStrokeRounded.dashboardSquare02),
    label: 'Dashboard',
  ),
  const BottomNavigationBarItem(
    icon: HugeIcon(icon: HugeIcons.strokeRoundedMeetingRoom),
    label: 'Resources',
  ),
  const BottomNavigationBarItem(
    icon: HugeIcon(icon: HugeIconsStrokeRounded.calendarDays),
    label: 'Appointments',
  ),
  const BottomNavigationBarItem(
    icon: HugeIcon(icon: HugeIcons.strokeRoundedAnalytics01),
    label: 'Reports',
  ),
  // const BottomNavigationBarItem(
  //   icon: HugeIcon(icon: HugeIconsStrokeRounded.user02),
  //   label: 'Profile',
  // ),
];

// Staff navigation items
final List<BottomNavigationBarItem> staffItems = [
  const BottomNavigationBarItem(
    icon: HugeIcon(icon: HugeIconsStrokeRounded.dashboardSquare02),
    label: 'Dashboard',
  ),
  const BottomNavigationBarItem(
    icon: HugeIcon(icon: HugeIconsStrokeRounded.calendar04),
    label: 'Calendar',
  ),
  const BottomNavigationBarItem(
    icon: HugeIcon(icon: HugeIconsStrokeRounded.calendarDays),
    label: 'Appointments',
  ),
  const BottomNavigationBarItem(
    icon: HugeIcon(icon: HugeIconsStrokeRounded.contact01),
    label: 'Customers',
  ),
  // const BottomNavigationBarItem(
  //   icon: HugeIcon(icon: HugeIconsStrokeRounded.user02),
  //   label: 'Profile',
  // ),
];

// // Customer navigation items
// final List<BottomNavigationBarItem> customerItems = [
//   const BottomNavigationBarItem(
//     icon: HugeIcon(icon: HugeIconsStrokeRounded.home03),
//     label: 'Home',
//   ),
//   const BottomNavigationBarItem(
//     icon: HugeIcon(icon: HugeIconsStrokeRounded.appointment02),
//     label: 'Book',
//   ),
//   const BottomNavigationBarItem(
//     icon: HugeIcon(icon: HugeIconsStrokeRounded.calendarDays),
//     label: 'My Bookings',
//   ),
//   const BottomNavigationBarItem(
//     icon: HugeIcon(icon: HugeIconsStrokeRounded.user02),
//     label: 'Profile',
//   ),
// ];

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',

  routes: [
    GoRoute(
      path: '/splash',
      name: AppRoutes.splash,
      builder: (context, state) => const SplashScreen(),
    ),

    GoRoute(
      path: '/get-started',
      name: AppRoutes.getStarted,
      builder: (context, state) => const GetStartedScreen(),
    ),

    GoRoute(
      path: '/server-login',
      name: AppRoutes.serverLogin,
      builder: (context, state) => const LoginScreenServerPage(),
    ),

    GoRoute(
      path: '/credential-login',
      name: AppRoutes.credentialLogin,
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;

        return LoginScreenCredentialsPage(
          serverUrl: extra['serverUrl'] as String,
          database: extra['database'] as String,
        );
      },
    ),
    GoRoute(
      path: '/reset-password',
      name: AppRoutes.resetPassword,
      builder: (context, state) {
        final data = state.extra as Map<String, dynamic>?;

        return ResetPasswordScreen(
          serverUrl: data?['serverUrl'] ?? '',
          database: data?['database'] ?? '',
        );
      },
    ),

    GoRoute(
      path: '/profile',
      name: AppRoutes.profile,
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/profile-details',
      name: AppRoutes.profileDetails,
      builder: (context, state) => const ProfileDetailsScreen(),
    ),

    GoRoute(
      path: '/settings',
      name: AppRoutes.settings,
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/appointments',
      name: AppRoutes.appointments,
      builder: (context, state) => const AppointmentScreen(),
    ),
    GoRoute(
      path: '/new-bookings',
      name: AppRoutes.newBookings,
      builder: (context, state) => const NewBookingScreen(),
    ),

    GoRoute(
      path: '/new-appointment-type',
      name: AppRoutes.newAppointmentType,
      builder: (context, state) => const NewAppointmentTypeScreen(),
    ),

    GoRoute(
      path: '/appointment-type/details/:id',
      builder: (context, state) {
        final id = int.parse(state.pathParameters['id']!);

        return AppointmentTypeDetailScreen(appointmentTypeId: id);
      },
    ),

    GoRoute(
      path: '/customer-search',
      name: AppRoutes.search,
      builder: (context, state) => const SearchCustomerScreen(),
    ),
    // GoRoute(
    //   path: '/booking-detail',
    //   name: AppRoutes.bookingDetail,
    //   builder: (context, state) {
    //     final booking = state.extra as AppointmentBookingModel;
    //     return AppointmentDetailsScreen(booking: booking);
    //   },
    // ),
    GoRoute(
      path: '/booking-detail',
      name: AppRoutes.bookingDetail,
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;

        return AppointmentDetailsScreen(
          booking: extra['booking'] as AppointmentBookingModel,
          onStatusUpdated: extra['onStatusUpdated'] as Future<void> Function()?,
        );
      },
    ),
    GoRoute(
      path: '/edit-details',
      name: AppRoutes.editDetails,
      builder: (context, state) {
        final booking = state.extra as AppointmentBookingModel;

        return EditAppointmentDetailsScreen(booking: booking);
      },
    ),

    GoRoute(
      path: '/report-details',
      name: AppRoutes.reportDetails,
      builder: (context, state) {
        final bookings = state.extra as List<AppointmentBookingModel>;

        return ReportDetailsScreen(title: 'Report Details', bookings: bookings);
      },
    ),

    GoRoute(
      path: '/messages',
      name: AppRoutes.message,
      builder: (context, state) {
        final eventId = state.extra as int;

        return AppointmentChatterScreen(eventId: eventId);
      },
    ),

    GoRoute(
      path: '/appointment-reschedule',
      name: AppRoutes.schedule,
      builder: (context, state) => AppointmentRescheduleScreen(
        booking: state.extra as AppointmentBookingModel,
      ),
    ),

    GoRoute(
      path: '/appointment-types',
      name: AppRoutes.appointmentType,
      builder: (context, state) => const AppointmentTypesScreen(),
    ),

    // GoRoute(
    //   path: '/appointment-resources',
    //   name: AppRoutes.appointmentResource,
    //   builder: (context, state) => const ResourceAvailabilityScreen(),
    // ),
    GoRoute(
      path: '/resource-details',
      name: AppRoutes.resourceDetails,
      builder: (context, state) {
        final resource = state.extra as ResourceModel;
        return ResourceDetailScreen(resource: resource);
      },
    ),

    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return DashboardScreen(
          navigationShell: navigationShell,
          title: 'Manager',
          items: managerItems,
        );
      },

      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/manager/dashboard',
              name: AppRoutes.dashboard,
              builder: (context, state) => ManagerDashboard(),
              // const DashboardTabScreen(title: 'Manager Dashboard'),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/manager/resources',
              name: AppRoutes.appointmentResource,
              builder: (context, state) => ResourceAvailabilityScreen(),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/manager/appointments',
              builder: (context, state) => AppointmentScreen(),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/manager/report',
              name: AppRoutes.appointmentReport,
              builder: (context, state) => ReportingScreen(),
            ),
          ],
        ),

        // StatefulShellBranch(
        //   routes: [
        //     GoRoute(
        //       path: '/manager/profile',
        //       builder: (context, state) =>
        //           const DashboardTabScreen(title: 'Profile'),
        //     ),
        //   ],
        // ),
      ],
    ),

    // STAFF NAVIGATION
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return DashboardScreen(
          navigationShell: navigationShell,
          title: 'Staff',
          items: staffItems,
        );
      },

      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/staff/dashboard',
              builder: (context, state) => StaffDashboard(),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/staff/calendar',
              builder: (context, state) =>
                  const DashboardTabScreen(title: 'Calendar'),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/staff/appointments',
              builder: (context, state) =>
                  const DashboardTabScreen(title: 'Appointments'),
            ),
          ],
        ),

        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/staff/customers',
              builder: (context, state) =>
                  const DashboardTabScreen(title: 'Customers'),
            ),
          ],
        ),

        // StatefulShellBranch(
        //   routes: [
        //     GoRoute(
        //       path: '/staff/profile',
        //       builder: (context, state) =>
        //           const DashboardTabScreen(title: 'Profile'),
        //     ),
        //   ],
        // ),
      ],
    ),

    // CUSTOMER NAVIGATION
    // StatefulShellRoute.indexedStack(
    //   builder: (context, state, navigationShell) {
    //     return DashboardScreen(
    //       navigationShell: navigationShell,
    //       title: 'Customer',
    //       items: customerItems,
    //     );
    //   },
    //
    //   branches: [
    //     StatefulShellBranch(
    //       routes: [
    //         GoRoute(
    //           path: '/customer/home',
    //           builder: (context, state) =>
    //               const DashboardTabScreen(title: 'Home'),
    //         ),
    //       ],
    //     ),
    //
    //     StatefulShellBranch(
    //       routes: [
    //         GoRoute(
    //           path: '/customer/book',
    //           builder: (context, state) =>
    //               const DashboardTabScreen(title: 'Book Appointment'),
    //         ),
    //       ],
    //     ),
    //
    //     StatefulShellBranch(
    //       routes: [
    //         GoRoute(
    //           path: '/customer/bookings',
    //           builder: (context, state) =>
    //               const DashboardTabScreen(title: 'My Bookings'),
    //         ),
    //       ],
    //     ),
    //
    //     StatefulShellBranch(
    //       routes: [
    //         GoRoute(
    //           path: '/customer/profile',
    //           builder: (context, state) =>
    //               const DashboardTabScreen(title: 'Profile'),
    //         ),
    //       ],
    //     ),
    //   ],
    // ),
  ],
);
