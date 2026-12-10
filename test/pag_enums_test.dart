import 'package:flutter_test/flutter_test.dart';
import 'package:pag_flutter_plus/pag_flutter_plus.dart';

void main() {
  test('PagScaleMode maps to native PAGScaleMode values', () {
    expect(PagScaleMode.none.nativeValue, 0);
    expect(PagScaleMode.stretch.nativeValue, 1);
    expect(PagScaleMode.letterBox.nativeValue, 2);
    expect(PagScaleMode.zoom.nativeValue, 3);
  });

  test('native values convert back to PagScaleMode', () {
    for (final PagScaleMode mode in PagScaleMode.values) {
      expect(pagScaleModeFromValue(mode.nativeValue), mode);
    }
    expect(pagScaleModeFromValue(99), PagScaleMode.letterBox);
  });
}
