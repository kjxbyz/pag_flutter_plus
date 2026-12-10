import Flutter
import UIKit

/// Entry point of the pag_flutter_plus iOS plugin.
public class PagFlutterPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let factory = PagPlatformViewFactory(messenger: registrar.messenger())
    registrar.register(factory, withId: "pag_flutter_plus/view")
  }
}
