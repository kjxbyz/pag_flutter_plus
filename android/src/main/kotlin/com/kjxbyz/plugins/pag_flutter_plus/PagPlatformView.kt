package com.kjxbyz.plugins.pag_flutter_plus

import android.content.Context
import android.graphics.Bitmap
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.platform.PlatformView
import org.libpag.PAGView
import java.io.ByteArrayOutputStream

class PagPlatformView(
  context: Context,
  messenger: BinaryMessenger,
  params: Map<*, *>,
) : PlatformView,
  MethodChannel.MethodCallHandler,
  EventChannel.StreamHandler,
  PAGView.PAGViewListener {

  private val pagView = PAGView(context)
  private val controllerId = (params["controllerId"] as? Number)?.toInt() ?: -1
  private val reportUpdate = params["reportAnimationUpdate"] as? Boolean ?: false
  private val methodChannel =
    MethodChannel(messenger, "pag_flutter_plus/controller_$controllerId")
  private val eventChannel =
    EventChannel(messenger, "pag_flutter_plus/events_$controllerId")
  private val pendingEvents = mutableListOf<Map<String, Any?>>()
  private val mainHandler = Handler(Looper.getMainLooper())

  private var eventSink: EventChannel.EventSink? = null
  private var disposed = false

  init {
    methodChannel.setMethodCallHandler(this)
    eventChannel.setStreamHandler(this)
    pagView.addListener(this)

    applyConfig(params)
    val sourcePath = params["sourcePath"] as? String
    if (sourcePath != null && !pagView.setPath(sourcePath)) {
      sendError("Failed to load PAG file: $sourcePath")
    }

    if (params["autoPlay"] as? Boolean == true) {
      pagView.play()
    } else {
      pagView.flush()
    }
  }

  override fun getView(): android.view.View = pagView

  private fun applyConfig(params: Map<*, *>) {
    (params["repeatCount"] as? Number)?.toInt()?.let { pagView.setRepeatCount(it) }
    (params["scaleMode"] as? Number)?.toInt()?.let { pagView.setScaleMode(it) }
    (params["cacheEnabled"] as? Boolean)?.let { pagView.setCacheEnabled(it) }
    (params["cacheScale"] as? Number)?.toFloat()?.let { pagView.setCacheScale(it) }
    (params["maxFrameRate"] as? Number)?.toFloat()?.let { pagView.setMaxFrameRate(it) }
    (params["videoEnabled"] as? Boolean)?.let { pagView.setVideoEnabled(it) }
    (params["useDiskCache"] as? Boolean)?.let { pagView.setUseDiskCache(it) }
  }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    if (disposed) {
      result.error("PAG_VIEW_DISPOSED", "The PAG view has been disposed.", null)
      return
    }
    when (call.method) {
      "play" -> {
        pagView.play()
        result.success(null)
      }

      "pause" -> {
        pagView.pause()
        result.success(null)
      }

      "stop" -> {
        pagView.stop()
        result.success(null)
      }

      "setProgress" -> {
        val progress = call.argument<Double>("progress") ?: 0.0
        pagView.setProgress(progress.coerceIn(0.0, 1.0))
        result.success(null)
      }

      "getProgress" -> result.success(pagView.getProgress())

      "duration" -> result.success(pagView.duration())

      "currentFrame" -> result.success(pagView.currentFrame())

      "isPlaying" -> result.success(pagView.isPlaying)

      "setRepeatCount" -> {
        val count = call.argument<Int>("repeatCount") ?: 1
        pagView.setRepeatCount(count)
        result.success(null)
      }

      "repeatCount" -> result.success(pagView.repeatCount())

      "setScaleMode" -> {
        val mode = call.argument<Int>("scaleMode") ?: 2
        pagView.setScaleMode(mode)
        result.success(null)
      }

      "scaleMode" -> result.success(pagView.scaleMode())

      "makeSnapshot" -> result.success(snapshotPng())

      "flush" -> result.success(pagView.flush())

      "freeCache" -> {
        pagView.freeCache()
        result.success(null)
      }

      "setCacheEnabled" -> {
        pagView.setCacheEnabled(call.argument<Boolean>("enabled") ?: true)
        result.success(null)
      }

      "setCacheScale" -> {
        pagView.setCacheScale((call.argument<Double>("scale") ?: 1.0).toFloat())
        result.success(null)
      }

      "setMaxFrameRate" -> {
        pagView.setMaxFrameRate((call.argument<Double>("frameRate") ?: 60.0).toFloat())
        result.success(null)
      }

      "setVideoEnabled" -> {
        pagView.setVideoEnabled(call.argument<Boolean>("enabled") ?: true)
        result.success(null)
      }

      "setUseDiskCache" -> {
        pagView.setUseDiskCache(call.argument<Boolean>("enabled") ?: false)
        result.success(null)
      }

      "setPath" -> {
        val path = call.argument<String>("path")
        if (path == null) {
          result.error("INVALID_ARGUMENT", "path must not be null", null)
        } else {
          result.success(pagView.setPath(path))
        }
      }

      else -> result.notImplemented()
    }
  }

  private fun snapshotPng(): ByteArray? {
    val bitmap: Bitmap = pagView.makeSnapshot() ?: return null
    val stream = ByteArrayOutputStream()
    bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
    bitmap.recycle()
    return stream.toByteArray()
  }

  private fun runOnUiThread(block: () -> Unit) {
    if (Looper.myLooper() == Looper.getMainLooper()) {
      block()
    } else {
      mainHandler.post(block)
    }
  }

  private fun sendEvent(name: String, extra: Map<String, Any?> = emptyMap()) {
    val payload = mutableMapOf<String, Any?>("event" to name).also { it.putAll(extra) }
    runOnUiThread {
      val sink = eventSink
      if (sink == null) {
        pendingEvents.add(payload)
      } else {
        sink.success(payload)
      }
    }
  }

  private fun sendError(message: String) = sendEvent("error", mapOf("message" to message))

  override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
    runOnUiThread {
      eventSink = events
      pendingEvents.forEach { events?.success(it) }
      pendingEvents.clear()
    }
  }

  override fun onCancel(arguments: Any?) {
    runOnUiThread {
      eventSink = null
      pendingEvents.clear()
    }
  }

  override fun onAnimationStart(view: PAGView?) = sendEvent("start")

  override fun onAnimationEnd(view: PAGView?) = sendEvent("end")

  override fun onAnimationRepeat(view: PAGView?) = sendEvent("repeat")

  override fun onAnimationCancel(view: PAGView?) = sendEvent("cancel")

  override fun onAnimationUpdate(view: PAGView?) {
    if (reportUpdate) {
      sendEvent("update", mapOf("progress" to pagView.getProgress()))
    }
  }

  override fun dispose() {
    if (disposed) {
      return
    }
    disposed = true
    pagView.removeListener(this)
    pagView.stop()
    pagView.freeCache()
    eventChannel.setStreamHandler(null)
    methodChannel.setMethodCallHandler(null)
  }
}
