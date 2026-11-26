import 'dart:async';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:ffi/ffi.dart';

final class _ScHandle extends Opaque {}

typedef _ScOpenNative = Pointer<_ScHandle> Function(
  Pointer<Utf8> path,
  Pointer<Pointer<Utf8>> error,
);
typedef _ScOpenDart = Pointer<_ScHandle> Function(
  Pointer<Utf8> path,
  Pointer<Pointer<Utf8>> error,
);

typedef _ScCloseNative = Void Function(Pointer<_ScHandle> handle);
typedef _ScCloseDart = void Function(Pointer<_ScHandle> handle);

typedef _ScCountNative = Int32 Function(Pointer<_ScHandle> handle);
typedef _ScCountDart = int Function(Pointer<_ScHandle> handle);

typedef _ScNameNative = Pointer<Utf8> Function(
  Pointer<_ScHandle> handle,
  Int32 index,
);
typedef _ScNameDart = Pointer<Utf8> Function(
  Pointer<_ScHandle> handle,
  int index,
);

typedef _ScDimNative = Int32 Function(Pointer<_ScHandle> handle, Int32 index);
typedef _ScDimDart = int Function(Pointer<_ScHandle> handle, int index);

typedef _ScRgbaNative = Pointer<Uint8> Function(
  Pointer<_ScHandle> handle,
  Int32 index,
  Pointer<Int32> width,
  Pointer<Int32> height,
);
typedef _ScRgbaDart = Pointer<Uint8> Function(
  Pointer<_ScHandle> handle,
  int index,
  Pointer<Int32> width,
  Pointer<Int32> height,
);

typedef _ScFreeNative = Void Function(Pointer<Void> ptr);
typedef _ScFreeDart = void Function(Pointer<Void> ptr);

class ScSpriteInfo {
  final int index;
  final String name;
  final int width;
  final int height;

  const ScSpriteInfo({
    required this.index,
    required this.name,
    required this.width,
    required this.height,
  });
}

class ScFlashDocument {
  ScFlashDocument._(this._lib, this._handle, this.sprites);

  final DynamicLibrary _lib;
  Pointer<_ScHandle> _handle;
  final List<ScSpriteInfo> sprites;

  static DynamicLibrary _openLib() {
    if (Platform.isAndroid) {
      return DynamicLibrary.open('libscflash.so');
    }
    if (Platform.isWindows) {
      return DynamicLibrary.open('scflash.dll');
    }
    if (Platform.isIOS || Platform.isMacOS) {
      return DynamicLibrary.process();
    }
    return DynamicLibrary.open('libscflash.so');
  }

  static ScFlashDocument open(String path) {
    final lib = _openLib();
    final open = lib.lookupFunction<_ScOpenNative, _ScOpenDart>('sc_open');
    final errorPtr = calloc<Pointer<Utf8>>();
    final pathPtr = path.toNativeUtf8();
    try {
      final handle = open(pathPtr, errorPtr);
      if (handle == nullptr) {
        final message = errorPtr.value == nullptr
            ? 'Failed to load .sc'
            : errorPtr.value.toDartString();
        throw StateError(message);
      }
      final countFn = lib.lookupFunction<_ScCountNative, _ScCountDart>(
        'sc_sprite_count',
      );
      final nameFn = lib.lookupFunction<_ScNameNative, _ScNameDart>(
        'sc_sprite_name',
      );
      final widthFn = lib.lookupFunction<_ScDimNative, _ScDimDart>(
        'sc_sprite_width',
      );
      final heightFn = lib.lookupFunction<_ScDimNative, _ScDimDart>(
        'sc_sprite_height',
      );
      final count = countFn(handle);
      final sprites = <ScSpriteInfo>[];
      for (var i = 0; i < count; i++) {
        sprites.add(
          ScSpriteInfo(
            index: i,
            name: nameFn(handle, i).toDartString(),
            width: widthFn(handle, i),
            height: heightFn(handle, i),
          ),
        );
      }
      return ScFlashDocument._(lib, handle, sprites);
    } finally {
      malloc.free(pathPtr);
      calloc.free(errorPtr);
    }
  }

  Future<ui.Image> decodeSprite(int index) async {
    final rgbaFn = _lib.lookupFunction<_ScRgbaNative, _ScRgbaDart>(
      'sc_sprite_rgba',
    );
    final freeFn = _lib.lookupFunction<_ScFreeNative, _ScFreeDart>('sc_free');
    final widthPtr = calloc<Int32>();
    final heightPtr = calloc<Int32>();
    Pointer<Uint8> pixels = nullptr;
    try {
      pixels = rgbaFn(_handle, index, widthPtr, heightPtr);
      final width = widthPtr.value;
      final height = heightPtr.value;
      if (pixels == nullptr || width <= 0 || height <= 0) {
        throw StateError('Sprite $index has no pixel data');
      }
      final bytes = Uint8List.fromList(pixels.asTypedList(width * height * 4));
      final completer = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        bytes,
        width,
        height,
        ui.PixelFormat.rgba8888,
        completer.complete,
      );
      return completer.future;
    } finally {
      if (pixels != nullptr) {
        freeFn(pixels.cast());
      }
      calloc.free(widthPtr);
      calloc.free(heightPtr);
    }
  }

  void close() {
    if (_handle == nullptr) return;
    final closeFn = _lib.lookupFunction<_ScCloseNative, _ScCloseDart>(
      'sc_close',
    );
    closeFn(_handle);
    _handle = nullptr;
  }
}
