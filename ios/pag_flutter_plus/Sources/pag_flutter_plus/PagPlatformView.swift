import CoreImage
import Flutter
import UIKit
import libpag

final class PagPlatformView: NSObject, FlutterPlatformView, PAGViewListener, FlutterStreamHandler {
  private let pagView: PAGView
  private let methodChannel: FlutterMethodChannel
  private let eventChannel: FlutterEventChannel
  private let reportUpdate: Bool

  private var eventSink: FlutterEventSink?
  private var pendingEvents: [[String: Any]] = []
  private var disposed = false

  init(frame: CGRect, messenger: FlutterBinaryMessenger, params: [String: Any]) {
    let controllerId = (params["controllerId"] as? NSNumber)?.int64Value ?? -1
    self.pagView = PAGView(frame: frame)
    self.methodChannel = FlutterMethodChannel(
      name: "pag_flutter_plus/controller_\(controllerId)",
      binaryMessenger: messenger
    )
    self.eventChannel = FlutterEventChannel(
      name: "pag_flutter_plus/events_\(controllerId)",
      binaryMessenger: messenger
    )
    self.reportUpdate = (params["reportAnimationUpdate"] as? Bool) ?? false

    super.init()

    methodChannel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result: result)
    }
    eventChannel.setStreamHandler(self)
    pagView.add(self)

    applyConfig(params)
    if let sourcePath = params["sourcePath"] as? String, !pagView.setPath(sourcePath) {
      sendError("Failed to load PAG file: \(sourcePath)")
    }

    if (params["autoPlay"] as? Bool) == true {
      pagView.play()
    } else {
      pagView.flush()
    }
  }

  deinit {
    pagView.remove(self)
    pagView.stop()
    pagView.freeCache()
    eventChannel.setStreamHandler(nil)
    methodChannel.setMethodCallHandler(nil)
  }

  func view() -> UIView {
    pagView
  }

  // MARK: - Configuration

  private func applyConfig(_ params: [String: Any]) {
    if let value = intValue(params["repeatCount"]) {
      pagView.setRepeatCount(Int32(value))
    }
    if let value = intValue(params["scaleMode"]) {
      pagView.setScaleMode(scaleMode(from: value))
    }
    if let value = params["cacheEnabled"] as? Bool {
      pagView.setCacheEnabled(value)
    }
    if let value = doubleValue(params["cacheScale"]) {
      pagView.setCacheScale(Float(value))
    }
    if let value = doubleValue(params["maxFrameRate"]) {
      pagView.setMaxFrameRate(Float(value))
    }
    if let value = params["videoEnabled"] as? Bool {
      pagView.setVideoEnabled(value)
    }
    if let value = params["useDiskCache"] as? Bool {
      pagView.setUseDiskCache(value)
    }
  }

  private func scaleMode(from value: Int) -> PAGScaleMode {
    switch value {
    case 0: return PAGScaleModeNone
    case 1: return PAGScaleModeStretch
    case 2: return PAGScaleModeLetterBox
    case 3: return PAGScaleModeZoom
    default: return PAGScaleModeLetterBox
    }
  }

  private func scaleValue(from mode: PAGScaleMode) -> Int {
    switch mode {
    case PAGScaleModeNone: return 0
    case PAGScaleModeStretch: return 1
    case PAGScaleModeLetterBox: return 2
    case PAGScaleModeZoom: return 3
    default: return 2
    }
  }

  private func intValue(_ value: Any?) -> Int? {
    (value as? NSNumber)?.intValue
  }

  private func doubleValue(_ value: Any?) -> Double? {
    (value as? NSNumber)?.doubleValue
  }

  // MARK: - Method channel

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard !disposed else {
      result(
        FlutterError(
          code: "PAG_VIEW_DISPOSED",
          message: "The PAG view has been disposed.",
          details: nil
        )
      )
      return
    }

    let args = call.arguments as? [String: Any] ?? [:]

    switch call.method {
    case "play":
      pagView.play()
      result(nil)
    case "pause":
      pagView.pause()
      result(nil)
    case "stop":
      pagView.stop()
      result(nil)
    case "setProgress":
      let progress = doubleValue(args["progress"]) ?? 0
      pagView.setProgress(min(max(progress, 0), 1))
      result(nil)
    case "getProgress":
      result(pagView.getProgress())
    case "duration":
      result(pagView.duration())
    case "currentFrame":
      result(pagView.currentFrame())
    case "isPlaying":
      result(pagView.isPlaying)
    case "setRepeatCount":
      pagView.setRepeatCount(Int32(intValue(args["repeatCount"]) ?? 1))
      result(nil)
    case "repeatCount":
      result(Int(pagView.repeatCount()))
    case "setScaleMode":
      pagView.setScaleMode(scaleMode(from: intValue(args["scaleMode"]) ?? 2))
      result(nil)
    case "scaleMode":
      result(scaleValue(from: pagView.scaleMode()))
    case "makeSnapshot":
      result(snapshotPng())
    case "flush":
      result(pagView.flush())
    case "freeCache":
      pagView.freeCache()
      result(nil)
    case "setCacheEnabled":
      pagView.setCacheEnabled((args["enabled"] as? Bool) ?? true)
      result(nil)
    case "setCacheScale":
      pagView.setCacheScale(Float(doubleValue(args["scale"]) ?? 1))
      result(nil)
    case "setMaxFrameRate":
      pagView.setMaxFrameRate(Float(doubleValue(args["frameRate"]) ?? 60))
      result(nil)
    case "setVideoEnabled":
      pagView.setVideoEnabled((args["enabled"] as? Bool) ?? true)
      result(nil)
    case "setUseDiskCache":
      pagView.setUseDiskCache((args["enabled"] as? Bool) ?? false)
      result(nil)
    case "setPath":
      guard let path = args["path"] as? String else {
        result(
          FlutterError(
            code: "INVALID_ARGUMENT",
            message: "path must not be null",
            details: nil
          )
        )
        return
      }
      result(pagView.setPath(path))
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func snapshotPng() -> Data? {
    let unmanagedBuffer = pagView.makeSnapshot()
    guard let pixelBuffer = unmanagedBuffer?.takeUnretainedValue() else {
      return nil
    }
    let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
    let context = CIContext(options: nil)
    guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else {
      return nil
    }
    return UIImage(cgImage: cgImage).pngData()
  }

  // MARK: - Events

  private func runOnMain(_ block: @escaping () -> Void) {
    if Thread.isMainThread {
      block()
    } else {
      DispatchQueue.main.async(execute: block)
    }
  }

  private func sendEvent(_ name: String, extra: [String: Any] = [:]) {
    var payload: [String: Any] = ["event": name]
    payload.merge(extra) { _, new in new }
    runOnMain { [weak self] in
      guard let self = self else { return }
      if let sink = self.eventSink {
        sink(payload)
      } else {
        self.pendingEvents.append(payload)
      }
    }
  }

  private func sendError(_ message: String) {
    sendEvent("error", extra: ["message": message])
  }

  func onListen(
    withArguments arguments: Any?,
    eventSink sink: @escaping FlutterEventSink
  ) -> FlutterError? {
    runOnMain { [weak self] in
      guard let self = self else { return }
      self.eventSink = sink
      self.pendingEvents.forEach { sink($0) }
      self.pendingEvents.removeAll()
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    runOnMain { [weak self] in
      self?.eventSink = nil
    }
    return nil
  }

  func onAnimationStart(_ pagView: PAGView!) {
    sendEvent("start")
  }

  func onAnimationEnd(_ pagView: PAGView!) {
    sendEvent("end")
  }

  func onAnimationCancel(_ pagView: PAGView!) {
    sendEvent("cancel")
  }

  func onAnimationRepeat(_ pagView: PAGView!) {
    sendEvent("repeat")
  }

  func onAnimationUpdate(_ pagView: PAGView!) {
    if reportUpdate {
      sendEvent("update", extra: ["progress": pagView.getProgress()])
    }
  }
}
