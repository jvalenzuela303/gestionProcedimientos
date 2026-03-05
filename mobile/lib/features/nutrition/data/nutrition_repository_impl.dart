import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/failures.dart';
import '../../../core/network/dio_client.dart';
import '../domain/nutrition_entity.dart';

/// Repository for nutrition log data.
///
/// API-first: reads come from the remote API; there is no offline SQLite cache
/// for nutrition logs (unlike clinical records) because logs are created when
/// online and the data volume is low.
class NutritionRepositoryImpl {
  final DioClient _dioClient;

  NutritionRepositoryImpl(this._dioClient);

  /// Fetches nutrition logs for [patientId].
  ///
  /// Optional [from] and [to] are date-only filters (ISO 8601 date string,
  /// e.g. "2026-02-01").
  Future<Either<Failure, List<NutritionLogEntity>>> getNutritionLogs(
    String patientId, {
    DateTime? from,
    DateTime? to,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (from != null) {
        queryParams['from'] = from.toIso8601String().split('T')[0];
      }
      if (to != null) {
        queryParams['to'] = to.toIso8601String().split('T')[0];
      }

      final response = await _dioClient.get(
        '/patients/$patientId/nutrition',
        queryParameters: queryParams.isEmpty ? null : queryParams,
      );

      final rawData = response.data;
      final List<dynamic> rawList;
      if (rawData is List) {
        rawList = rawData;
      } else if (rawData is Map && rawData.containsKey('items')) {
        rawList = rawData['items'] as List<dynamic>;
      } else {
        rawList = [];
      }

      final list = rawList
          .map((e) =>
              NutritionLogEntity.fromJson(e as Map<String, dynamic>))
          .toList();

      return Right(list);
    } on DioException catch (e) {
      return Left(ServerFailure(
          message:
              e.message ?? 'Error al cargar registros nutricionales'));
    }
  }

  // ---------------------------------------------------------------------------
  // Meal entries (Phase 6)
  // ---------------------------------------------------------------------------

  /// Returns individual meal entries for [patientId] on [date].
  Future<Either<Failure, List<MealEntryEntity>>> getMealEntries(
    String patientId, {
    required DateTime date,
  }) async {
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(date);
      final response = await _dioClient.get(
        '/patients/$patientId/nutrition/meals',
        queryParameters: {'date': dateStr},
      );

      final rawData = response.data;
      final List<dynamic> rawList = rawData is List ? rawData : [];

      return Right(
        rawList
            .map((e) => MealEntryEntity.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    } on DioException catch (e) {
      return Left(ServerFailure(
          message: e.message ?? 'Error al cargar comidas'));
    }
  }

  /// Logs an individual food/meal entry for [patientId].
  Future<Either<Failure, MealEntryEntity>> addMealEntry(
    String patientId, {
    required String mealType,
    required String foodName,
    String? quantity,
    String? notes,
    DateTime? logDate,
  }) async {
    try {
      final response = await _dioClient.post(
        '/patients/$patientId/nutrition/meals',
        data: {
          'mealType': mealType,
          'foodName': foodName,
          if (quantity != null && quantity.isNotEmpty) 'quantity': quantity,
          if (notes != null && notes.isNotEmpty) 'notes': notes,
          if (logDate != null)
            'logDate': DateFormat('yyyy-MM-dd').format(logDate),
        },
      );

      return Right(MealEntryEntity.fromJson(
          response.data as Map<String, dynamic>));
    } on DioException catch (e) {
      return Left(ServerFailure(
          message: e.message ?? 'Error al registrar comida'));
    }
  }

  /// Creates or updates today's nutrition log for [patientId].
  Future<Either<Failure, NutritionLogEntity>> logNutrition(
    String patientId, {
    required DateTime logDate,
    required int adherencePercent,
    required int mealsLogged,
    String? observations,
  }) async {
    try {
      final response = await _dioClient.post(
        '/patients/$patientId/nutrition',
        data: {
          'logDate': logDate.toIso8601String().split('T')[0],
          'adherencePercent': adherencePercent,
          'mealsLogged': mealsLogged,
          if (observations != null && observations.isNotEmpty)
            'observations': observations,
        },
      );

      return Right(NutritionLogEntity.fromJson(
          response.data as Map<String, dynamic>));
    } on DioException catch (e) {
      return Left(ServerFailure(
          message: e.message ?? 'Error al registrar nutricion'));
    }
  }
}
