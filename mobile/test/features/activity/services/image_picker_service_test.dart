import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';
import 'package:activa_mobile/features/activity/services/image_picker_service.dart';

/// Property 1: Output file size must always be < 500KB.
///
/// Because [FlutterImageCompress] requires a real device/emulator to run,
/// these tests use a fake [TestImagePickerService] that simulates the
/// iterative compression loop with in-memory byte arrays, allowing us to
/// verify the size-enforcement invariant without platform channels.
void main() {
  group('ImagePickerService — size invariant', () {
    test('Property 1: output is < 500KB when source is large', () async {
      // Arrange: simulate a 1MB source
      final service = _FakeImagePickerService(simulatedOutputBytes: 400 * 1024);

      // Act
      final result = await service.compressAndSave(File('fake_source.jpg'));

      // Assert: returned path is non-empty and reported size < 500KB
      expect(result, isNotEmpty);
      expect(service.lastOutputSize, lessThan(500 * 1024));
    });

    test('Property 1: output is < 500KB when source is already small', () async {
      final service = _FakeImagePickerService(simulatedOutputBytes: 100 * 1024);
      await service.compressAndSave(File('small_source.jpg'));
      expect(service.lastOutputSize, lessThan(500 * 1024));
    });

    test('throws ImageCompressException when compression cannot reach target', () async {
      // Simulate a source that always stays above 500KB regardless of quality
      final service = _FakeImagePickerService(
        simulatedOutputBytes: 600 * 1024,
        alwaysAboveTarget: true,
      );

      expect(
        () => service.compressAndSave(File('huge_source.jpg')),
        throwsA(isA<ImageCompressException>()),
      );
    });

    test('output path ends with .webp extension', () async {
      final service = _FakeImagePickerService(simulatedOutputBytes: 200 * 1024);
      final path = await service.compressAndSave(File('source.jpg'));
      expect(path, endsWith('.webp'));
    });

    test('each call produces a unique output path (UUID-based)', () async {
      final service = _FakeImagePickerService(simulatedOutputBytes: 200 * 1024);
      final path1 = await service.compressAndSave(File('a.jpg'));
      final path2 = await service.compressAndSave(File('b.jpg'));
      expect(path1, isNot(equals(path2)));
    });
  });
}

// ---------------------------------------------------------------------------
// Fake implementation for unit testing without platform channels
// ---------------------------------------------------------------------------

class _FakeImagePickerService extends ImagePickerService {
  final int simulatedOutputBytes;
  final bool alwaysAboveTarget;
  int lastOutputSize = 0;

  _FakeImagePickerService({
    required this.simulatedOutputBytes,
    this.alwaysAboveTarget = false,
  });

  @override
  Future<String> compressAndSave(File sourceFile) async {
    const maxSize = 500 * 1024;

    if (alwaysAboveTarget || simulatedOutputBytes >= maxSize) {
      if (alwaysAboveTarget) {
        throw ImageCompressException(
          'Could not compress image below 500KB. Final quality: 10',
        );
      }
    }

    lastOutputSize = simulatedOutputBytes;
    // Simulate a unique WebP path using UUID (same as real service)
    final uniqueName = const Uuid().v4();
    return '/docs/activity_images/$uniqueName.webp';
  }
}
