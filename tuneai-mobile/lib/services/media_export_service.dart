import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Result of saving or sharing authenticated image bytes.
/// Never includes access tokens.
class MediaExportResult {
  final bool success;
  final String message;
  final String? savedPath;

  const MediaExportResult({
    required this.success,
    required this.message,
    this.savedPath,
  });
}

/// Downloads are performed by the caller with Authorization headers.
/// This service only persists/shares raw image bytes to device storage / OS share sheet.
class MediaExportService {
  const MediaExportService();

  /// Saves image bytes to the device gallery on Android/iOS, or to a user-visible
  /// documents/downloads folder on desktop platforms.
  Future<MediaExportResult> saveImageBytes(
    Uint8List bytes, {
    String fileName = 'tuneai_concept.png',
  }) async {
    if (bytes.isEmpty) {
      return const MediaExportResult(
        success: false,
        message: 'Image data is empty. Nothing to save.',
      );
    }

    try {
      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        return await _saveToMobileGallery(bytes, fileName: fileName);
      }
      return await _saveToDesktopFolder(bytes, fileName: fileName);
    } on GalException catch (e) {
      return MediaExportResult(
        success: false,
        message: _mapGalException(e),
      );
    } catch (e) {
      return MediaExportResult(
        success: false,
        message: 'Could not save image: ${_sanitize(e)}',
      );
    }
  }

  /// Writes a temporary file and opens the native OS share sheet.
  Future<MediaExportResult> shareImageBytes(
    Uint8List bytes, {
    String fileName = 'tuneai_concept.png',
    String? subject,
  }) async {
    if (bytes.isEmpty) {
      return const MediaExportResult(
        success: false,
        message: 'Image data is empty. Nothing to share.',
      );
    }

    File? tempFile;
    try {
      final tempDir = await getTemporaryDirectory();
      final safeName = _sanitizeFileName(fileName);
      // Unique temp name avoids collisions and allows safe cleanup after share returns.
      tempFile = File(
        '${tempDir.path}${Platform.pathSeparator}tuneai_share_${DateTime.now().millisecondsSinceEpoch}_$safeName',
      );
      await tempFile.writeAsBytes(bytes, flush: true);

      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(tempFile.path, mimeType: 'image/png', name: safeName)],
          subject: subject ?? 'TuneAI concept',
          text: 'Shared from TuneAI',
        ),
      );

      if (result.status == ShareResultStatus.dismissed) {
        return const MediaExportResult(
          success: false,
          message: 'Share cancelled.',
        );
      }

      return const MediaExportResult(
        success: true,
        message: 'Share sheet opened successfully.',
      );
    } catch (e) {
      return MediaExportResult(
        success: false,
        message: 'Could not share image: ${_sanitize(e)}',
      );
    } finally {
      try {
        if (tempFile != null && await tempFile.exists()) {
          await tempFile.delete();
        }
      } catch (_) {
        // Best-effort cleanup; ignore delete races with the OS share sheet.
      }
    }
  }

  Future<MediaExportResult> _saveToMobileGallery(
    Uint8List bytes, {
    required String fileName,
  }) async {
    final hasAccess = await Gal.hasAccess(toAlbum: true);
    if (!hasAccess) {
      final granted = await Gal.requestAccess(toAlbum: true);
      if (!granted) {
        return const MediaExportResult(
          success: false,
          message: 'Photo library permission denied. Enable access in system settings to save concepts.',
        );
      }
    }

    await Gal.putImageBytes(bytes, name: _sanitizeFileName(fileName).replaceAll('.png', ''));
    return const MediaExportResult(
      success: true,
      message: 'Concept saved to your photo gallery.',
    );
  }

  Future<MediaExportResult> _saveToDesktopFolder(
    Uint8List bytes, {
    required String fileName,
  }) async {
    Directory? target;
    try {
      target = await getDownloadsDirectory();
    } catch (_) {
      target = null;
    }
    target ??= await getApplicationDocumentsDirectory();

    final safeName = _uniqueFileName(_sanitizeFileName(fileName));
    final file = File('${target.path}${Platform.pathSeparator}$safeName');
    await file.writeAsBytes(bytes, flush: true);

    return MediaExportResult(
      success: true,
      message: 'Concept saved to ${file.path}',
      savedPath: file.path,
    );
  }

  String _mapGalException(GalException e) {
    switch (e.type) {
      case GalExceptionType.accessDenied:
        return 'Photo library permission denied. Enable access in system settings to save concepts.';
      case GalExceptionType.notEnoughSpace:
        return 'Not enough storage space to save the image.';
      case GalExceptionType.notSupportedFormat:
        return 'Unsupported image format for gallery save.';
      case GalExceptionType.unexpected:
        return 'Unexpected error while saving to the gallery.';
    }
  }

  String _sanitizeFileName(String name) {
    final cleaned = name.replaceAll(RegExp(r'[^\w.\-]+'), '_');
    if (cleaned.toLowerCase().endsWith('.png') || cleaned.toLowerCase().endsWith('.jpg') || cleaned.toLowerCase().endsWith('.jpeg')) {
      return cleaned;
    }
    return '$cleaned.png';
  }

  String _uniqueFileName(String base) {
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final dot = base.lastIndexOf('.');
    if (dot <= 0) return '${base}_$stamp.png';
    return '${base.substring(0, dot)}_$stamp${base.substring(dot)}';
  }

  String _sanitize(Object error) {
    return error.toString().replaceAll('Exception: ', '').replaceAll(RegExp(r'Bearer\s+\S+'), '[REDACTED]');
  }
}
