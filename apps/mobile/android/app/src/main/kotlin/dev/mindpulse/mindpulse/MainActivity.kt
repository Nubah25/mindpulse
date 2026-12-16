package dev.mindpulse.mindpulse

import android.app.NotificationManager
import android.app.WallpaperManager
import android.graphics.BitmapFactory
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var noisyReceiver: BroadcastReceiver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Voice journal: headphones unplugged (or Bluetooth dropped) -> the app pauses the voice note.
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "mindpulse/audio_noisy").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                noisyReceiver = object : BroadcastReceiver() {
                    override fun onReceive(context: Context?, intent: Intent?) {
                        if (intent?.action == AudioManager.ACTION_AUDIO_BECOMING_NOISY) events.success(null)
                    }
                }
                val filter = IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) registerReceiver(noisyReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
                else registerReceiver(noisyReceiver, filter)
            }

            override fun onCancel(arguments: Any?) {
                noisyReceiver?.let { runCatching { unregisterReceiver(it) } }
                noisyReceiver = null
            }
        })
        // Games start muted when the phone is on silent, vibrate or Do Not Disturb (read-only; no permission needed).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mindpulse/device_sound").setMethodCallHandler { call, result ->
            if (call.method == "isSilent") result.success(isSilent()) else result.notImplemented()
        }
        // MoodCanvas: "Set as wallpaper" for a finished picture (SET_WALLPAPER is a normal permission).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mindpulse/wallpaper").setMethodCallHandler { call, result ->
            if (call.method != "setWallpaper") return@setMethodCallHandler result.notImplemented()
            val png = call.argument<ByteArray>("png")
            if (png == null) return@setMethodCallHandler result.success(false)
            Thread {
                val ok = try {
                    val bitmap = BitmapFactory.decodeByteArray(png, 0, png.size)
                    if (bitmap == null) false else {
                        WallpaperManager.getInstance(applicationContext).setBitmap(bitmap)
                        true
                    }
                } catch (e: Exception) {
                    false
                }
                runOnUiThread { result.success(ok) }
            }.start()
        }
    }

    private fun isSilent(): Boolean {
        val audio = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        if (audio != null && audio.ringerMode != AudioManager.RINGER_MODE_NORMAL) return true
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val notifications = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            if (notifications != null && notifications.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL) return true
        }
        return false
    }
}
