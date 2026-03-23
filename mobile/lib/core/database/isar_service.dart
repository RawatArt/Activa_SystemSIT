import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'schemas/activity_record.dart';
import 'schemas/academic_year_cache.dart';

class IsarService {
  IsarService._();
  static final IsarService instance = IsarService._();

  late Isar _isar;
  Isar get isar => _isar;

  Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    _isar = await Isar.open(
      [ActivityRecordSchema, AcademicYearCacheSchema],
      directory: dir.path,
    );
  }
}
