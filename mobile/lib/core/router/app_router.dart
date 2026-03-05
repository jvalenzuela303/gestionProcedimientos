import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/patient/presentation/screens/patient_dashboard_screen.dart';
import '../../features/patient/presentation/screens/patient_registration_screen.dart';
import '../../features/patient/presentation/cubit/patient_registration_cubit.dart';
import '../../features/patient/data/patient_repository_impl.dart';
import '../../features/patient/presentation/screens/patient_profile_screen.dart';
import '../../features/patient/presentation/screens/doctor_dashboard_screen.dart';
import '../../features/patient/presentation/screens/patient_list_screen.dart';
import '../../features/patient/presentation/screens/patient_detail_screen.dart';
import '../../features/clinical/presentation/screens/clinical_record_screen.dart';
import '../../features/followup/presentation/bloc/followup_bloc.dart';
import '../../features/followup/presentation/screens/followup_dashboard_screen.dart';
import '../../features/gamification/presentation/cubit/gamification_cubit.dart';
import '../../features/photos/presentation/bloc/photo_bloc.dart';
import '../../features/followup/presentation/screens/milestone_detail_screen.dart';
import '../../injection/injection.dart';
import '../../features/appointments/presentation/screens/appointments_screen.dart';

// Phase 3 imports
import '../../features/photos/presentation/screens/photo_timeline_screen.dart';
import '../../features/photos/presentation/screens/photo_capture_screen.dart';
import '../../features/gamification/presentation/screens/gamification_dashboard_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/notifications/presentation/cubit/notification_cubit.dart';
import '../../features/clinical/presentation/screens/preop_checklist_screen.dart';
import '../../features/clinical/presentation/screens/doctor_preop_workup_screen.dart';
import '../../features/clinical/presentation/cubit/candidacy_cubit.dart';

// Phase 2 import (candidacy screen)
import '../../features/clinical/presentation/screens/candidacy_evaluation_screen.dart';

// Phase 7: Clinical AI screens
import '../../features/clinical/presentation/screens/clinical_summary_screen.dart';
import '../../features/clinical/presentation/screens/dropout_risk_screen.dart';
import '../../features/clinical/presentation/cubit/clinical_summary_cubit.dart';
import '../../features/clinical/presentation/cubit/dropout_risk_cubit.dart';
import '../../features/clinical/data/clinical_record_repository_impl.dart';

// Phase 4 imports
import '../../features/patient/presentation/screens/adherence_prediction_screen.dart';
import '../../features/patient/presentation/screens/doctor_analytics_screen.dart';
import '../../core/fhir/fhir_export_screen.dart';

// Phase 5 imports — Surgery & Nutrition
import '../../features/surgery/data/surgery_repository_impl.dart';
import '../../features/surgery/presentation/cubit/surgery_cubit.dart';
import '../../features/surgery/presentation/screens/surgery_info_screen.dart';
import '../../features/surgery/presentation/screens/surgery_schedule_screen.dart';
import '../../features/surgery/presentation/screens/doctor_agenda_screen.dart';
import '../../features/nutrition/data/nutrition_repository_impl.dart';
import '../../features/nutrition/presentation/cubit/nutrition_cubit.dart';
import '../../features/nutrition/presentation/screens/nutrition_tracking_screen.dart';

// Admin imports
import '../../features/admin/presentation/cubit/admin_cubit.dart';
import '../../features/admin/presentation/screens/admin_dashboard_screen.dart';
import '../../features/admin/presentation/screens/admin_doctor_list_screen.dart';
import '../../features/admin/presentation/screens/admin_new_doctor_screen.dart';
import '../../features/admin/presentation/screens/admin_center_config_screen.dart';

// ---------------------------------------------------------------------------
// Route name constants
// ---------------------------------------------------------------------------

class AppRoutes {
  AppRoutes._();

  static const login = '/login';
  static const register = '/register';

  // Patient shell
  static const patientDashboard = '/patient/dashboard';
  static const patientProfile = '/patient/profile';
  static const patientRegistration = '/patient/registration';
  static const patientFollowup = '/patient/followup';
  static const patientMilestone = '/patient/followup/milestone/:milestoneId';
  static const patientAppointments = '/patient/appointments';

  // Phase 2: Patient
  static const patientCandidacy = '/patient/candidacy';

  // Phase 3: Patient
  static const patientPhotos = '/patient/photos';
  static const patientPhotosCapture = '/patient/photos/capture';
  static const patientGamification = '/patient/gamification';
  static const patientNotifications = '/patient/notifications';
  static const patientPreOpChecklist = '/patient/pre-op-checklist';

  // Phase 3: Doctor
  static const doctorPatientPreOpWorkup =
      '/doctor/patients/:patientId/pre-op-workup';

  // Phase 4: Patient
  static const patientAdherence = '/patient/adherence';
  static const patientFhirExport = '/patient/fhir-export';

  // Phase 5: Surgery & Nutrition
  static const patientSurgery = '/patient/surgery';
  static const patientNutrition = '/patient/nutrition';
  static const doctorSurgerySchedule = '/doctor/surgery/schedule';

  // Doctor shell
  static const doctorDashboard = '/doctor/dashboard';
  static const doctorPatients = '/doctor/patients';
  static const doctorPatientDetail = '/doctor/patients/:patientId';
  static const doctorPatientClinical = '/doctor/patients/:patientId/clinical';
  static const doctorSchedule = '/doctor/schedule';
  static const doctorAgenda = '/doctor/agenda';

  // Phase 4: Doctor
  static const doctorAnalytics = '/doctor/analytics';

  // Phase 7: AI clinical tools (doctor only)
  static const doctorPatientClinicalSummary =
      '/doctor/patients/:patientId/clinical-summary';
  static const doctorPatientDropoutRisk =
      '/doctor/patients/:patientId/dropout-risk';

  // Doctor patient registration (full-screen, outside shell)
  static const doctorNewPatient = '/doctor/patients/new';

  // Admin shell
  static const adminDashboard = '/admin/dashboard';
  static const adminDoctors = '/admin/doctors';
  static const adminCenterConfig = '/admin/centers/config';

  // Admin full-screen (outside shell)
  static const adminNewDoctor = '/admin/doctors/new';
}

// ---------------------------------------------------------------------------
// Router factory
// ---------------------------------------------------------------------------

/// Builds the application [GoRouter] with role-based [ShellRoute]s.
///
/// Guards:
/// - Unauthenticated users are redirected to [AppRoutes.login].
/// - Patients cannot access doctor/admin routes and vice versa.
/// - Doctors cannot access patient/admin routes.
/// - Non-admin users cannot access /admin routes.
GoRouter createAppRouter({required AuthBloc authBloc}) {
  return GoRouter(
    initialLocation: AppRoutes.login,
    debugLogDiagnostics: true,
    refreshListenable: _AuthChangeNotifier(authBloc),
    redirect: (BuildContext context, GoRouterState state) {
      final authState = authBloc.state;
      final isLoginOrRegister = state.matchedLocation == AppRoutes.login ||
          state.matchedLocation == AppRoutes.register;

      if (authState is AuthInitial || authState is AuthLoading) {
        return null; // Let splash handle it
      }

      if (authState is Unauthenticated) {
        return isLoginOrRegister ? null : AppRoutes.login;
      }

      if (authState is Authenticated) {
        if (isLoginOrRegister) {
          // Redirect to correct home based on role
          final role = authState.user.role;
          if (role == 'admin') return AppRoutes.adminDashboard;
          if (role == 'doctor') return AppRoutes.doctorDashboard;
          return AppRoutes.patientDashboard;
        }

        // Enforce role-based route protection
        final loc = state.matchedLocation;
        final role = authState.user.role;

        if (role == 'patient') {
          if (loc.startsWith('/doctor') || loc.startsWith('/admin')) {
            return AppRoutes.patientDashboard;
          }
        }

        if (role == 'doctor') {
          if (loc.startsWith('/patient') || loc.startsWith('/admin')) {
            return AppRoutes.doctorDashboard;
          }
        }

        if (role != 'admin' && loc.startsWith('/admin')) {
          return role == 'doctor'
              ? AppRoutes.doctorDashboard
              : AppRoutes.patientDashboard;
        }
      }

      return null;
    },
    routes: [
      // -----------------------------------------------------------------------
      // Auth routes (no shell)
      // -----------------------------------------------------------------------
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // -----------------------------------------------------------------------
      // Full-screen routes (no shell — no NavigationBar overlay)
      // These routes must NOT be nested inside ShellRoute to avoid
      // double-Scaffold and the resulting soft-keyboard suppression on Android.
      // -----------------------------------------------------------------------
      GoRoute(
        path: AppRoutes.patientPhotosCapture,
        name: 'patient-photos-capture',
        builder: (context, state) {
          final patientId = state.extra as String? ?? '';
          return BlocProvider<PhotoBloc>(
            create: (_) => sl<PhotoBloc>(),
            child: PhotoCaptureScreen(patientId: patientId),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.patientRegistration,
        name: 'patient-registration',
        builder: (context, state) {
          final authState = authBloc.state;
          final userId =
              authState is Authenticated ? authState.user.id : '';
          return BlocProvider<PatientRegistrationCubit>(
            create: (_) => PatientRegistrationCubit(
              repository: sl<PatientRepositoryImpl>(),
              userId: userId,
            ),
            child: const PatientRegistrationScreen(),
          );
        },
      ),

      // Doctor registers a new patient — full-screen, outside shell.
      GoRoute(
        path: AppRoutes.doctorNewPatient,
        name: 'doctor-new-patient',
        builder: (context, state) {
          final authState = authBloc.state;
          final userId =
              authState is Authenticated ? authState.user.id : '';
          return BlocProvider<PatientRegistrationCubit>(
            create: (_) => PatientRegistrationCubit(
              repository: sl<PatientRepositoryImpl>(),
              userId: userId,
            ),
            child: PatientRegistrationScreen(
              onComplete: () => context.go(AppRoutes.doctorPatients),
            ),
          );
        },
      ),

      // Admin new doctor — full-screen form, outside the admin shell.
      GoRoute(
        path: AppRoutes.adminNewDoctor,
        name: 'admin-new-doctor',
        builder: (context, state) => BlocProvider<AdminCubit>(
          create: (_) => sl<AdminCubit>(),
          child: const AdminNewDoctorScreen(),
        ),
      ),

      // -----------------------------------------------------------------------
      // Patient shell
      // -----------------------------------------------------------------------
      ShellRoute(
        builder: (context, state, child) => PatientShell(
          location: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: AppRoutes.patientDashboard,
            name: 'patient-dashboard',
            builder: (context, state) => const PatientDashboardScreen(),
          ),
          GoRoute(
            path: AppRoutes.patientProfile,
            name: 'patient-profile',
            builder: (context, state) => const PatientProfileScreen(),
          ),
          GoRoute(
            path: AppRoutes.patientFollowup,
            name: 'patient-followup',
            builder: (context, state) => BlocProvider<FollowupBloc>(
              create: (_) => sl<FollowupBloc>(),
              child: const FollowupDashboardScreen(),
            ),
          ),
          GoRoute(
            path: '/patient/followup/milestone/:milestoneId',
            name: 'patient-milestone',
            builder: (context, state) => BlocProvider<FollowupBloc>(
              create: (_) => sl<FollowupBloc>(),
              child: MilestoneDetailScreen(
                milestoneId: state.pathParameters['milestoneId']!,
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.patientAppointments,
            name: 'patient-appointments',
            builder: (context, state) => const AppointmentsScreen(),
          ),

          // ── Phase 2: Candidacy evaluation ──────────────────────────────────
          GoRoute(
            path: AppRoutes.patientCandidacy,
            name: 'patient-candidacy',
            builder: (context, state) {
              final patientId = state.extra as String? ?? '';
              return BlocProvider<CandidacyCubit>(
                create: (_) => sl<CandidacyCubit>(),
                child: CandidacyEvaluationScreen(patientId: patientId),
              );
            },
          ),

          // ── Phase 3: Photos ────────────────────────────────────────────────
          GoRoute(
            path: AppRoutes.patientPhotos,
            name: 'patient-photos',
            builder: (context, state) {
              final patientId = state.extra as String? ?? '';
              return BlocProvider<PhotoBloc>(
                create: (_) => sl<PhotoBloc>(),
                child: PhotoTimelineScreen(patientId: patientId),
              );
            },
          ),

          // ── Phase 3: Gamification ──────────────────────────────────────────
          GoRoute(
            path: AppRoutes.patientGamification,
            name: 'patient-gamification',
            builder: (context, state) {
              final patientId = state.extra as String? ?? '';
              return BlocProvider<GamificationCubit>(
                create: (_) => sl<GamificationCubit>(),
                child: GamificationDashboardScreen(patientId: patientId),
              );
            },
          ),

          // ── Phase 3: Notifications ─────────────────────────────────────────
          GoRoute(
            path: AppRoutes.patientNotifications,
            name: 'patient-notifications',
            builder: (context, state) => BlocProvider<NotificationCubit>(
              create: (_) => sl<NotificationCubit>(),
              child: const NotificationsScreen(),
            ),
          ),

          // ── Phase 3: Pre-op checklist (patient) ────────────────────────────
          GoRoute(
            path: AppRoutes.patientPreOpChecklist,
            name: 'patient-preop-checklist',
            builder: (context, state) {
              final patientId = state.extra as String? ?? '';
              return BlocProvider<CandidacyCubit>(
                create: (_) => sl<CandidacyCubit>(),
                child: PreopChecklistScreen(patientId: patientId),
              );
            },
          ),

          // ── Phase 4: Adherence prediction ─────────────────────────────────
          GoRoute(
            path: AppRoutes.patientAdherence,
            name: 'patient-adherence',
            builder: (context, state) {
              final patientId = state.extra as String? ?? '';
              return AdherencePredictionScreen(patientId: patientId);
            },
          ),

          // ── Phase 4: FHIR export ───────────────────────────────────────────
          GoRoute(
            path: AppRoutes.patientFhirExport,
            name: 'patient-fhir-export',
            builder: (context, state) {
              final patientId = state.extra as String? ?? '';
              return FhirExportScreen(patientId: patientId);
            },
          ),

          // ── Phase 5: Surgery info (patient) ───────────────────────────────
          GoRoute(
            path: AppRoutes.patientSurgery,
            name: 'patient-surgery',
            builder: (context, state) {
              final patientId = state.extra as String? ?? '';
              return BlocProvider<SurgeryCubit>(
                create: (_) => SurgeryCubit(sl<SurgeryRepositoryImpl>()),
                child: SurgeryInfoScreen(patientId: patientId),
              );
            },
          ),

          // ── Phase 5: Nutrition tracking (patient) ─────────────────────────
          GoRoute(
            path: AppRoutes.patientNutrition,
            name: 'patient-nutrition',
            builder: (context, state) {
              final patientId = state.extra as String? ?? '';
              return BlocProvider<NutritionCubit>(
                create: (_) => NutritionCubit(sl<NutritionRepositoryImpl>()),
                child: NutritionTrackingScreen(patientId: patientId),
              );
            },
          ),
        ],
      ),

      // -----------------------------------------------------------------------
      // Doctor shell
      // -----------------------------------------------------------------------
      ShellRoute(
        builder: (context, state, child) => DoctorShell(
          location: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: AppRoutes.doctorDashboard,
            name: 'doctor-dashboard',
            builder: (context, state) => const DoctorDashboardScreen(),
          ),
          GoRoute(
            path: AppRoutes.doctorPatients,
            name: 'doctor-patients',
            builder: (context, state) => const PatientListScreen(),
          ),
          GoRoute(
            path: '/doctor/patients/:patientId',
            name: 'doctor-patient-detail',
            builder: (context, state) => PatientDetailScreen(
              patientId: state.pathParameters['patientId']!,
            ),
          ),
          GoRoute(
            path: '/doctor/patients/:patientId/clinical',
            name: 'doctor-patient-clinical',
            builder: (context, state) => ClinicalRecordScreen(
              patientId: state.pathParameters['patientId']!,
            ),
          ),

          // ── Phase 3: Pre-op workup (doctor) ───────────────────────────────
          GoRoute(
            path: '/doctor/patients/:patientId/pre-op-workup',
            name: 'doctor-preop-workup',
            builder: (context, state) {
              final patientId = state.pathParameters['patientId']!;
              return BlocProvider<CandidacyCubit>(
                create: (_) => sl<CandidacyCubit>(),
                child: DoctorPreOpWorkupScreen(patientId: patientId),
              );
            },
          ),

          GoRoute(
            path: AppRoutes.doctorSchedule,
            name: 'doctor-schedule',
            builder: (context, state) => const AppointmentsScreen(),
          ),

          // ── Doctor Agenda (surgical calendar) ─────────────────────────────
          GoRoute(
            path: AppRoutes.doctorAgenda,
            name: 'doctor-agenda',
            builder: (context, state) => BlocProvider<SurgeryCubit>(
              create: (_) => SurgeryCubit(sl<SurgeryRepositoryImpl>()),
              child: const DoctorAgendaScreen(),
            ),
          ),

          // ── Phase 4: Doctor analytics ──────────────────────────────────────
          GoRoute(
            path: AppRoutes.doctorAnalytics,
            name: 'doctor-analytics',
            builder: (context, state) => const DoctorAnalyticsScreen(),
          ),

          // ── Phase 5: Doctor schedules surgery for a patient ────────────────
          GoRoute(
            path: AppRoutes.doctorSurgerySchedule,
            name: 'doctor-surgery-schedule',
            builder: (context, state) {
              final patientId = state.extra as String? ?? '';
              return BlocProvider<SurgeryCubit>(
                create: (_) => SurgeryCubit(sl<SurgeryRepositoryImpl>()),
                child: SurgeryScheduleScreen(patientId: patientId),
              );
            },
          ),

          // ── Phase 7: AI Clinical Summary (doctor) ──────────────────────────
          GoRoute(
            path: '/doctor/patients/:patientId/clinical-summary',
            name: 'doctor-clinical-summary',
            builder: (context, state) {
              final patientId = state.pathParameters['patientId']!;
              return BlocProvider<ClinicalSummaryCubit>(
                create: (_) =>
                    ClinicalSummaryCubit(sl<ClinicalRecordRepositoryImpl>()),
                child: ClinicalSummaryScreen(patientId: patientId),
              );
            },
          ),

          // ── Phase 7: Dropout Risk prediction (doctor) ─────────────────────
          GoRoute(
            path: '/doctor/patients/:patientId/dropout-risk',
            name: 'doctor-dropout-risk',
            builder: (context, state) {
              final patientId = state.pathParameters['patientId']!;
              return BlocProvider<DropoutRiskCubit>(
                create: (_) =>
                    DropoutRiskCubit(sl<ClinicalRecordRepositoryImpl>()),
                child: DropoutRiskScreen(patientId: patientId),
              );
            },
          ),
        ],
      ),

      // -----------------------------------------------------------------------
      // Admin shell
      // -----------------------------------------------------------------------
      ShellRoute(
        builder: (context, state, child) => AdminShell(
          location: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: AppRoutes.adminDashboard,
            name: 'admin-dashboard',
            builder: (context, state) => BlocProvider<AdminCubit>(
              create: (_) => sl<AdminCubit>(),
              child: const AdminDashboardScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.adminDoctors,
            name: 'admin-doctors',
            builder: (context, state) => BlocProvider<AdminCubit>(
              create: (_) => sl<AdminCubit>(),
              child: const AdminDoctorListScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.adminCenterConfig,
            name: 'admin-center-config',
            builder: (context, state) => BlocProvider<AdminCubit>(
              create: (_) => sl<AdminCubit>(),
              child: const AdminCenterConfigScreen(),
            ),
          ),
        ],
      ),
    ],
  );
}

// ---------------------------------------------------------------------------
// Shell scaffolds with bottom navigation
// ---------------------------------------------------------------------------

class PatientShell extends StatelessWidget {
  final String location;
  final Widget child;

  const PatientShell({super.key, required this.location, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // false: las pantallas hijas tienen su propio Scaffold que gestiona
      // el resize cuando aparece el teclado. Si el shell también lo gestiona
      // (double-Scaffold) Android suprime el IME en API 30+.
      resizeToAvoidBottomInset: false,
      body: child,
      bottomNavigationBar: _PatientBottomNav(location: location),
    );
  }
}

class _PatientBottomNav extends StatelessWidget {
  final String location;
  const _PatientBottomNav({required this.location});

  @override
  Widget build(BuildContext context) {
    int selectedIndex = 0;
    if (location.startsWith('/patient/followup')) selectedIndex = 1;
    if (location.startsWith('/patient/appointments')) selectedIndex = 2;
    if (location.startsWith('/patient/gamification')) selectedIndex = 3;
    if (location.startsWith('/patient/profile')) selectedIndex = 4;

    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) {
        switch (index) {
          case 0:
            context.go(AppRoutes.patientDashboard);
          case 1:
            context.go(AppRoutes.patientFollowup);
          case 2:
            context.go(AppRoutes.patientAppointments);
          case 3:
            context.go(AppRoutes.patientGamification);
          case 4:
            context.go(AppRoutes.patientProfile);
        }
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Inicio',
        ),
        NavigationDestination(
          icon: Icon(Icons.timeline_outlined),
          selectedIcon: Icon(Icons.timeline),
          label: 'Seguimiento',
        ),
        NavigationDestination(
          icon: Icon(Icons.calendar_month_outlined),
          selectedIcon: Icon(Icons.calendar_month),
          label: 'Citas',
        ),
        NavigationDestination(
          icon: Icon(Icons.emoji_events_outlined),
          selectedIcon: Icon(Icons.emoji_events),
          label: 'Logros',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outlined),
          selectedIcon: Icon(Icons.person),
          label: 'Perfil',
        ),
      ],
    );
  }
}

class DoctorShell extends StatelessWidget {
  final String location;
  final Widget child;

  const DoctorShell({super.key, required this.location, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // false: ver comentario en PatientShell — evita double-Scaffold
      // suprimiendo el teclado virtual en pantallas hijas con TextFields.
      resizeToAvoidBottomInset: false,
      body: child,
      bottomNavigationBar: _DoctorBottomNav(location: location),
    );
  }
}

class _DoctorBottomNav extends StatelessWidget {
  final String location;
  const _DoctorBottomNav({required this.location});

  @override
  Widget build(BuildContext context) {
    int selectedIndex = 0;
    if (location.startsWith('/doctor/patients')) selectedIndex = 1;
    if (location.startsWith('/doctor/agenda')) selectedIndex = 2;
    if (location.startsWith('/doctor/analytics')) selectedIndex = 3;

    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) {
        switch (index) {
          case 0:
            context.go(AppRoutes.doctorDashboard);
          case 1:
            context.go(AppRoutes.doctorPatients);
          case 2:
            context.go(AppRoutes.doctorAgenda);
          case 3:
            context.go(AppRoutes.doctorAnalytics);
        }
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard),
          label: 'Dashboard',
        ),
        NavigationDestination(
          icon: Icon(Icons.people_outlined),
          selectedIcon: Icon(Icons.people),
          label: 'Pacientes',
        ),
        NavigationDestination(
          icon: Icon(Icons.calendar_month_outlined),
          selectedIcon: Icon(Icons.calendar_month),
          label: 'Agenda',
        ),
        NavigationDestination(
          icon: Icon(Icons.bar_chart_outlined),
          selectedIcon: Icon(Icons.bar_chart),
          label: 'Analitica',
        ),
      ],
    );
  }
}

/// Admin shell — wraps admin screens with a bottom navigation bar.
class AdminShell extends StatelessWidget {
  final String location;
  final Widget child;

  const AdminShell({
    super.key,
    required this.location,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: child,
      bottomNavigationBar: _AdminBottomNav(location: location),
    );
  }
}

class _AdminBottomNav extends StatelessWidget {
  final String location;
  const _AdminBottomNav({required this.location});

  @override
  Widget build(BuildContext context) {
    int selectedIndex = 0;
    if (location.startsWith('/admin/doctors')) selectedIndex = 1;
    if (location.startsWith('/admin/centers')) selectedIndex = 2;

    return NavigationBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) {
        switch (index) {
          case 0:
            context.go(AppRoutes.adminDashboard);
          case 1:
            context.go(AppRoutes.adminDoctors);
          case 2:
            context.go(AppRoutes.adminCenterConfig);
        }
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.admin_panel_settings_outlined),
          selectedIcon: Icon(Icons.admin_panel_settings),
          label: 'Panel',
        ),
        NavigationDestination(
          icon: Icon(Icons.people_outline),
          selectedIcon: Icon(Icons.people),
          label: 'Medicos',
        ),
        NavigationDestination(
          icon: Icon(Icons.local_hospital_outlined),
          selectedIcon: Icon(Icons.local_hospital),
          label: 'Centros',
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// GoRouter change notifier bridge for AuthBloc
// ---------------------------------------------------------------------------

class _AuthChangeNotifier extends ChangeNotifier {
  _AuthChangeNotifier(AuthBloc authBloc) {
    authBloc.stream.listen((_) => notifyListeners());
  }
}
