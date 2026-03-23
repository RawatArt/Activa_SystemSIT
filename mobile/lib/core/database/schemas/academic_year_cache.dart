import 'package:isar/isar.dart';

part 'academic_year_cache.g.dart';

@collection
class AcademicYearCache {
  Id id = Isar.autoIncrement;

  /// Format: "YYYY-MM-DD"
  late String startDate;

  /// Format: "YYYY-MM-DD"
  late String endDate;

  /// Timestamp of when this cache entry was stored
  late DateTime cachedAt;
}
