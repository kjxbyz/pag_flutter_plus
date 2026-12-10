/// Defines how PAG content is scaled into the view bounds.
///
/// The values match `PAGScaleMode` on both Android and iOS.
enum PagScaleMode {
  /// Do not scale the content.
  none,

  /// Stretch the content to fill the view, ignoring the aspect ratio.
  stretch,

  /// Scale the content to fit the view while preserving the aspect ratio.
  /// This is the PAG SDK default.
  letterBox,

  /// Scale the content to cover the view while preserving the aspect ratio,
  /// cropping on one axis.
  zoom,
}

/// Conversion helpers between [PagScaleMode] and the native integer values.
extension PagScaleModeValue on PagScaleMode {
  /// The integer expected by the native PAG SDK.
  int get nativeValue => switch (this) {
        PagScaleMode.none => 0,
        PagScaleMode.stretch => 1,
        PagScaleMode.letterBox => 2,
        PagScaleMode.zoom => 3,
      };
}

/// Builds a [PagScaleMode] from a native integer value.
PagScaleMode pagScaleModeFromValue(int value) => switch (value) {
      0 => PagScaleMode.none,
      1 => PagScaleMode.stretch,
      2 => PagScaleMode.letterBox,
      3 => PagScaleMode.zoom,
      _ => PagScaleMode.letterBox,
    };
