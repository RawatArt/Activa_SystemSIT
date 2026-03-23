import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/database/schemas/activity_record.dart';
import 'network_monitor.dart';
import 'sync_queue.dart';

/// Describes the current sync progress exposed via [SyncEngine.progressNotifier].
class SyncProgress {
  final int current;
  final int total;
  final bool isSyncing;
  final bool lastSyncSucceeded;

  const SyncProgress({
    this.current = 0,
    this.total = 0,
    this.isSyncing = false,
    this.lastSyncSucceeded = false,
  });
}

/// Orchestrates foreground sync: monitors network, uploads images to Supabase
/// Storage, then POSTs to `/api/v1/activities/sync`.
///
/// The [client_uuid] on each [ActivityRecord] is never mutated — it acts as
/// the idempotency key for retries.
class SyncEngine {
  final NetworkMonitor _networkMonitor;
  final SyncQueue _syncQueue;
  final Dio _dio;

  /// Notifier for the sync banner widget.
  final ValueNotifier<SyncProgress> progressNotifier =
      ValueNotifier(const SyncProgress());

  StreamSubscription<bool>? _networkSubscription;
  bool _syncing = false;

  SyncEngine({
    required NetworkMonitor networkMonitor,
    required SyncQueue syncQueue,
    required Dio dio,
  })  : _networkMonitor = networkMonitor,
        _syncQueue = syncQueue,
        _dio = dio;

  /// Starts listening to network changes and triggers sync when online.
  void start() {
    _networkSubscription = _networkMonitor.onlineStream.listen((isOnline) {
      if (isOnline && !_syncing) {
        _runSyncLoop();
      }
    });
  }

  /// Stops the engine and cancels the network subscription.
  void dispose() {
    _networkSubscription?.cancel();
    progressNotifier.dispose();
  }

  Future<void> _runSyncLoop() async {
    _syncing = true;
    try {
      final records = await _syncQueue.getPendingRecords();
      if (records.isEmpty) {
        _syncing = false;
        return;
      }

      final total = records.length;
      int current = 0;

      progressNotifier.value =
          SyncProgress(current: 0, total: total, isSyncing: true);

      for (final record in records) {
        await _syncRecord(record);
        current++;
        progressNotifier.value = SyncProgress(
          current: current,
          total: total,
          isSyncing: current < total,
          lastSyncSucceeded: current == total,
        );
      }
    } finally {
      _syncing = false;
    }
  }

  Future<void> _syncRecord(ActivityRecord record) async {
    // Mark as syncing
    await _syncQueue.updateStatus(record.id, 'syncing');

    try {
      String? evidenceUrl;

      // Step 1: Upload image to Supabase Storage if a local path exists
      if (record.localImagePath != null) {
        evidenceUrl = await _uploadImage(record);
      }

      // Step 2: POST to sync endpoint — client_uuid is never changed (idempotent)
      await _dio.post(
        '/api/v1/activities/sync',
        data: {
          'client_uuid': record.clientUuid,
          'activity_type_id': record.activityTypeId,
          'activity_date': record.activityDate,
          'hours': record.hours,
          if (evidenceUrl != null) 'evidence_url': evidenceUrl,
          'extra_data': record.extraDataJson,
        },
      );

      await _syncQueue.updateStatus(
        record.id,
        'synced',
        evidenceUrl: evidenceUrl,
        syncedAt: DateTime.now(),
      );
    } catch (_) {
      // On failure, revert to "failed" so it will be retried next cycle
      await _syncQueue.updateStatus(record.id, 'failed');
    }
  }

  Future<String> _uploadImage(ActivityRecord record) async {
    final file = File(record.localImagePath!);
    final fileName =
        '${record.clientUuid}.webp'; // stable name for idempotent re-upload

    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: fileName,
      ),
    });

    final response = await _dio.post(
      '/api/v1/storage/upload',
      data: formData,
    );

    return response.data['url'] as String;
  }
}
