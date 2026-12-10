package com.kjxbyz.plugins.pag_flutter_plus

import io.flutter.embedding.engine.plugins.FlutterPlugin

/// Entry point of the pag_flutter_plus Android plugin.
class PagFlutterPlugin : FlutterPlugin {
  override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    binding.platformViewRegistry.registerViewFactory(
      VIEW_TYPE,
      PagPlatformViewFactory(binding.binaryMessenger),
    )
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) = Unit

  companion object {
    private const val VIEW_TYPE = "pag_flutter_plus/view"
  }
}
