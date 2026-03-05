import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../core/errors/failures.dart';
import '../../../core/network/dio_client.dart';
import '../domain/clinical_center_entity.dart';
import '../domain/doctor_entity.dart';

/// Repository for admin-level data: doctor management and center configuration.
///
/// All methods require the authenticated user to have the ADMIN role — the
/// backend enforces this at the API security layer.
class AdminRepository {
  final DioClient _client;

  AdminRepository({required DioClient client}) : _client = client;

  // ---------------------------------------------------------------------------
  // Doctor operations
  // ---------------------------------------------------------------------------

  /// Returns all doctor profiles visible to the admin's tenant.
  Future<Either<Failure, List<DoctorEntity>>> getDoctors() async {
    try {
      final response = await _client.get('/admin/doctors');
      final rawList = response.data;
      final list = rawList is List
          ? rawList
          : (rawList as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
      return Right(list
          .map((e) => DoctorEntity.fromJson(e as Map<String, dynamic>))
          .toList());
    } on DioException catch (e) {
      return Left(ServerFailure(
          message: e.message ?? 'Error al cargar medicos'));
    }
  }

  /// Creates a new doctor account.
  Future<Either<Failure, DoctorEntity>> createDoctor({
    required String email,
    required String password,
    String? displayName,
    String? specialty,
    String? initialCenterId,
  }) async {
    try {
      final response = await _client.post(
        '/admin/doctors',
        data: {
          'email': email,
          'password': password,
          if (displayName != null) 'displayName': displayName,
          if (specialty != null) 'specialty': specialty,
          if (initialCenterId != null) 'initialCenterId': initialCenterId,
        },
      );
      return Right(
          DoctorEntity.fromJson(response.data as Map<String, dynamic>));
    } on DioException catch (e) {
      return Left(ServerFailure(
          message: e.message ?? 'Error al crear medico'));
    }
  }

  /// Assigns an existing doctor to an additional clinical center.
  Future<Either<Failure, void>> assignDoctorToCenter(
    String doctorId,
    String centerId,
    String effectiveFrom, {
    String? effectiveTo,
  }) async {
    try {
      await _client.post(
        '/admin/doctors/$doctorId/centers',
        data: {
          'centerId': centerId,
          'effectiveFrom': effectiveFrom,
          if (effectiveTo != null) 'effectiveTo': effectiveTo,
        },
      );
      return const Right(null);
    } on DioException catch (e) {
      return Left(ServerFailure(
          message: e.message ?? 'Error al asignar centro'));
    }
  }

  /// Removes a doctor's association with a clinical center.
  Future<Either<Failure, void>> revokeDoctorFromCenter(
      String doctorId, String centerId) async {
    try {
      await _client.delete('/admin/doctors/$doctorId/centers/$centerId');
      return const Right(null);
    } on DioException catch (e) {
      return Left(ServerFailure(
          message: e.message ?? 'Error al revocar centro'));
    }
  }

  // ---------------------------------------------------------------------------
  // Center operations
  // ---------------------------------------------------------------------------

  /// Returns all clinical centers registered in the tenant.
  Future<Either<Failure, List<ClinicalCenterEntity>>> getCenters() async {
    try {
      final response = await _client.get('/admin/centers');
      final rawList = response.data;
      final list = rawList is List
          ? rawList
          : (rawList as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
      return Right(list
          .map((e) =>
              ClinicalCenterEntity.fromJson(e as Map<String, dynamic>))
          .toList());
    } on DioException catch (e) {
      return Left(ServerFailure(
          message: e.message ?? 'Error al cargar centros'));
    }
  }

  /// Updates the operational configuration for [centerId].
  Future<Either<Failure, ClinicalCenterEntity>> updateCenterConfig(
    String centerId, {
    int? maxDailySurgeries,
    String? timeZone,
  }) async {
    try {
      final response = await _client.put(
        '/admin/centers/$centerId/config',
        data: {
          if (maxDailySurgeries != null)
            'maxDailySurgeries': maxDailySurgeries,
          if (timeZone != null) 'timeZone': timeZone,
        },
      );
      return Right(ClinicalCenterEntity.fromJson(
          response.data as Map<String, dynamic>));
    } on DioException catch (e) {
      return Left(ServerFailure(
          message: e.message ?? 'Error al actualizar configuracion'));
    }
  }
}
