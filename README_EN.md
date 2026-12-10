# pag_flutter_plus

[中文（默认）](README.md) | English

A Flutter plugin for rendering [Tencent PAG](https://pag.io/) animations on Android and iOS.

It embeds the native `PAGView` through a PlatformView, so decoding, GPU rendering and the playback loop are handled entirely by the PAG SDK. The Dart side exposes a `PagView` widget and a `PagController` for playback control.

## Features

- Load from a Flutter asset, an absolute file path, or raw bytes
- Play / pause / stop / seek / repeat count / scale mode
- Snapshot the current frame as PNG bytes
- Animation lifecycle callbacks (start / end / repeat / cancel)
- Renderer settings: bitmap cache, cache scale, max frame rate, video layers, disk cache
- Built-in PAG SDK dependency (community edition)

## Requirements

| Item     | Requirement                 |
|----------|-----------------------------|
| Flutter  | >= 3.35.0                   |
| Dart     | >= 3.9.0                    |
| Android  | Gradle 8.x+, AGP 8.x+ / 9.x |
| iOS      | Xcode 15+                   |

On Android the plugin explicitly applies the Kotlin Gradle Plugin (KGP) to stay compatible with Flutter 3.35+. It builds normally on Flutter 3.47 (AGP 9), where only an informational note about a future migration to Built-in Kotlin is printed and can be ignored.

> **This project uses [FVM](https://fvm.app/) to manage the Flutter version**: the root `.fvmrc` pins `3.35.7`. Use `fvm flutter ...` for all development and builds (e.g. `fvm flutter build ios --no-codesign --debug`) instead of the system-global `flutter`. Mixing Flutter versions alternately pollutes the `Flutter.framework` header cache and causes Xcode 26+ to repeatedly fail with PCH cache errors.

## Platform support

| Platform | Minimum version               | PAG SDK                          |
|----------|-------------------------------|----------------------------------|
| Android  | API 21 (Android 5.0)          | `com.tencent.tav:libpag:4.5.102` |
| iOS      | iOS 15 (Flutter 3.47 default) | `libpag 4.5.106`                 |

> The PAG SDK itself supports iOS 9+, but Flutter 3.47 projects default to iOS 15. Lower the plugin `platform` values if your project targets an older version.

## Installation

```yaml
dependencies:
  pag_flutter_plus: ^0.1.0
```

Run `flutter pub get`.

### Android

The plugin declares the PAG SDK dependency automatically. Make sure your app uses `mavenCentral()` (already the default in modern Flutter templates) and `minSdkVersion >= 21`.

Add the PAG keep rules to `android/app/proguard-rules.pro` if you enable minification:

```proguard
-keep class org.libpag.** {*;}
-keep class androidx.exifinterface.** {*;}
```

To use the enterprise edition instead, add the desired artifact to your app with a higher version constraint, for example:

```kotlin
dependencies {
    implementation("com.tencent.tav:libpag-enterprise:4.5.102")
}
```

and exclude the community artifact brought in by the plugin if necessary.

### iOS

Flutter 3.47 uses Swift Package Manager by default. The plugin's `Package.swift` already declares the `libpag` dependency, so no extra step is needed.

If your project uses CocoaPods, the plugin's podspec declares `s.dependency 'libpag', '4.5.106'`; just run `pod install` as usual.

**Deployment target issue on Xcode 27+**: Starting with Xcode 27.2, the minimum supported iOS deployment target is 15.0. The `libpag` pod declares `9.0` and the Flutter pod declares `13.0`, so device builds fail with an `IPHONEOS_DEPLOYMENT_TARGET` Target Integrity error. The `platform :ios, '15.0'` line at the top of the Podfile only constrains the Runner target, not the individual pods. Add the following to your app's `ios/Podfile` (the example app already includes it):

```ruby
post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
    target.build_configurations.each do |config|
      deployment_target = config.build_settings['IPHONEOS_DEPLOYMENT_TARGET']
      if deployment_target.nil? || deployment_target.to_f < 15.0
        config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
      end
    end
  end
end
```

Then run `pod install` (or `flutter clean && flutter run`). This only raises pods below 15.0 and never lowers targets that declare a higher version.

**Precompiled header (PCH) cache error on Xcode 26+**: If you see `File '.../Flutter.framework/Headers/FlutterAppDelegate.h has been modified since the precompiled header ... Runner-primary-Bridging-header.pch was built`, this is a [known Flutter issue](https://github.com/flutter/flutter/issues/176462) (Xcode 26+ enables Swift explicit modules and strictly validates precompiled headers; it errors out when Flutter engine headers change while the cache is stale). `flutter clean` alone does **not** remove Xcode caches, so the error may recur. Clean thoroughly:

```bash
flutter clean
rm -rf ~/Library/Developer/Xcode/DerivedData/Runner-<project-hash>   # the Runner-* segment from the error path
rm -rf ~/Library/Developer/Xcode/DerivedData/ModuleCache.noindex      # shared across projects, important
cd ios && pod deintegrate && pod install && cd ..
flutter run
```

To avoid it long-term: set Xcode → Settings → Locations → Derived Data to **Workspace-relative** so caches are isolated per project/Flutter version, or stay on a Flutter version with the official fix (newer versions add guided errors and automatic cleanup).

## Usage

### Asset

Add the file to `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/like.pag
```

```dart
final PagController controller = PagController();

PagView(
  controller: controller,
  asset: 'assets/like.pag',
  repeatCount: -1, // infinite
  onAnimationEnd: () => debugPrint('finished'),
  onError: (String message) => debugPrint(message),
)
```

### File path

```dart
PagView(
  controller: controller,
  path: '/data/user/0/.../animation.pag',
  autoPlay: false,
)
```

### Raw bytes

```dart
final Uint8List bytes = await File('like.pag').readAsBytes();

PagView(
  controller: controller,
  bytes: bytes,
)
```

### Playback control

```dart
await controller.play();
await controller.pause();
await controller.stop();
await controller.setProgress(0.5);
await controller.setRepeatCount(3);
await controller.setScaleMode(PagScaleMode.zoom);

final double progress = await controller.getProgress();
final int durationMicros = await controller.getDuration();
final bool playing = await controller.isPlaying();
final Uint8List? png = await controller.makeSnapshot();
```

Dispose the controller when it is no longer needed, after the widget has been removed from the tree.

## API

### `PagView`

| Parameter                            | Type                     | Default     | Description                                 |
|--------------------------------------|--------------------------|-------------|---------------------------------------------|
| `controller`                         | `PagController`          | required    | Controls this view; one controller per view |
| `path`                               | `String?`                | –           | Absolute path to a `.pag` file              |
| `asset`                              | `String?`                | –           | Flutter asset key                           |
| `bytes`                              | `Uint8List?`             | –           | Raw `.pag` bytes                            |
| `autoPlay`                           | `bool`                   | `true`      | Start playback after loading                |
| `repeatCount`                        | `int`                    | `1`         | `<= 0` means infinite                       |
| `scaleMode`                          | `PagScaleMode`           | `letterBox` | Content scaling rule                        |
| `cacheEnabled`                       | `bool?`                  | –           | Override PAG bitmap cache                   |
| `cacheScale`                         | `double?`                | –           | Override cache scale (0–1)                  |
| `maxFrameRate`                       | `double?`                | –           | Override max frame rate                     |
| `videoEnabled`                       | `bool?`                  | –           | Enable video layer rendering                |
| `useDiskCache`                       | `bool?`                  | –           | Enable disk cache                           |
| `reportAnimationUpdate`              | `bool`                   | `false`     | Emit per-frame progress callbacks           |
| `onAnimationStart/End/Repeat/Cancel` | `VoidCallback?`          | –           | Lifecycle callbacks                         |
| `onAnimationUpdate`                  | `void Function(double)?` | –           | Per-frame progress                          |
| `onError`                            | `void Function(String)?` | –           | Load / runtime errors                       |

### `PagController`

`play`, `pause`, `stop`, `setProgress`, `getProgress`, `getDuration`, `getCurrentFrame`, `isPlaying`, `setRepeatCount`, `getRepeatCount`, `setScaleMode`, `getScaleMode`, `makeSnapshot`, `flush`, `freeCache`, `setCacheEnabled`, `setCacheScale`, `setMaxFrameRate`, `setVideoEnabled`, `setUseDiskCache`, `setPath`.

## Limitations

- Android and iOS only; other platforms render an unsupported-platform message.
- Because this is a PlatformView, clipping/transforming the widget and reusing it in a large scrolling list are subject to the usual PlatformView constraints.
- `reportAnimationUpdate` sends a platform-channel message every frame; only enable it when Dart-side progress is needed.

## References

- PAG mobile integration: https://pag.io/docs/sdk.html#移动端接入
- Android API: https://pag.io/apis/android/reference/org/libpag/package-summary.html
- iOS API: https://pag.io/apis/ios/index.html
