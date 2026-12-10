# pag_flutter_plus 示例工程

本工程用于演示 `pag_flutter_plus` 插件的基本用法，素材为 PAG 官方示例 `assets/like.pag`。

## 运行

```bash
flutter pub get
flutter run
```

需连接 Android 或 iOS 真机 / 模拟器。示例依赖通过相对路径 `path: ../` 引用插件本体。

## 演示内容

- 加载 Flutter asset 中的 `.pag` 文件并无限循环播放
- 动画开始 / 结束 / 循环 / 取消 / 逐帧进度回调
- 播放、暂停、停止、进度拖动
- 当前帧快照并显示 PNG 图片
- 查询动画时长

入口文件：`lib/main.dart`。

更多接入说明请查看插件根目录的 [README.md](../README.md)。
