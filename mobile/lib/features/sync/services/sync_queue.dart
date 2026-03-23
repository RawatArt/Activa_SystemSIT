import 'package:isar/isar.dart';
import '../../../core/database/isar_service.dart';
import '../../../core/database/schemas/activity_record.dart';

/// Manages the sync queue by querying [ActivityRecord]s that need syncing.
class SyncQueue {
  final IsarService _isarService;

  SyncQueue({IsarService? isarService})
      : _isarService = isarService ?? IsarService.instance;

  /// Returns all records with syncStatus "pending" or "failed",
  /// ordered by [createdAt] ascending.
  Future<List<ActivityRecord>> getPendingRecords() async {
    final isar = _isarService.isar;
    return isar.activityRecords
        .filter()
        .syncStatusEqualTo('pending')
        .or()
        .syncStatusEqualTo('failed')
        .sortByCreatedAt()
        .findAll();
  }

  /// Updates the [syncStatus] of a record by its [id].
  Future<void> updateStatus(
    int id,
    String status, {
    String? evidenceUrl,
    DateTime? syncedAt,
  }) async {
    final isar = _isarService.isar;
    await isar.writeTxn(() async {
      final record = await isar.activityRecords.get(id);
      if (record == null) return;
      record.syncStatus = status;
      if (evidenceUrl != null) record.evidenceUrl = evidenceUrl;
      if (syncedAt != null) record.syncedAt = syncedAt;
      await isar.activityRecords.put(record);
    });
  }
}
