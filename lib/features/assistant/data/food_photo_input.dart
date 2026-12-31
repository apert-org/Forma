import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/assistant.dart';

final foodPhotoInputProvider = Provider<FoodPhotoInput>(
  (ref) => FoodPhotoInput(),
);

/// The system picker grants access only to the selected image. No library scan.
class FoodPhotoInput {
  static const _maxRawBytes = 20 * 1024 * 1024;
  static const _maxEncodedBytes = 2 * 1024 * 1024;

  Future<AgentPhoto?> pick({required bool camera}) async {
    final file = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 82,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    try {
      if (await file.length() > _maxRawBytes) {
        throw const AgentFailure('photo_size');
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > _maxRawBytes) {
        throw const AgentFailure('photo_size');
      }
      // Re-encoding strips metadata and normalizes HEIC/WebP to bounded PNG.
      final codec = await ui.instantiateImageCodec(bytes);
      try {
        final frame = await codec.getNextFrame();
        final int width;
        final int height;
        try {
          width = frame.image.width;
          height = frame.image.height;
          if (width <= 0 || height <= 0 || width > 8192 || height > 8192) {
            throw const AgentFailure('photo_size');
          }
          if (width <= 768 && height <= 768) {
            final direct = await frame.image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (direct != null && direct.lengthInBytes <= _maxEncodedBytes) {
              return AgentPhoto(
                direct.buffer.asUint8List(
                  direct.offsetInBytes,
                  direct.lengthInBytes,
                ),
                'image/png',
              );
            }
          }
        } finally {
          frame.image.dispose();
        }
        for (final maxDim in const [768, 512]) {
          final normalized = await _encodeScaled(bytes, width, height, maxDim);
          if (normalized != null &&
              normalized.lengthInBytes <= _maxEncodedBytes) {
            return AgentPhoto(
              normalized.buffer.asUint8List(
                normalized.offsetInBytes,
                normalized.lengthInBytes,
              ),
              'image/png',
            );
          }
        }
        throw const AgentFailure('photo_size');
      } finally {
        codec.dispose();
      }
    } finally {
      // Delete only the picker's private temporary copy, never a gallery file.
      final cache = await getTemporaryDirectory();
      if (file.path.startsWith('${cache.path}/')) {
        try {
          await File(file.path).delete();
        } catch (_) {}
      }
    }
  }

  Future<ByteData?> _encodeScaled(
    Uint8List bytes,
    int width,
    int height,
    int maxDim,
  ) async {
    final largest = width > height ? width : height;
    final scale = maxDim / largest;
    final targetW = scale < 1
        ? (width * scale).round().clamp(1, maxDim)
        : width;
    final targetH = scale < 1
        ? (height * scale).round().clamp(1, maxDim)
        : height;
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: targetW,
      targetHeight: targetH,
    );
    try {
      final frame = await codec.getNextFrame();
      try {
        return await frame.image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }
}
