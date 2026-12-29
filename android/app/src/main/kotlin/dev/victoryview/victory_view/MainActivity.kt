package dev.victoryview.victory_view

import io.flutter.embedding.android.FlutterActivity

import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    private var pending: Pair<String, MethodChannel.Result>? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "victory_view/activity/v1")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "supported" -> result.success(Build.VERSION.SDK_INT >= 37)
                    "end" -> {
                        stopService(Intent(this, TrackingService::class.java))
                        result.success(null)
                    }
                    "start", "update" -> {
                        val payload = JSONObject(call.arguments as Map<*, *>).toString()
                        if (call.method == "start") requestStart(payload, result)
                        else update(payload, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun requestStart(payload: String, result: MethodChannel.Result) {
        val permission = "android.permission.POST_NOTIFICATIONS"
        if (checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED) {
            start(payload, result)
        } else if (pending == null) {
            pending = payload to result
            requestPermissions(arrayOf(permission), 71)
        } else result.error("pending", "Waiting for permission", null)
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code != 71) return
        val (payload, reply) = pending ?: return
        pending = null
        if (results.firstOrNull() == PackageManager.PERMISSION_GRANTED) start(payload, reply)
        else reply.error("denied", "Notifications are disabled", null)
    }

    private fun start(payload: String, result: MethodChannel.Result) {
        try {
            startForegroundService(Intent(this, TrackingService::class.java).putExtra("ticket", payload))
            result.success(null)
        } catch (e: Exception) { result.error("start", e.message, null) }
    }

    private fun update(payload: String, result: MethodChannel.Result) {
        try {
            if (!TrackingService.running) result.error("stopped", "Restart lock screen tracking", null)
            else {
                TicketNotification(this).update(payload)
                result.success(null)
            }
        } catch (e: Exception) { result.error("update", e.message, null) }
    }
}
