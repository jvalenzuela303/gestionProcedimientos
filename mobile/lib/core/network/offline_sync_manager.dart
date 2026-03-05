import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:logger/logger.dart';

import '../database/app_database.dart';
import 'dio_client.dart';

/// Maximum number of retry attempts before a sync item is marked [SyncStatus.deadLetter].
const _kMaxRetries = 5;

/// Base delay in seconds for exponential backoff: delay = 2^retryCount seconds,
/// capped at [_kMaxBackoffSeconds].
const _kMaxBackoffSeconds = 3600; // 1 hour

/// Processes the offline [SyncQueueTable] when connectivity is available.
///
/// Call [processPendingItems] from:
/// - The ConnectivityBloc when transitioning to [ConnectivityOnline].
/// - The WorkManager background task registered in main.dart.
///
/// Backoff strategy: 2^retryCount seconds, max 3600s.
/// After [_kMaxRetries] attempts, status is set to [SyncStatus.deadLetter].
class OfflineSyncManager {
  final AppDatabase _db;
  final DioClient _dioClient;
  final Logger _logger;

  /// Stream controller used to broadcast sync progress to the UI.
  int _syncedCount = 0;
  int _failedCount = 0;

  OfflineSyncManager({
    required AppDatabase db,
    required DioClient dioClient,
    Logger? logger,
  })  : _db = db,
        _dioClient = dioClient,
        _logger = logger ?? Logger();

  int get syncedCount => _syncedCount;
  int get failedCount => _failedCount;

  /// Processes all pending sync queue items.
  ///
  /// Returns a [SyncResult] with counts of synced and failed items.
  Future<SyncResult> processPendingItems() async {
    _syncedCount = 0;
    _failedCount = 0;

    final items = await _db.getPendingSyncItems();
    _logger.i('OfflineSyncManager: ${items.length} items to sync.');

    for (final item in items) {
      await _processItem(item);
    }

    // Clean up successfully synced items
    if (_syncedCount > 0) {
      await _db.deleteSyncedItems();
    }

    _logger.i(
      'OfflineSyncManager: sync complete. '
      'Synced: $_syncedCount, Failed: $_failedCount',
    );
    return SyncResult(synced: _syncedCount, failed: _failedCount);
  }

  Future<void> _processItem(SyncQueueTableData item) async {
    // Mark as syncing
    await _db.updateSyncQueueItem(item.toCompanion(true).copyWith(
          status: Value(SyncStatus.syncing),
        ));

    try {
      final payload = jsonDecode(item.payloadJson) as Map<String, dynamic>;
      final endpoint = _resolveEndpoint(item.entityType, item.entityId, item.operation);

      Response response;
      switch (item.operation) {
        case SyncOperation.create:
          response = await _dioClient.post(endpoint, data: payload);
        case SyncOperation.update:
          response = await _dioClient.put(endpoint, data: payload);
        case SyncOperation.delete:
          response = await _dioClient.delete(endpoint);
      }

      if (response.statusCode != null &&
          response.statusCode! >= 200 &&
          response.statusCode! < 300) {
        // Success: mark synced
        await _db.updateSyncQueueItem(item.toCompanion(true).copyWith(
              status: Value(SyncStatus.synced),
              processedAt: Value(DateTime.now()),
            ));
        _syncedCount++;
        _logger.d(
          'OfflineSyncManager: synced ${item.entityType}#${item.entityId}',
        );
      } else if (response.statusCode == 409) {
        // Conflict
        await _handleConflict(item, response);
      } else {
        await _handleFailure(item, 'HTTP ${response.statusCode}');
      }
    } on DioException catch (e) {
      await _handleFailure(item, e.message ?? 'Network error');
    } catch (e) {
      await _handleFailure(item, e.toString());
    }
  }

  Future<void> _handleConflict(
      SyncQueueTableData item, Response response) async {
    _logger.w(
      'OfflineSyncManager: conflict on ${item.entityType}#${item.entityId}',
    );
    await _db.updateSyncQueueItem(item.toCompanion(true).copyWith(
          status: Value(SyncStatus.conflict),
          errorMessage: Value(
              'Conflicto detectado: ${jsonEncode(response.data)}'),
          processedAt: Value(DateTime.now()),
        ));
    _failedCount++;
  }

  Future<void> _handleFailure(SyncQueueTableData item, String error) async {
    final newRetryCount = item.retryCount + 1;

    if (newRetryCount >= _kMaxRetries) {
      _logger.e(
        'OfflineSyncManager: dead letter ${item.entityType}#${item.entityId} '
        'after $newRetryCount attempts.',
      );
      await _db.updateSyncQueueItem(item.toCompanion(true).copyWith(
            status: Value(SyncStatus.deadLetter),
            retryCount: Value(newRetryCount),
            errorMessage: Value(error),
            processedAt: Value(DateTime.now()),
          ));
    } else {
      final backoffSeconds = _computeBackoff(newRetryCount);
      final nextRetry = DateTime.now().add(Duration(seconds: backoffSeconds));
      _logger.w(
        'OfflineSyncManager: retry $newRetryCount for '
        '${item.entityType}#${item.entityId} in ${backoffSeconds}s. Error: $error',
      );
      await _db.updateSyncQueueItem(item.toCompanion(true).copyWith(
            status: Value(SyncStatus.pending),
            retryCount: Value(newRetryCount),
            nextRetryAt: Value(nextRetry),
            errorMessage: Value(error),
          ));
    }
    _failedCount++;
  }

  /// Exponential backoff: 2^retryCount seconds, capped at [_kMaxBackoffSeconds].
  int _computeBackoff(int retryCount) {
    final delay = (1 << retryCount); // 2^retryCount
    return delay.clamp(1, _kMaxBackoffSeconds);
  }

  /// Maps entity type + operation to the correct REST endpoint.
  String _resolveEndpoint(
      String entityType, String entityId, SyncOperation operation) {
    switch (entityType) {
      case 'patient':
        return operation == SyncOperation.create
            ? '/patients'
            : '/patients/$entityId';
      case 'clinical_record':
        return operation == SyncOperation.create
            ? '/clinical-records'
            : '/clinical-records/$entityId';
      case 'appointment':
        return operation == SyncOperation.create
            ? '/appointments'
            : '/appointments/$entityId';
      case 'followup_milestone':
        return operation == SyncOperation.create
            ? '/followup-milestones'
            : '/followup-milestones/$entityId';
      case 'photo_registry':
        return operation == SyncOperation.create
            ? '/photos'
            : '/photos/$entityId';
      default:
        return '/$entityType/$entityId';
    }
  }

  /// Enqueues a new sync item for later processing.
  Future<void> enqueue({
    required String entityType,
    required String entityId,
    required SyncOperation operation,
    required Map<String, dynamic> payload,
  }) async {
    await _db.insertSyncQueueItem(
      SyncQueueTableCompanion.insert(
        entityType: entityType,
        entityId: entityId,
        operation: operation,
        payloadJson: jsonEncode(payload),
        status: SyncStatus.pending,
      ),
    );
    _logger.d('OfflineSyncManager: enqueued $operation on $entityType#$entityId');
  }
}

/// Result of a sync processing run.
class SyncResult {
  final int synced;
  final int failed;

  const SyncResult({required this.synced, required this.failed});

  bool get hasErrors => failed > 0;

  @override
  String toString() => 'SyncResult(synced: $synced, failed: $failed)';
}
