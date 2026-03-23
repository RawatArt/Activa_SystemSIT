import 'package:dio/dio.dart';
import '../../../core/models/academic_year_settings.dart';
import 'academic_year_repository.dart';
import 'isar_academic_year_repository.dart';

class AcademicYearService {
  final Dio _dio;
  final AcademicYearRepository _repository;

  AcademicYearService({
    required Dio dio,
    AcademicYearRepository? repository,
  })  : _dio = dio,
        _repository = repository ?? IsarAcademicYearRepository();

  /// Fetches the active academic year from the API and caches it.
  /// Falls back to the cached value when the network is unavailable.
  /// Throws an exception if both network and cache fail.
  Future<AcademicYearSettings> fetchActiveAcademicYear() async {
    try {
      final response =
          await _dio.get('/api/v1/settings/active-academic-year');
      final settings =
          AcademicYearSettings.fromJson(response.data as Map<String, dynamic>);

      await _repository.saveCache(
        startDate: settings.startDate,
        endDate: settings.endDate,
      );

      return settings;
    } on DioException {
      return _loadFromCache();
    }
  }

  Future<AcademicYearSettings> _loadFromCache() async {
    final cached = await _repository.getCached();

    if (cached == null) {
      throw Exception(
        'No academic year data available: network unreachable and no cached data.',
      );
    }

    return cached;
  }
}
