import 'package:isar/isar.dart';

part 'activity_record.g.dart';

@collection
class ActivityRecord {
  Id id = Isar.autoIncrement;

  /// UUIDv4, immutable after creation — used as idempotency key for sync
  @Index(unique: true)
  late String clientUuid;

  late int activityTypeId;

  /// Format: "YYYY-MM-DD"
  late String activityDate;

  late double hours;

  /// Local file path inside ApplicationDocumentsDirectory (nullable until image is picked)
  String? localImagePath;

  /// Set after successful upload to Supabase Storage
  String? evidenceUrl;

  /// JSON-encoded extra data (title, location, is_foreign_language, etc.)
  late String extraDataJson;

  /// One of: "pending" | "syncing" | "synced" | "failed"
  @Index()
  late String syncStatus;

  late DateTime createdAt;

  DateTime? syncedAt;
}
