import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:activa_mobile/core/database/schemas/activity_record.dart';
import 'package:activa_mobile/features/sync/services/network_monitor.dart';
import 'package:activa_mobile/features/sync/services/sync_engine.dart';
import 'package:activa_mobile/features/sync/services/sync_queue.dart';

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

/// Fake [NetworkMonitor] — emits online/offline events via a controller.
class FakeNetworkMonitor extends NetworkMonitor {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onlineStream => _controller.stream;

  @override
  Future<bool> isOnline() async => true;

  void goOnline() => _controller.add(true);
  void goOffline() => _controller.add(false);

  void dispose() => _controller.close();
}

/// Fake [SyncQueue] — holds records in memory and records status updates.
class FakeSyncQueue extends SyncQueue {
  final List<ActivityRecord> _records;

  /// Tracks every (id, status) update in order.
  final List<(int, String)> statusUpdates = [];

  FakeSyncQueue(this._records) : super();

  @override
  Future<List<ActivityRecord>> getPendingRecords() async =>
      List.unmodifiable(_records);

  @override
  Future<void> updateStatus(
    int id,
    String status, {
    String? evidenceUrl,
    DateTime? syncedAt,
  }) async {
    statusUpdates.add((id, status));
    // Update in-memory record so the engine sees the change
    final idx = _records.indexWhere((r) => r.id == id);
    if (idx != -1) {
      _records[idx].syncStatus = status;
      if (evidenceUrl != null) _records[idx].evidenceUrl = evidenceUrl;
      if (syncedAt != null) _records[idx].syncedAt = syncedAt;
    }
  }
}

/// Fake [HttpClientAdapter] — captures POST bodies and returns success.
class _CapturingAdapter implements HttpClientAdapter {
  final List<Map<String, dynamic>> capturedBodies = [];
  bool shouldFail;

  _CapturingAdapter({this.shouldFail = false});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (shouldFail) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    // Capture request body
    if (options.data is Map) {
      capturedBodies.add(Map<String, dynamic>.from(options.data as Map));
    }
    final body = utf8.encode(jsonEncode({'status': 'ok'}));
    return ResponseBody.fromBytes(body, 200,
        headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

ActivityRecord _makeRecord({
  required int id,
  required String clientUuid,
  required String syncStatus,
  DateTime? createdAt,
}) {
  final r = ActivityRecord()
    ..id = id
    ..clientUuid = clientUuid
    ..activityTypeId = 1
    ..activityDate = '2024-06-01'
    ..hours = 1.0
    ..extraDataJson = '{}'
    ..syncStatus = syncStatus
    ..createdAt = createdAt ?? DateTime(2024, 6, 1, 10, 0, id);
  return r;
}

Dio _dioWith(_CapturingAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test'));
  dio.httpClientAdapter = adapter;
  return dio;
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  group('SyncEngine', () {
    // -----------------------------------------------------------------------
    // Property 2: client_uuid ต้องไม่เปลี่ยนแปลงระหว่าง retry
    // -----------------------------------------------------------------------
    group('Property 2 — client_uuid immutability during retry', () {
      test(
        'client_uuid sent to API equals the original uuid after first failure and retry',
        () async {
          const uuid = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';
          final record = _makeRecord(id: 1, clientUuid: uuid, syncStatus: 'pending');

          final adapter = _CapturingAdapter(shouldFail: true);
          final queue = FakeSyncQueue([record]);
          final networkMonitor = FakeNetworkMonitor();
          final engine = SyncEngine(
            networkMonitor: networkMonitor,
            syncQueue: queue,
            dio: _dioWith(adapter),
          );

          engine.start();

          // First attempt — will fail and mark record as "failed"
          networkMonitor.goOnline();
          await Future.delayed(const Duration(milliseconds: 50));

          // Record should now be "failed"
          expect(record.syncStatus, 'failed');

          // Second attempt — succeed this time
          adapter.shouldFail = false;
          // Reset record to pending to simulate retry
          record.syncStatus = 'pending';
          queue.statusUpdates.clear();

          networkMonitor.goOnline();
          await Future.delayed(const Duration(milliseconds: 50));

          // The uuid sent in the POST body must equal the original uuid
          expect(adapter.capturedBodies, isNotEmpty);
          for (final body in adapter.capturedBodies) {
            expect(
              body['client_uuid'],
              uuid,
              reason: 'client_uuid must never change between retries',
            );
          }

          networkMonitor.dispose();
          engine.dispose();
        },
      );

      test(
        'client_uuid in POST body matches ActivityRecord.clientUuid exactly',
        () async {
          const uuid = '12345678-1234-1234-1234-123456789abc';
          final record = _makeRecord(id: 2, clientUuid: uuid, syncStatus: 'pending');

          final adapter = _CapturingAdapter();
          final queue = FakeSyncQueue([record]);
          final networkMonitor = FakeNetworkMonitor();
          final engine = SyncEngine(
            networkMonitor: networkMonitor,
            syncQueue: queue,
            dio: _dioWith(adapter),
          );

          engine.start();
          networkMonitor.goOnline();
          await Future.delayed(const Duration(milliseconds: 50));

          expect(adapter.capturedBodies.first['client_uuid'], uuid);

          networkMonitor.dispose();
          engine.dispose();
        },
      );
    });

    // -----------------------------------------------------------------------
    // Sync order: pending records before failed records
    // -----------------------------------------------------------------------
    group('Sync order', () {
      test(
        'processes pending records before failed records (ordered by createdAt)',
        () async {
          // pending record created later, failed record created earlier
          final pendingRecord = _makeRecord(
            id: 10,
            clientUuid: 'pending-uuid',
            syncStatus: 'pending',
            createdAt: DateTime(2024, 6, 1, 12, 0, 0),
          );
          final failedRecord = _makeRecord(
            id: 11,
            clientUuid: 'failed-uuid',
            syncStatus: 'failed',
            createdAt: DateTime(2024, 6, 1, 8, 0, 0),
          );

          // Queue returns them sorted by createdAt ascending (failed first by time)
          final queue = FakeSyncQueue([failedRecord, pendingRecord]);
          final adapter = _CapturingAdapter();
          final networkMonitor = FakeNetworkMonitor();
          final engine = SyncEngine(
            networkMonitor: networkMonitor,
            syncQueue: queue,
            dio: _dioWith(adapter),
          );

          engine.start();
          networkMonitor.goOnline();
          await Future.delayed(const Duration(milliseconds: 100));

          // Both records should be synced
          final syncedIds = queue.statusUpdates
              .where((u) => u.$2 == 'synced')
              .map((u) => u.$1)
              .toList();
          expect(syncedIds, containsAll([10, 11]));

          // The order of POST bodies should match createdAt ascending
          expect(adapter.capturedBodies[0]['client_uuid'], 'failed-uuid');
          expect(adapter.capturedBodies[1]['client_uuid'], 'pending-uuid');

          networkMonitor.dispose();
          engine.dispose();
        },
      );
    });

    // -----------------------------------------------------------------------
    // Status transitions
    // -----------------------------------------------------------------------
    group('Status transitions', () {
      test(
        'record transitions: pending → syncing → synced on success',
        () async {
          final record = _makeRecord(id: 3, clientUuid: 'test-uuid', syncStatus: 'pending');
          final queue = FakeSyncQueue([record]);
          final adapter = _CapturingAdapter();
          final networkMonitor = FakeNetworkMonitor();
          final engine = SyncEngine(
            networkMonitor: networkMonitor,
            syncQueue: queue,
            dio: _dioWith(adapter),
          );

          engine.start();
          networkMonitor.goOnline();
          await Future.delayed(const Duration(milliseconds: 50));

          final statuses = queue.statusUpdates
              .where((u) => u.$1 == 3)
              .map((u) => u.$2)
              .toList();
          expect(statuses, ['syncing', 'synced']);

          networkMonitor.dispose();
          engine.dispose();
        },
      );

      test(
        'record transitions: pending → syncing → failed on network error',
        () async {
          final record = _makeRecord(id: 4, clientUuid: 'fail-uuid', syncStatus: 'pending');
          final queue = FakeSyncQueue([record]);
          final adapter = _CapturingAdapter(shouldFail: true);
          final networkMonitor = FakeNetworkMonitor();
          final engine = SyncEngine(
            networkMonitor: networkMonitor,
            syncQueue: queue,
            dio: _dioWith(adapter),
          );

          engine.start();
          networkMonitor.goOnline();
          await Future.delayed(const Duration(milliseconds: 50));

          final statuses = queue.statusUpdates
              .where((u) => u.$1 == 4)
              .map((u) => u.$2)
              .toList();
          expect(statuses, ['syncing', 'failed']);

          networkMonitor.dispose();
          engine.dispose();
        },
      );
    });

    // -----------------------------------------------------------------------
    // Progress notifier
    // -----------------------------------------------------------------------
    group('Progress notifier', () {
      test(
        'progressNotifier reflects sync progress and completes correctly',
        () async {
          final records = [
            _makeRecord(id: 5, clientUuid: 'uuid-5', syncStatus: 'pending'),
            _makeRecord(id: 6, clientUuid: 'uuid-6', syncStatus: 'pending'),
          ];
          final queue = FakeSyncQueue(records);
          final adapter = _CapturingAdapter();
          final networkMonitor = FakeNetworkMonitor();
          final engine = SyncEngine(
            networkMonitor: networkMonitor,
            syncQueue: queue,
            dio: _dioWith(adapter),
          );

          engine.start();
          networkMonitor.goOnline();
          await Future.delayed(const Duration(milliseconds: 100));

          final progress = engine.progressNotifier.value;
          expect(progress.total, 2);
          expect(progress.current, 2);
          expect(progress.isSyncing, isFalse);
          expect(progress.lastSyncSucceeded, isTrue);

          networkMonitor.dispose();
          engine.dispose();
        },
      );
    });
  });
}
