import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:logger/logger.dart';

import '../../../core/errors/failures.dart';
import '../../../core/network/dio_client.dart';
import '../domain/surgery_entity.dart';

/// Repository for surgery data — API-first, no local cache needed
/// (surgeries are doctor-managed and don't need offline write).
class SurgeryRepositoryImpl {
  final DioClient _dioClient;
  final Logger _logger;

  SurgeryRepositoryImpl({
    required DioClient dioClient,
    Logger? logger,
  })  : _dioClient = dioClient,
        _logger = logger ?? Logger();

  /// Returns all surgeries for [patientId], ordered by scheduledAt desc.
  Future<Either<Failure, List<SurgeryEntity>>> getPatientSurgeries(
      String patientId) async {
    try {
      final response =
          await _dioClient.get('/patients/$patientId/surgeries');
      final rawList = response.data;
      late final List<dynamic> list;
      if (rawList is List) {
        list = rawList;
      } else if (rawList is Map && rawList.containsKey('items')) {
        list = rawList['items'] as List<dynamic>;
      } else {
        list = [];
      }
      final surgeries =
          list.map((e) => SurgeryEntity.fromJson(e as Map<String, dynamic>)).toList();
      return Right(surgeries);
    } on DioException catch (e) {
      _logger.w('SurgeryRepo.getPatientSurgeries: ${e.message}');
      return Left(ServerFailure(
          message: e.message ?? 'Error al cargar cirugias'));
    }
  }

  /// Returns all surgeries between [from] and [to] (inclusive, YYYY-MM-DD format).
  ///
  /// Used by the doctor agenda calendar view.
  Future<Either<Failure, List<SurgeryEntity>>> getSurgeriesByDateRange(
      String from, String to) async {
    try {
      final response = await _dioClient.get(
        '/surgeries',
        queryParameters: {'from': from, 'to': to},
      );
      final rawData = response.data;
      final List<dynamic> list;
      if (rawData is List) {
        list = rawData;
      } else if (rawData is Map && rawData.containsKey('items')) {
        list = rawData['items'] as List<dynamic>;
      } else {
        list = [];
      }
      return Right(list
          .map((e) => SurgeryEntity.fromJson(e as Map<String, dynamic>))
          .toList());
    } on DioException catch (e) {
      _logger.w('SurgeryRepo.getSurgeriesByDateRange: ${e.message}');
      return Left(ServerFailure(
          message: e.message ?? 'Error al cargar agenda'));
    }
  }

  /// Schedules a new surgery. Only available to doctors.
  Future<Either<Failure, SurgeryEntity>> scheduleSurgery({
    required String patientId,
    required String doctorId,
    required DateTime scheduledAt,
    required SurgeryType type,
    String? operatingRoomId,
  }) async {
    try {
      final response = await _dioClient.post(
        '/surgeries',
        data: {
          'patientId': patientId,
          'surgeonId': doctorId,
          'scheduledAt': scheduledAt.toUtc().toIso8601String(),
          'type': type.name.toUpperCase(),
          if (operatingRoomId != null)
            'operatingRoomId': operatingRoomId,
        },
      );
      return Right(SurgeryEntity.fromJson(
          response.data as Map<String, dynamic>));
    } on DioException catch (e) {
      _logger.w('SurgeryRepo.scheduleSurgery: ${e.message}');
      return Left(ServerFailure(
          message: e.message ?? 'Error al agendar cirugia'));
    }
  }
}
