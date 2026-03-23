import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:activa_mobile/core/models/academic_year_settings.dart';
import 'package:activa_mobile/features/app_init/services/academic_year_repository.dart';
import 'package:activa_mobile/features/app_init/services/academic_year_service.dart';

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

/// Fake [HttpClientAdapter] — ควบคุม response/error โดยไม่ต้องสร้าง real HTTP
class _FakeAdapter implements HttpClientAdapter {
  final Map<String, dynamic>? responseData;
  final bool shouldThrow;

  _FakeAdapter.success(this.responseData) : shouldThrow = false;
  _FakeAdapter.networkError()
      : responseData = null,
        shouldThrow = true;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (shouldThrow) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    final body = utf8.encode(jsonEncode(responseData));
    return ResponseBody.fromBytes(body, 200,
        headers: {Headers.contentTypeHeader: ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

/// Fake [AcademicYearRepository] — เก็บ cache ใน memory
class FakeAcademicYearRepository implements AcademicYearRepository {
  AcademicYearSettings? _cached;

  void seedCache(AcademicYearSettings settings) => _cached = settings;

  @override
  Future<AcademicYearSettings?> getCached() async => _cached;

  @override
  Future<void> saveCache({
    required String startDate,
    required String endDate,
  }) async {
    _cached = AcademicYearSettings(
      id: 0,
      startDate: startDate,
      endDate: endDate,
      isActive: true,
    );
  }

  AcademicYearSettings? get cached => _cached;
}

/// สร้าง [Dio] ที่ใช้ fake adapter
Dio _dioWith(_FakeAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test'));
  dio.httpClientAdapter = adapter;
  return dio;
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  group('AcademicYearService', () {
    // -----------------------------------------------------------------------
    // 1. Cache miss — network succeeds
    // -----------------------------------------------------------------------
    test(
      'cache miss: network success → saves to cache and returns AcademicYearSettings',
      () async {
        final fakeRepo = FakeAcademicYearRepository();
        final dio = _dioWith(_FakeAdapter.success({
          'id': 1,
          'start_date': '2024-05-16',
          'end_date': '2025-03-31',
          'is_active': true,
        }));

        final service = AcademicYearService(dio: dio, repository: fakeRepo);
        final result = await service.fetchActiveAcademicYear();

        expect(result.id, 1);
        expect(result.startDate, '2024-05-16');
        expect(result.endDate, '2025-03-31');
        expect(result.isActive, isTrue);

        // cache ต้องถูก populate
        expect(fakeRepo.cached, isNotNull);
        expect(fakeRepo.cached!.startDate, '2024-05-16');
        expect(fakeRepo.cached!.endDate, '2025-03-31');
      },
    );

    // -----------------------------------------------------------------------
    // 2. Cache hit — network fails (fallback)
    // -----------------------------------------------------------------------
    test(
      'cache hit: network error → returns cached AcademicYearSettings',
      () async {
        final fakeRepo = FakeAcademicYearRepository();
        fakeRepo.seedCache(const AcademicYearSettings(
          id: 42,
          startDate: '2024-05-16',
          endDate: '2025-03-31',
          isActive: true,
        ));

        final dio = _dioWith(_FakeAdapter.networkError());
        final service = AcademicYearService(dio: dio, repository: fakeRepo);
        final result = await service.fetchActiveAcademicYear();

        expect(result.id, 42);
        expect(result.startDate, '2024-05-16');
        expect(result.endDate, '2025-03-31');
        expect(result.isActive, isTrue);
      },
    );

    // -----------------------------------------------------------------------
    // 3. Both fail — network error + no cache → throws
    // -----------------------------------------------------------------------
    test(
      'both fail: network error and no cache → throws Exception',
      () async {
        final fakeRepo = FakeAcademicYearRepository(); // empty cache
        final dio = _dioWith(_FakeAdapter.networkError());
        final service = AcademicYearService(dio: dio, repository: fakeRepo);

        await expectLater(
          () => service.fetchActiveAcademicYear(),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('No academic year data available'),
            ),
          ),
        );
      },
    );

    // -----------------------------------------------------------------------
    // 4. Network success → cache is overwritten with latest data
    // -----------------------------------------------------------------------
    test(
      'network success → overwrites stale cache with fresh data',
      () async {
        final fakeRepo = FakeAcademicYearRepository();
        fakeRepo.seedCache(const AcademicYearSettings(
          id: 99,
          startDate: '2023-01-01',
          endDate: '2023-12-31',
          isActive: false,
        ));

        final dio = _dioWith(_FakeAdapter.success({
          'id': 2,
          'start_date': '2024-05-16',
          'end_date': '2025-03-31',
          'is_active': true,
        }));

        final service = AcademicYearService(dio: dio, repository: fakeRepo);
        final result = await service.fetchActiveAcademicYear();

        // ค่าที่ return ต้องเป็นข้อมูลใหม่จาก network
        expect(result.startDate, '2024-05-16');
        // cache ต้องถูก overwrite ด้วยข้อมูลใหม่
        expect(fakeRepo.cached!.startDate, '2024-05-16');
      },
    );
  });
}
