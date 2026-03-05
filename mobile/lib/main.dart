import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:workmanager/workmanager.dart';

import 'core/database/app_database.dart';
import 'core/network/connectivity_bloc.dart';
import 'core/network/offline_sync_manager.dart';
import 'core/router/app_router.dart';
import 'core/security/encryption_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'injection/injection.dart';

// ---------------------------------------------------------------------------
// WorkManager background task name
// ---------------------------------------------------------------------------

const _syncTaskName = 'bariatric_sync_task';

/// WorkManager callback dispatcher — must be a top-level function.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == _syncTaskName) {
      // Re-configure dependencies for background isolate
      await configureDependencies();
      await sl<EncryptionService>().initialize();
      final result = await sl<OfflineSyncManager>().processPendingItems();
      return result.failed == 0;
    }
    return Future.value(true);
  });
}

// ---------------------------------------------------------------------------
// Entry point
// ---------------------------------------------------------------------------

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait on phones
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Configure status bar style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // 1. Initialize locale data for date formatting (es, en)
  await initializeDateFormatting('es');
  await initializeDateFormatting('en');

  // 2. Dependency injection
  await configureDependencies();

  // 3. Initialize encryption service
  final encResult = await sl<EncryptionService>().initialize();
  encResult.fold(
    (failure) => debugPrint('FATAL: Encryption init failed: ${failure.message}'),
    (_) => debugPrint('Encryption service initialized.'),
  );

  // 3. Firebase initialization (disabled for local dev — add google-services.json to enable)
  // await Firebase.initializeApp();
  // await _configureFirebaseMessaging();

  // 4. WorkManager for background sync
  await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
  await Workmanager().registerPeriodicTask(
    _syncTaskName,
    _syncTaskName,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(
      networkType: NetworkType.connected,
    ),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );

  // 5. Fire AppStarted to restore session
  sl<AuthBloc>().add(const AppStarted());

  // 6. Start watching connectivity
  sl<ConnectivityBloc>().add(const ConnectivityCheckRequested());

  runApp(const BariatricApp());
}

// ---------------------------------------------------------------------------
// FCM configuration
// ---------------------------------------------------------------------------

Future<void> _configureFirebaseMessaging() async {
  final messaging = FirebaseMessaging.instance;

  // Request permission (iOS)
  await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
    provisional: false,
  );

  // Foreground message handler
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    debugPrint(
      'FCM foreground: ${message.notification?.title} — '
      '${message.notification?.body}',
    );
    // TODO: Show local notification via flutter_local_notifications
  });

  // Background / terminated message tap handler
  FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
    debugPrint('FCM tapped: ${message.data}');
    // TODO: Deep link routing based on message.data['route']
  });

  // Get FCM token for backend registration
  final token = await messaging.getToken();
  if (token != null) {
    debugPrint('FCM Token: registered (not logged)');
    // TODO: Send token to backend via PatientRepository.updateFcmToken()
  }
}

// ---------------------------------------------------------------------------
// Root widget
// ---------------------------------------------------------------------------

class BariatricApp extends StatelessWidget {
  const BariatricApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: sl<AuthBloc>()),
        BlocProvider<ConnectivityBloc>.value(
            value: sl<ConnectivityBloc>()),
      ],
      child: _AppWithRouter(),
    );
  }
}

class _AppWithRouter extends StatefulWidget {
  @override
  State<_AppWithRouter> createState() => _AppWithRouterState();
}

class _AppWithRouterState extends State<_AppWithRouter> {
  late final _router = createAppRouter(authBloc: sl<AuthBloc>());

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Plataforma Bariatrica',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: _router,
      builder: (context, child) {
        // Apply text scale factor cap for accessibility compliance
        // without breaking medical UI layouts
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              MediaQuery.of(context)
                  .textScaler
                  .scale(1.0)
                  .clamp(0.8, 1.3),
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
