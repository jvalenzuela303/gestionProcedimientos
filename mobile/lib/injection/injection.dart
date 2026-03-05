import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:logger/logger.dart';

import '../core/database/app_database.dart';
import '../core/network/connectivity_bloc.dart';
import '../core/network/dio_client.dart';
import '../core/network/offline_sync_manager.dart';
import '../core/security/encryption_service.dart';
import '../features/auth/data/auth_repository_impl.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/clinical/data/clinical_record_repository_impl.dart';
import '../features/followup/data/followup_repository_impl.dart';
import '../features/followup/presentation/bloc/followup_bloc.dart';
import '../features/appointments/data/appointment_repository_impl.dart';
import '../features/gamification/data/gamification_repository_impl.dart';
import '../features/gamification/domain/gamification_repository.dart';
import '../features/clinical/presentation/cubit/candidacy_cubit.dart';
import '../features/gamification/presentation/cubit/gamification_cubit.dart';
import '../features/patient/data/patient_repository_impl.dart';
import '../features/photos/data/photo_repository_impl.dart';
import '../features/photos/presentation/bloc/photo_bloc.dart';
import '../features/surgery/data/surgery_repository_impl.dart';
import '../features/nutrition/data/nutrition_repository_impl.dart';
import '../features/notifications/data/notification_repository_impl.dart';
import '../features/notifications/presentation/cubit/notification_cubit.dart';
import '../features/admin/data/admin_repository_impl.dart';
import '../features/admin/presentation/cubit/admin_cubit.dart';

/// Global service locator instance.
final GetIt sl = GetIt.instance;

/// Base URL read from --dart-define at build time.
/// Usage: flutter run --dart-define=API_BASE_URL=https://your-api.com/v1
const _apiBaseUrl =
    String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8080/api/v1');

/// Registers all dependencies. Call once in [main.dart] before [runApp].
Future<void> configureDependencies() async {
  // ---------------------------------------------------------------------------
  // Singletons: infrastructure
  // ---------------------------------------------------------------------------

  sl.registerLazySingleton<Logger>(
    () => Logger(
      printer: PrettyPrinter(
        methodCount: 0,
        errorMethodCount: 5,
        lineLength: 80,
        colors: true,
        printEmojis: false,
      ),
    ),
  );

  sl.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    ),
  );

  sl.registerLazySingleton<AppDatabase>(() => AppDatabase());

  sl.registerLazySingleton<EncryptionService>(
    () => EncryptionService(
      storage: sl<FlutterSecureStorage>(),
      logger: sl<Logger>(),
    ),
  );

  sl.registerLazySingleton<DioClient>(
    () => DioClient(
      baseUrl: _apiBaseUrl,
      storage: sl<FlutterSecureStorage>(),
      logger: sl<Logger>(),
      onSessionExpired: () {
        // Notify AuthBloc — resolved at runtime to avoid circular dep
        if (sl.isRegistered<AuthBloc>()) {
          sl<AuthBloc>().add(const LogoutRequested());
        }
      },
    ),
  );

  sl.registerLazySingleton<OfflineSyncManager>(
    () => OfflineSyncManager(
      db: sl<AppDatabase>(),
      dioClient: sl<DioClient>(),
      logger: sl<Logger>(),
    ),
  );

  sl.registerLazySingleton<ConnectivityBloc>(
    () => ConnectivityBloc(
      pingUrl: '$_apiBaseUrl/health',
    ),
  );

  // ---------------------------------------------------------------------------
  // Singletons: repositories
  // ---------------------------------------------------------------------------

  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      dio: sl<DioClient>().dio,
      storage: sl<FlutterSecureStorage>(),
      logger: sl<Logger>(),
    ),
  );

  sl.registerLazySingleton<PatientRepositoryImpl>(
    () => PatientRepositoryImpl(
      db: sl<AppDatabase>(),
      dio: sl<DioClient>().dio,
      encryptionService: sl<EncryptionService>(),
      syncManager: sl<OfflineSyncManager>(),
      logger: sl<Logger>(),
    ),
  );

  sl.registerLazySingleton<ClinicalRecordRepositoryImpl>(
    () => ClinicalRecordRepositoryImpl(
      db: sl<AppDatabase>(),
      dio: sl<DioClient>().dio,
      encryptionService: sl<EncryptionService>(),
      syncManager: sl<OfflineSyncManager>(),
      logger: sl<Logger>(),
    ),
  );

  sl.registerLazySingleton<FollowupRepositoryImpl>(
    () => FollowupRepositoryImpl(
      db: sl<AppDatabase>(),
      dio: sl<DioClient>().dio,
      syncManager: sl<OfflineSyncManager>(),
      logger: sl<Logger>(),
    ),
  );

  sl.registerLazySingleton<AppointmentRepositoryImpl>(
    () => AppointmentRepositoryImpl(
      db: sl<AppDatabase>(),
      dio: sl<DioClient>().dio,
      syncManager: sl<OfflineSyncManager>(),
      logger: sl<Logger>(),
    ),
  );

  sl.registerLazySingleton<GamificationRepository>(
    () => GamificationRepositoryImpl(
      dio: sl<DioClient>().dio,
      logger: sl<Logger>(),
    ),
  );

  sl.registerLazySingleton<PhotoRepositoryImpl>(
    () => PhotoRepositoryImpl(
      db: sl<AppDatabase>(),
      encryptionService: sl<EncryptionService>(),
      dio: sl<DioClient>().dio,
      logger: sl<Logger>(),
    ),
  );

  sl.registerLazySingleton<SurgeryRepositoryImpl>(
    () => SurgeryRepositoryImpl(
      dioClient: sl<DioClient>(),
    ),
  );

  sl.registerLazySingleton<NutritionRepositoryImpl>(
    () => NutritionRepositoryImpl(sl<DioClient>()),
  );

  sl.registerLazySingleton<NotificationRepository>(
    () => NotificationRepository(client: sl<DioClient>()),
  );

  sl.registerLazySingleton<AdminRepository>(
    () => AdminRepository(client: sl<DioClient>()),
  );

  // ---------------------------------------------------------------------------
  // Singletons: BLoCs (long-lived, app-wide)
  // ---------------------------------------------------------------------------

  sl.registerLazySingleton<AuthBloc>(
    () => AuthBloc(repository: sl<AuthRepository>()),
  );

  // ---------------------------------------------------------------------------
  // Factories: BLoCs (per-screen lifecycle)
  // ---------------------------------------------------------------------------

  sl.registerFactory<FollowupBloc>(
    () => FollowupBloc(repository: sl<FollowupRepositoryImpl>()),
  );

  sl.registerFactory<CandidacyCubit>(
    () => CandidacyCubit(sl<ClinicalRecordRepositoryImpl>()),
  );

  sl.registerFactory<GamificationCubit>(
    () => GamificationCubit(repository: sl<GamificationRepository>()),
  );

  sl.registerFactory<PhotoBloc>(
    () => PhotoBloc(repository: sl<PhotoRepositoryImpl>()),
  );

  sl.registerFactory<NotificationCubit>(
    () => NotificationCubit(sl<NotificationRepository>()),
  );

  sl.registerFactory<AdminCubit>(
    () => AdminCubit(sl<AdminRepository>()),
  );
}
