import 'dart:ffi' hide Size;
import 'dart:ffi' as native show Size;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:streak/core/database/local_store.dart';

const webpPreference = 'plusOptimizeImages';
bool get supportsOptimization => Platform.isAndroid || Platform.isLinux;

(int, int) imageSize(int w, int h, int limit) {
  if (w <= limit && h <= limit) return (w, h);
  return w >= h
      ? (limit, (h * limit / w).round().clamp(1, limit))
      : ((w * limit / h).round().clamp(1, limit), limit);
}

Future<String> importImage(String source, String destination, {int limit = 1600}) async {
  final file = File(source);
  final ext = source.split('.').last.toLowerCase();
  if (supportsOptimization && const {'png', 'jpg', 'jpeg'}.contains(ext) &&
      LocalStore.setting(webpPreference, false)) {
    try {
      final length = await file.length();
      if (length <= 32 * 1024 * 1024) {
        final bytes = await _encode(file, limit);
        if (bytes != null && bytes.length > 12 && bytes.length < length) {
          final out = File('${destination.substring(0, destination.lastIndexOf('.'))}.webp');
          await out.writeAsBytes(bytes, flush: true);
          return out.path;
        }
      }
    } catch (e) {
      debugPrint('WebP conversion skipped: $e');
    }
  }
  await file.copy(destination);
  return destination;
}

Future<Uint8List?> _encode(File file, int limit) async {
  final buffer = await ui.ImmutableBuffer.fromFilePath(file.path);
  final codec = await ui.instantiateImageCodecWithSize(buffer,
    getTargetSize: (w, h) {
      final (width, height) = imageSize(w, h, limit);
      return ui.TargetImageSize(width: width, height: height);
    },
  );
  try {
    if (codec.frameCount != 1) return null;
    final image = (await codec.getNextFrame()).image;
    try {
      final data = await image.toByteData(format: Platform.isAndroid
          ? ui.ImageByteFormat.png : ui.ImageByteFormat.rawStraightRgba);
      if (data == null) return null;
      final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      if (Platform.isAndroid) {
        return await const MethodChannel('streak/images')
            .invokeMethod<Uint8List>('webp', bytes);
      }
      return await compute(_linuxWebp, (bytes, image.width, image.height));
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

typedef _Encode = native.Size Function(Pointer<Uint8>, Int32, Int32, Int32, Float, Pointer<Pointer<Uint8>>);
typedef _EncodeDart = int Function(Pointer<Uint8>, int, int, int, double, Pointer<Pointer<Uint8>>);

Uint8List? _linuxWebp((Uint8List, int, int) input) {
  final (pixels, w, h) = input;
  final lib = DynamicLibrary.open('libwebp.so.7');
  final encode = lib.lookupFunction<_Encode, _EncodeDart>('WebPEncodeRGBA');
  final release = lib.lookupFunction<Void Function(Pointer<Void>), void Function(Pointer<Void>)>('WebPFree');
  return using((arena) {
    final data = arena<Uint8>(pixels.length);
    data.asTypedList(pixels.length).setAll(0, pixels);
    final out = arena<Pointer<Uint8>>();
    final size = encode(data, w, h, 4 * w, 82, out);
    if (size == 0) return null;
    try {
      return Uint8List.fromList(out.value.asTypedList(size));
    } finally {
      release(out.value.cast<Void>());
    }
  });
}
