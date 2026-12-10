import 'dart:io';

import 'package:flutter/services.dart';

/// Resolves Dart-side PAG sources into a file path the native SDK can load.
///
/// The PAG SDK loads files with `setPath`, which is the most efficient route
/// because it can reuse the SDK's internal file cache. Assets and raw bytes
/// are therefore materialized once into the application temp directory.
class PagSourceResolver {
  PagSourceResolver._();

  /// Loads a Flutter asset and writes it to a temp file.
  ///
  /// The file is reused when its length still matches the asset length, which
  /// avoids re-copying the asset on every widget rebuild.
  static Future<String> resolveAsset(
    String assetName, {
    AssetBundle? bundle,
  }) async {
    final ByteData data = await (bundle ?? rootBundle).load(assetName);
    final Uint8List bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    return _writeBytes(bytes, _safeName(assetName));
  }

  /// Writes raw PAG bytes to a temp file and returns its path.
  static Future<String> resolveBytes(Uint8List bytes) =>
      _writeBytes(bytes, 'inline_${_fingerprint(bytes)}');

  static Future<String> _writeBytes(Uint8List bytes, String name) async {
    final Directory directory = await _tempDirectory();
    final String filePath =
        '${directory.path}${Platform.pathSeparator}$name.pag';
    final File file = File(filePath);
    if (await file.exists() && await file.length() == bytes.length) {
      return filePath;
    }
    await file.writeAsBytes(bytes, flush: true);
    return filePath;
  }

  static Future<Directory> _tempDirectory() async {
    final Directory directory = Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}pag_flutter_plus',
    );
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  static String _safeName(String assetName) => assetName
      .replaceAll(RegExp(r'[^a-zA-Z0-9_.-]'), '_')
      .replaceAll(RegExp(r'_+'), '_');

  static String _fingerprint(Uint8List bytes) {
    int hash = 0;
    for (final int byte in bytes) {
      hash = ((hash * 31) ^ byte) & 0xffffffff;
    }
    return '${bytes.length}_${hash.toRadixString(16)}';
  }
}
