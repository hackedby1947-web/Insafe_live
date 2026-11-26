package com.kinglive.kinglivepro

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.util.Log
import java.net.HttpURLConnection
import java.net.URL

/**
 * live_auto_end_v1: while the HOST is live, this foreground service runs.
 * When the user removes the app from the recent apps (swipe the card away or
 * "Clear all"), Android calls onTaskRemoved() (the service is declared with
 * stopWithTask="false"). Then the live is ended from NATIVE code with the same
 * existing request the End Live button uses (POST /rooms/{id}/end), because
 * the Flutter engine may already be gone.
 *
 * Minimizing / switching apps / locking the phone does NOT call
 * onTaskRemoved — nothing happens then.
 *
 * Saved data (app-private SharedPreferences, cleared when the live ends
 * normally, on logout and after use): room id, end URL, auth token, type.
 */
class LiveEndOnSwipeService : Service() {

    companion object {
        private const val TAG = "LiveAutoEnd"
        private const val PREFS = "live_end_on_swipe"
        private const val ACTION_START = "com.kinglive.kinglivepro.LIVE_END_ON_SWIPE_START"
        private const val CHANNEL_ID = "king_live_channel"   // same channel the live notification uses
        private const val NOTIFICATION_ID = 1002

        @Volatile private var running = false

        /** Save the live and start the service (no duplicate start). */
        fun start(ctx: Context, roomId: String, endUrl: String, token: String, isVideo: Boolean,
                  timeoutMs: Int, title: String, body: String): Boolean {
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString("room_id", roomId)
                .putString("end_url", endUrl)
                .putString("token", token)
                .putBoolean("is_video", isVideo)
                .putInt("timeout_ms", timeoutMs)
                .putString("title", title)
                .putString("body", body)
                .commit()
            if (running) return true
            return try {
                val i = Intent(ctx, LiveEndOnSwipeService::class.java).setAction(ACTION_START)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) ctx.startForegroundService(i) else ctx.startService(i)
                true
            } catch (e: Exception) {
                debugLog(ctx, "start failed: ${e.javaClass.simpleName}")
                false
            }
        }

        /** A refreshed auth token (only while a live is saved). */
        fun updateToken(ctx: Context, token: String) {
            val prefs = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            if (prefs.getString("room_id", null).isNullOrEmpty()) return
            prefs.edit().putString("token", token).apply()
        }

        /** The live ended normally / logout: forget everything, stop. */
        fun stop(ctx: Context) {
            ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().clear().commit()
            if (running) {
                try { ctx.stopService(Intent(ctx, LiveEndOnSwipeService::class.java)) } catch (_: Exception) {}
            }
        }

        private fun debugLog(ctx: Context, msg: String) {
            if ((ctx.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0) Log.i(TAG, msg)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val roomId = prefs.getString("room_id", null)
        // startForegroundService() requires startForeground() promptly — even
        // when we stop again right away.
        val started = goForeground(prefs.getBoolean("is_video", false),
            prefs.getString("title", null), prefs.getString("body", null))
        if (!started || intent?.action != ACTION_START || roomId.isNullOrEmpty()) {
            // e.g. a restart after a crash: no live saved → end nothing, stop.
            debugLog(this, "no live saved → stop")
            stopSelfNow()
            return START_NOT_STICKY
        }
        running = true
        debugLog(this, "watching live (task removal ends it)")
        return START_NOT_STICKY // never restarted by the system
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        val prefs = getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val roomId  = prefs.getString("room_id", null)
        val url     = prefs.getString("end_url", null)
        val token   = prefs.getString("token", null)
        val timeout = prefs.getInt("timeout_ms", 3000).coerceIn(1000, 10000)
        // forget the live first: a second removal / restart never sends again
        prefs.edit().clear().commit()
        if (!roomId.isNullOrEmpty() && !url.isNullOrEmpty() && !token.isNullOrEmpty()) {
            val t = Thread { sendEnd(url, token, timeout) }
            t.start()
            try { t.join(timeout.toLong() * 2 + 500) } catch (_: InterruptedException) {}
        }
        stopSelfNow()
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        running = false
        super.onDestroy()
    }

    /** The existing End Live request, plus reason=task_removed (added field). */
    private fun sendEnd(url: String, token: String, timeoutMs: Int) {
        var c: HttpURLConnection? = null
        try {
            c = URL(url).openConnection() as HttpURLConnection
            c.requestMethod = "POST"
            c.connectTimeout = timeoutMs
            c.readTimeout = timeoutMs
            c.doOutput = true
            c.setRequestProperty("Authorization", "Bearer $token")
            c.setRequestProperty("Accept", "application/json")
            c.setRequestProperty("Content-Type", "application/json")
            c.outputStream.use { it.write("{\"reason\":\"task_removed\",\"no_extend\":1}".toByteArray()) }
            debugLog(this, "end request status=${c.responseCode}")
        } catch (e: Exception) {
            // no internet / timeout: the server's existing timeout logic ends it
            debugLog(this, "end request failed: ${e.javaClass.simpleName}")
        } finally {
            try { c?.disconnect() } catch (_: Exception) {}
        }
    }

    private fun stopSelfNow() {
        running = false
        try {
            removeForeground()
        } catch (_: Exception) {}
        stopSelf()
    }

    @Suppress("DEPRECATION")
    private fun removeForeground() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) stopForeground(STOP_FOREGROUND_REMOVE)
        else stopForeground(true)
    }

    /** Foreground with microphone (audio) or camera+microphone (video),
     *  only the types whose permission is granted (Android 14 rule). */
    private fun goForeground(isVideo: Boolean, title: String?, body: String?): Boolean {
        return try {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && nm.getNotificationChannel(CHANNEL_ID) == null) {
                nm.createNotificationChannel(NotificationChannel(
                    CHANNEL_ID, "King Live Pro", NotificationManager.IMPORTANCE_LOW).apply {
                    description = "Keeps your live stream active in background"
                })
            }
            val open = packageManager.getLaunchIntentForPackage(packageName)
            val pi = open?.let {
                PendingIntent.getActivity(this, 0, it,
                    PendingIntent.FLAG_UPDATE_CURRENT or
                        (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0))
            }
            @Suppress("DEPRECATION")
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                Notification.Builder(this, CHANNEL_ID) else Notification.Builder(this)
            val notification = builder
                .setSmallIcon(applicationInfo.icon)
                .setContentTitle(title ?: "🔴 You are live!")
                .setContentText(body ?: "Tap to return to the stream")
                .setOngoing(true)
                .apply { if (pi != null) setContentIntent(pi) }
                .build()

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                var types = 0
                if (granted(Manifest.permission.RECORD_AUDIO)) types = types or ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
                if (isVideo && granted(Manifest.permission.CAMERA)) types = types or ServiceInfo.FOREGROUND_SERVICE_TYPE_CAMERA
                if (types == 0) {
                    debugLog(this, "no mic/camera permission → not started")
                    // must still satisfy startForegroundService(); then stop
                    if (Build.VERSION.SDK_INT < 34) startForeground(NOTIFICATION_ID, notification)
                    return false
                }
                startForeground(NOTIFICATION_ID, notification, types)
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            true
        } catch (e: Exception) {
            debugLog(this, "startForeground failed: ${e.javaClass.simpleName}")
            false
        }
    }

    private fun granted(p: String) =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            checkSelfPermission(p) == PackageManager.PERMISSION_GRANTED
}
