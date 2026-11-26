package com.kinglive.kinglivepro

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    // live_auto_end_v1: start / stop the "end the live when the app is removed
    // from recent apps" service from Flutter.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "kinglive/live_end_on_swipe")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        val ok = LiveEndOnSwipeService.start(
                            applicationContext,
                            roomId    = call.argument<String>("room_id") ?: "",
                            endUrl    = call.argument<String>("end_url") ?: "",
                            token     = call.argument<String>("token") ?: "",
                            isVideo   = call.argument<Boolean>("is_video") ?: false,
                            timeoutMs = call.argument<Int>("timeout_ms") ?: 3000,
                            title     = call.argument<String>("title") ?: "",
                            body      = call.argument<String>("body") ?: "",
                        )
                        result.success(ok)
                    }
                    "updateToken" -> {
                        LiveEndOnSwipeService.updateToken(applicationContext, call.argument<String>("token") ?: "")
                        result.success(null)
                    }
                    "stop" -> {
                        LiveEndOnSwipeService.stop(applicationContext)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
