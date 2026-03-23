import '../../../core/models/academic_year_settings.dart';

/// Abstract repository for academic year cache operations.
/// Allows the service to be tested without a real Isar database.
abstract class AcademicYearRepository {
  /// Returns the cached [AcademicYearSettings], or null if no cache exists.
  Future<AcademicYearSettings?> getCached();

  /// Persists [startDate] and [endDate] to the local cache.
  Future<void> saveCache({required String startDate, required String endDate});
}
