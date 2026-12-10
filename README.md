# pag_flutter_plus

**中文** | [English](README_EN.md)

用于在 Android 和 iOS 上渲染 [腾讯 PAG](https://pag.io/) 动效的 Flutter 插件。

插件通过 PlatformView 嵌入原生 `PAGView`，解码、GPU 渲染和播放循环全部由 PAG SDK 负责；Dart 侧暴露 `PagView` 组件和 `PagController` 控制器，用于加载素材和控制播放。

## 功能特性

- 支持 Flutter asset、设备绝对路径、内存字节三种素材来源
- 播放 / 暂停 / 停止 / 进度跳转 / 循环次数 / 缩放模式
- 当前帧快照（PNG 字节）
- 动画生命周期回调（开始 / 结束 / 循环 / 取消）
- 渲染参数配置：位图缓存、缓存缩放、最大帧率、视频图层、磁盘缓存
- 内置 PAG SDK 依赖（社区版）

## 环境要求

| 项          | 要求                        |
|-------------|-----------------------------|
| Flutter     | >= 3.35.0                   |
| Dart        | >= 3.9.0                    |
| Android     | Gradle 8.x+，AGP 8.x+ / 9.x |
| iOS         | Xcode 15+                   |

插件在 Android 端显式应用 Kotlin Gradle Plugin（KGP），以兼容 Flutter 3.35 起的工程；在 Flutter 3.47（AGP 9）下构建正常，仅会打印一条关于未来迁移到 Built-in Kotlin 的提示，可忽略。

> **本项目使用 [FVM](https://fvm.app/) 管理 Flutter 版本**：根目录 `.fvmrc` 锁定 `3.35.7`。开发/构建请统一使用 `fvm flutter ...`（如 `fvm flutter build ios --no-codesign --debug`），不要用系统全局的 `flutter`。混用不同 Flutter 版本会交替污染 `Flutter.framework` 头文件缓存，导致 Xcode 26+ 反复报 PCH 缓存错误。

## 平台支持

| 平台    | 最低版本                    | PAG SDK                          |
|---------|-----------------------------|----------------------------------|
| Android | API 21（Android 5.0）       | `com.tencent.tav:libpag:4.5.102` |
| iOS     | iOS 15（Flutter 3.47 默认） | `libpag 4.5.106`                 |

> PAG SDK 本身支持 iOS 9+，但 Flutter 3.47 工程默认部署目标为 iOS 15。若你的工程需要支持更低版本，请相应下调插件 `platform` 配置。

## 安装

```yaml
dependencies:
  pag_flutter_plus: ^0.1.0
```

执行 `flutter pub get`。

### Android

插件已自动声明 PAG SDK 依赖。请确保主工程使用 `mavenCentral()`（新版 Flutter 模板默认已配置），且 `minSdkVersion >= 21`。

如果启用了代码混淆，请在 `android/app/proguard-rules.pro` 中添加 PAG 的保留规则：

```proguard
-keep class org.libpag.** {*;}
-keep class androidx.exifinterface.** {*;}
```

如需使用企业版，可在主工程中以更高版本约束声明对应 artifact，例如：

```kotlin
dependencies {
    implementation("com.tencent.tav:libpag-enterprise:4.5.102")
}
```

必要时排除插件带入的社区版依赖。

### iOS

Flutter 3.47 默认使用 Swift Package Manager。插件的 `Package.swift` 已声明 `libpag` 依赖，无需额外操作。

如果工程使用 CocoaPods，插件的 podspec 已声明 `s.dependency 'libpag', '4.5.106'`，正常执行 `pod install` 即可。

**Xcode 27+ 的部署目标问题**：Xcode 27.2 起，最低支持 iOS 15.0。而 `libpag` pod 声明 `9.0`、Flutter pod 声明 `13.0`，真机编译时 Pods 工程会报 `IPHONEOS_DEPLOYMENT_TARGET` 低于 15.0 的 Target Integrity 错误。Podfile 顶部的 `platform :ios, '15.0'` 只约束 Runner 主工程，不会覆盖各 pod 子 target，需要在 `post_install` 中统一提升。请在宿主工程的 `ios/Podfile` 中加入（example 工程已内置该配置）：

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

修改后执行 `pod install`（或 `flutter clean && flutter run`）。该配置仅提升低于 15.0 的 pod，不会降低已声明更高版本的目标。

**Xcode 26+ 的预编译头（PCH）缓存错误**：如果报 `File '.../Flutter.framework/Headers/FlutterAppDelegate.h has been modified since the precompiled header ... Runner-primary-Bridging-header.pch was built`，这是 [Flutter 的已知问题](https://github.com/flutter/flutter/issues/176462)（Xcode 26+ 启用 Swift explicit modules，严格校验预编译头；当 Flutter 引擎头文件变化而缓存未失效时直接报错）。单纯 `flutter clean` **不会**删除 Xcode 缓存，可能反复出现。彻底清理方式：

```bash
flutter clean
rm -rf ~/Library/Developer/Xcode/DerivedData/Runner-<项目哈希>   # 报错路径里 DerivedData/Runner-* 那一段
rm -rf ~/Library/Developer/Xcode/DerivedData/ModuleCache.noindex   # 跨项目共享，关键
cd ios && pod deintegrate && pod install && cd ..
flutter run
```

长期避免：在 Xcode → Settings → Locations → Derived Data 改为 **Workspace-relative**，让不同项目/Flutter 版本的缓存互不污染；或保持在包含官方修复的 Flutter 版本（该问题在较新版本中已做引导式提示与自动清理）。

## 使用方式

### 加载 Flutter asset

先在 `pubspec.yaml` 中声明素材：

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
  repeatCount: -1, // 无限循环
  onAnimationEnd: () => debugPrint('播放结束'),
  onError: (String message) => debugPrint(message),
)
```

### 加载设备文件路径

```dart
PagView(
  controller: controller,
  path: '/data/user/0/.../animation.pag',
  autoPlay: false,
)
```

### 加载内存字节

```dart
final Uint8List bytes = await File('like.pag').readAsBytes();

PagView(
  controller: controller,
  bytes: bytes,
)
```

### 播放控制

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

在 `PagView` 从组件树移除之后，不再需要控制器时调用 `controller.dispose()`。

## API

### `PagView`

| 参数                                 | 类型                     | 默认值      | 说明                               |
|--------------------------------------|--------------------------|-------------|------------------------------------|
| `controller`                         | `PagController`          | 必填        | 控制该视图，一个控制器对应一个视图 |
| `path`                               | `String?`                | –           | `.pag` 文件绝对路径                |
| `asset`                              | `String?`                | –           | Flutter asset 路径                 |
| `bytes`                              | `Uint8List?`             | –           | `.pag` 原始字节                    |
| `autoPlay`                           | `bool`                   | `true`      | 加载完成后自动播放                 |
| `repeatCount`                        | `int`                    | `1`         | `<= 0` 表示无限循环                |
| `scaleMode`                          | `PagScaleMode`           | `letterBox` | 内容缩放规则                       |
| `cacheEnabled`                       | `bool?`                  | –           | 覆盖 PAG 位图缓存开关              |
| `cacheScale`                         | `double?`                | –           | 覆盖缓存缩放比例（0–1）            |
| `maxFrameRate`                       | `double?`                | –           | 覆盖最大帧率                       |
| `videoEnabled`                       | `bool?`                  | –           | 是否渲染视频图层                   |
| `useDiskCache`                       | `bool?`                  | –           | 是否启用磁盘缓存                   |
| `reportAnimationUpdate`              | `bool`                   | `false`     | 是否逐帧回调进度                   |
| `onAnimationStart/End/Repeat/Cancel` | `VoidCallback?`          | –           | 生命周期回调                       |
| `onAnimationUpdate`                  | `void Function(double)?` | –           | 逐帧进度                           |
| `onError`                            | `void Function(String)?` | –           | 加载 / 运行时错误                  |

### `PagController`

`play`、`pause`、`stop`、`setProgress`、`getProgress`、`getDuration`、`getCurrentFrame`、`isPlaying`、`setRepeatCount`、`getRepeatCount`、`setScaleMode`、`getScaleMode`、`makeSnapshot`、`flush`、`freeCache`、`setCacheEnabled`、`setCacheScale`、`setMaxFrameRate`、`setVideoEnabled`、`setUseDiskCache`、`setPath`。

## 限制说明

- 目前仅支持 Android 和 iOS，其他平台会显示不支持提示。
- 由于采用 PlatformView，对组件进行裁剪、变换或在长列表中复用时，受 PlatformView 本身的平台限制约束。
- `reportAnimationUpdate` 会每帧发送一次平台通道消息，仅在 Dart 侧确实需要进度时再开启。

## 参考文档

- PAG 移动端接入：https://pag.io/docs/sdk.html#移动端接入
- Android API：https://pag.io/apis/android/reference/org/libpag/package-summary.html
- iOS API：https://pag.io/apis/ios/index.html
