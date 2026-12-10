import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'pag_controller.dart';
import 'pag_enums.dart';
import 'pag_source.dart';

/// Called when loading or playing a PAG file fails.
typedef PagErrorCallback = void Function(String message);

/// Called on every rendered frame when `reportAnimationUpdate` is enabled.
typedef PagAnimationUpdateCallback = void Function(double progress);

/// Displays a PAG animation using the native PAGView on Android and iOS.
///
/// Exactly one source should be supplied: [path], [asset] or [bytes].
/// A [controller] is required and can be used to control playback.
class PagView extends StatefulWidget {
  const PagView({
    super.key,
    required this.controller,
    this.path,
    this.asset,
    this.bytes,
    this.autoPlay = true,
    this.repeatCount = 1,
    this.scaleMode = PagScaleMode.letterBox,
    this.cacheEnabled,
    this.cacheScale,
    this.maxFrameRate,
    this.videoEnabled,
    this.useDiskCache,
    this.reportAnimationUpdate = false,
    this.onAnimationStart,
    this.onAnimationEnd,
    this.onAnimationRepeat,
    this.onAnimationCancel,
    this.onAnimationUpdate,
    this.onError,
  }) : assert(
          (path == null ? 0 : 1) +
                  (asset == null ? 0 : 1) +
                  (bytes == null ? 0 : 1) <=
              1,
          'Only one of path, asset or bytes may be provided.',
        );

  /// Controls this view. One controller must be used for one view only.
  final PagController controller;

  /// Absolute path to a `.pag` file on the device.
  final String? path;

  /// Key of a `.pag` Flutter asset, e.g. `assets/animations/like.pag`.
  final String? asset;

  /// Raw bytes of a `.pag` file.
  final Uint8List? bytes;

  /// Whether playback starts automatically once the file is loaded.
  final bool autoPlay;

  /// Number of playback repetitions. `0` or less means infinite.
  final int repeatCount;

  /// How the PAG content is fitted into the view.
  final PagScaleMode scaleMode;

  /// Optional overrides for the PAG renderer settings.
  final bool? cacheEnabled;
  final double? cacheScale;
  final double? maxFrameRate;
  final bool? videoEnabled;
  final bool? useDiskCache;

  /// Set to `true` to receive per-frame [onAnimationUpdate] callbacks.
  ///
  /// This crosses the platform channel on every frame; keep it `false` unless
  /// the progress is actually needed in Dart.
  final bool reportAnimationUpdate;

  final VoidCallback? onAnimationStart;
  final VoidCallback? onAnimationEnd;
  final VoidCallback? onAnimationRepeat;
  final VoidCallback? onAnimationCancel;
  final PagAnimationUpdateCallback? onAnimationUpdate;
  final PagErrorCallback? onError;

  @override
  State<PagView> createState() => _PagViewState();
}

class _PagViewState extends State<PagView> {
  static const String _viewType = 'pag_flutter_plus/view';

  String? _sourcePath;
  Object? _loadError;
  StreamSubscription<dynamic>? _eventSubscription;

  @override
  void initState() {
    super.initState();
    _prepareSource(updateExisting: false);
  }

  @override
  void didUpdateWidget(covariant PagView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.path != oldWidget.path ||
        widget.asset != oldWidget.asset ||
        widget.bytes != oldWidget.bytes) {
      _prepareSource(updateExisting: true);
      return;
    }
    _syncSettings(oldWidget);
  }

  Future<void> _prepareSource({required bool updateExisting}) async {
    try {
      final String? sourcePath = await _resolveSource();
      if (!mounted) {
        return;
      }
      if (updateExisting && widget.controller.isAttached) {
        if (sourcePath != null) {
          final bool ok = await widget.controller.setPath(sourcePath);
          if (!ok) {
            widget.onError?.call('Failed to load PAG file: $sourcePath');
          }
        }
        setState(() {
          _sourcePath = sourcePath;
          _loadError = null;
        });
      } else {
        setState(() {
          _sourcePath = sourcePath;
          _loadError = null;
        });
      }
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _loadError = error);
      widget.onError?.call('Failed to prepare PAG source: $error');
    }
  }

  Future<String?> _resolveSource() async {
    if (widget.path != null) {
      return widget.path;
    }
    if (widget.asset != null) {
      return PagSourceResolver.resolveAsset(widget.asset!);
    }
    if (widget.bytes != null) {
      return PagSourceResolver.resolveBytes(widget.bytes!);
    }
    return null;
  }

  Future<void> _syncSettings(PagView oldWidget) async {
    if (!widget.controller.isAttached) {
      return;
    }
    if (widget.repeatCount != oldWidget.repeatCount) {
      await widget.controller.setRepeatCount(widget.repeatCount);
    }
    if (widget.scaleMode != oldWidget.scaleMode) {
      await widget.controller.setScaleMode(widget.scaleMode);
    }
    if (widget.cacheEnabled != oldWidget.cacheEnabled &&
        widget.cacheEnabled != null) {
      await widget.controller.setCacheEnabled(widget.cacheEnabled!);
    }
    if (widget.cacheScale != oldWidget.cacheScale && widget.cacheScale != null) {
      await widget.controller.setCacheScale(widget.cacheScale!);
    }
    if (widget.maxFrameRate != oldWidget.maxFrameRate &&
        widget.maxFrameRate != null) {
      await widget.controller.setMaxFrameRate(widget.maxFrameRate!);
    }
    if (widget.videoEnabled != oldWidget.videoEnabled &&
        widget.videoEnabled != null) {
      await widget.controller.setVideoEnabled(widget.videoEnabled!);
    }
    if (widget.useDiskCache != oldWidget.useDiskCache &&
        widget.useDiskCache != null) {
      await widget.controller.setUseDiskCache(widget.useDiskCache!);
    }
  }

  void _onPlatformViewCreated(int viewId) {
    widget.controller.attach();
    _eventSubscription?.cancel();
    _eventSubscription = EventChannel(
      'pag_flutter_plus/events_${widget.controller.id}',
    )
        .receiveBroadcastStream()
        .listen(
          _handleEvent,
          onError: (Object error) => widget.onError?.call(error.toString()),
        );
  }

  void _handleEvent(dynamic event) {
    if (event is! Map) {
      return;
    }
    switch (event['event'] as String?) {
      case 'start':
        widget.onAnimationStart?.call();
      case 'end':
        widget.onAnimationEnd?.call();
      case 'repeat':
        widget.onAnimationRepeat?.call();
      case 'cancel':
        widget.onAnimationCancel?.call();
      case 'update':
        widget.onAnimationUpdate
            ?.call((event['progress'] as num?)?.toDouble() ?? 0.0);
      case 'error':
        widget.onError?.call(event['message'] as String? ?? 'Unknown PAG error');
    }
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    widget.controller.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loadError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            'PAG 加载失败：$_loadError',
            style: const TextStyle(color: Colors.red),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if ((widget.path != null ||
            widget.asset != null ||
            widget.bytes != null) &&
        _sourcePath == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return const Center(
        child: Text('pag_flutter_plus 目前仅支持 Android 与 iOS 平台'),
      );
    }

    final Map<String, dynamic> creationParams = <String, dynamic>{
      'controllerId': widget.controller.id,
      'sourcePath': _sourcePath,
      'autoPlay': widget.autoPlay,
      'repeatCount': widget.repeatCount,
      'scaleMode': widget.scaleMode.nativeValue,
      'reportAnimationUpdate': widget.reportAnimationUpdate,
      if (widget.cacheEnabled != null) 'cacheEnabled': widget.cacheEnabled,
      if (widget.cacheScale != null) 'cacheScale': widget.cacheScale,
      if (widget.maxFrameRate != null) 'maxFrameRate': widget.maxFrameRate,
      if (widget.videoEnabled != null) 'videoEnabled': widget.videoEnabled,
      if (widget.useDiskCache != null) 'useDiskCache': widget.useDiskCache,
    };

    const StandardMessageCodec codec = StandardMessageCodec();
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return AndroidView(
          viewType: _viewType,
          creationParams: creationParams,
          creationParamsCodec: codec,
          onPlatformViewCreated: _onPlatformViewCreated,
        );
      case TargetPlatform.iOS:
        return UiKitView(
          viewType: _viewType,
          creationParams: creationParams,
          creationParamsCodec: codec,
          onPlatformViewCreated: _onPlatformViewCreated,
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
