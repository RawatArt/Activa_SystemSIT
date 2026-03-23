import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

const int _maxSizeBytes = 500 * 1024; // 500 KB

/// Service for picking and compressing images to WebP format < 500KB,
/// then copying them to ApplicationDocumentsDirectory.
class ImagePickerService {
  const ImagePickerService();

  /// Compresses [sourceFile] iteratively until it is < 500KB (WebP format),
  /// copies the result to ApplicationDocumentsDirectory, and returns the
  /// local file path.
  ///
  /// Throws [ImageCompressException] if compression cannot reach the target
  /// size after exhausting quality levels.
  Future<String> compressAndSave(File sourceFile) async {
    final docsDir = await getApplicationDocumentsDirectory();
    final fileName = '${const Uuid().v4()}.webp';
    final destPath = p.join(docsDir.path, 'activity_images', fileName);

    // Ensure the subdirectory exists
    await Directory(p.dirname(destPath)).create(recursive: true);

    int quality = 90;
    XFile? compressed;

    while (quality >= 10) {
      compressed = await FlutterImageCompress.compressAndGetFile(
        sourceFile.absolute.path,
        destPath,
        format: CompressFormat.webp,
        quality: quality,
      );

      if (compressed == null) {
        throw ImageCompressException('Compression returned null result.');
      }

      final size = await compressed.length();
      if (size < _maxSizeBytes) {
        return compressed.path;
      }

      quality -= 10;
    }

    // Last resort: check if the final attempt is still too large
    if (compressed != null) {
      final size = await compressed.length();
      if (size < _maxSizeBytes) return compressed.path;
    }

    throw ImageCompressException(
      'Could not compress image below 500KB. '
      'Final quality: $quality',
    );
  }
}

class ImageCompressException implements Exception {
  final String message;
  const ImageCompressException(this.message);

  @override
  String toString() => 'ImageCompressException: $message';
}
