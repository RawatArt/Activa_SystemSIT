import '../../../core/database/isar_service.dart';
import '../../../core/database/schemas/academic_year_cache.dart';
import '../../../core/models/academic_year_settings.dart';
import 'academic_year_repository.dart';
import 'package:isar/isar.dart';

/// Isar-backed implementation of [AcademicYearRepository].
class IsarAcademicYearRepository implements AcademicYearRepository {
  final IsarService _isarService;

  IsarAcademicYearRepository({IsarService? isarService})
      : _isarService = isarService ?? IsarService.instance;

 @override
  Future<AcademicYearSettings?> getCached() async {
    // แก้จาก .where().anyId().findAll() เป็นท่าที่ Isar 3 เข้าใจง่ายที่สุด
    final cached = await _isarService.isar.academicYearCaches.where().findFirst();

    if (cached == null) return null;
    
    return AcademicYearSettings(
      id: cached.id,
      startDate: cached.startDate,
      endDate: cached.endDate,
      isActive: true,
    );
  }

  @override
  Future<void> saveCache({
    required String startDate,
    required String endDate,
  }) async {
    final cache = AcademicYearCache()
      ..startDate = startDate
      ..endDate = endDate
      ..cachedAt = DateTime.now();

    await _isarService.isar.writeTxn(() async {
      await _isarService.isar.academicYearCaches.clear();
      await _isarService.isar.academicYearCaches.put(cache);
    });
  }
}
