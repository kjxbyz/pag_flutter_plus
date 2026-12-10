import 'package:flutter/services.dart';

import 'pag_enums.dart';

/// Controls a single [PagView] instance.
///
/// Create one controller per view, pass it to `PagView.controller`, and call
/// [dispose] when the controller is no longer needed (after the view has been
/// removed from the tree).
class PagController {
  PagController() : id = _nextId++;

  static int _nextId = 1000;

  /// Unique id used to build the platform channels for this view.
  final int id;

  bool _attached = false;
  bool _disposed = false;

  MethodChannel get _channel => MethodChannel('pag_flutter_plus/controller_$id');

  /// Whether this controller is currently bound to a mounted view.
  bool get isAttached => _attached && !_disposed;

  /// Called by `PagView` when the native platform view is ready.
  void attach() {
    _attached = true;
  }

  /// Called by `PagView` when the native platform view is disposed.
  void detach() {
    _attached = false;
  }

  /// Releases this controller. Do not reuse it afterwards.
  void dispose() {
    _disposed = true;
    _attached = false;
  }

  Future<dynamic> _invoke(String method, [Map<String, dynamic>? args]) async {
    if (_disposed) {
      throw StateError('This PagController has been disposed.');
    }
    if (!_attached) {
      throw StateError(
        'PagController is not attached to a PagView yet. '
        'Wait until the view is mounted before calling $method().',
      );
    }
    return _channel.invokeMethod<dynamic>(method, args ?? <String, dynamic>{});
  }

  /// Starts playback from the current position.
  Future<void> play() async => _invoke('play');

  /// Pauses playback at the current position.
  Future<void> pause() async => _invoke('pause');

  /// Stops playback at the current position.
  Future<void> stop() async => _invoke('stop');

  /// Sets the playback position, in the range `0.0` to `1.0`.
  Future<void> setProgress(double progress) async =>
      _invoke('setProgress', <String, dynamic>{'progress': progress});

  /// Returns the current playback position in the range `0.0` to `1.0`.
  Future<double> getProgress() async =>
      (await _invoke('getProgress') as num?)?.toDouble() ?? 0.0;

  /// Returns the animation duration in microseconds.
  Future<int> getDuration() async =>
      (await _invoke('duration') as num?)?.toInt() ?? 0;

  /// Returns the current frame index.
  Future<int> getCurrentFrame() async =>
      (await _invoke('currentFrame') as num?)?.toInt() ?? 0;

  /// Whether the animation is currently playing.
  Future<bool> isPlaying() async =>
      (await _invoke('isPlaying') as bool?) ?? false;

  /// Sets the number of times the animation should play.
  ///
  /// `0` or a negative value means infinite repeats, matching the PAG SDK.
  Future<void> setRepeatCount(int count) async =>
      _invoke('setRepeatCount', <String, dynamic>{'repeatCount': count});

  /// Returns the configured repeat count.
  Future<int> getRepeatCount() async =>
      (await _invoke('repeatCount') as num?)?.toInt() ?? 1;

  /// Changes the content scaling mode.
  Future<void> setScaleMode(PagScaleMode mode) async => _invoke(
        'setScaleMode',
        <String, dynamic>{'scaleMode': mode.nativeValue},
      );

  /// Returns the current content scaling mode.
  Future<PagScaleMode> getScaleMode() async => pagScaleModeFromValue(
        (await _invoke('scaleMode') as num?)?.toInt() ?? 2,
      );

  /// Captures the currently displayed frame as PNG bytes.
  ///
  /// Returns `null` when the view has not been presented yet.
  Future<Uint8List?> makeSnapshot() async {
    final Object? value = await _invoke('makeSnapshot');
    if (value == null) {
      return null;
    }
    return value as Uint8List;
  }

  /// Renders the current position immediately.
  Future<bool> flush() async => (await _invoke('flush') as bool?) ?? false;

  /// Frees the internal caches held by the native view.
  Future<void> freeCache() async => _invoke('freeCache');

  /// Enables or disables the internal bitmap cache for static layers.
  Future<void> setCacheEnabled(bool enabled) async =>
      _invoke('setCacheEnabled', <String, dynamic>{'enabled': enabled});

  /// Sets the cache scale factor, in the range `0.0` to `1.0`.
  Future<void> setCacheScale(double scale) async =>
      _invoke('setCacheScale', <String, dynamic>{'scale': scale});

  /// Caps the rendering frame rate.
  Future<void> setMaxFrameRate(double frameRate) async => _invoke(
        'setMaxFrameRate',
        <String, dynamic>{'frameRate': frameRate},
      );

  /// Enables or disables rendering of video layers.
  Future<void> setVideoEnabled(bool enabled) async =>
      _invoke('setVideoEnabled', <String, dynamic>{'enabled': enabled});

  /// Enables or disables disk caching of decoded composition data.
  Future<void> setUseDiskCache(bool enabled) async =>
      _invoke('setUseDiskCache', <String, dynamic>{'enabled': enabled});

  /// Replaces the loaded PAG file with the one at [path].
  ///
  /// Returns `true` when the file was loaded successfully.
  Future<bool> setPath(String path) async =>
      (await _invoke('setPath', <String, dynamic>{'path': path}) as bool?) ??
      false;
}
