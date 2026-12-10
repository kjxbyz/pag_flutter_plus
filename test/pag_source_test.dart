import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pag_flutter_plus/src/pag_source.dart';

void main() {
  test('resolveBytes writes the exact bytes to a temp file', () async {
    final Uint8List bytes = Uint8List.fromList(<int>[0x50, 0x41, 0x47, 0x00, 0x01]);
    final String path = await PagSourceResolver.resolveBytes(bytes);

    final File file = File(path);
    expect(await file.exists(), isTrue);
    expect(await file.readAsBytes(), bytes);

    // A second call reuses the same file.
    expect(await PagSourceResolver.resolveBytes(bytes), path);
  });
}
