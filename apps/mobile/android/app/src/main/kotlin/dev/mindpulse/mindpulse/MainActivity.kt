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
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

// AudioServiceActivity: a FlutterActivity that shares its engine with the music service (background play).
class MainActivity : AudioServiceActivity() {
    // On the application, not this screen: the engine (and the music) can outlive the activity.
    private val noisyReceivers = mutableMapOf<String, BroadcastReceiver>()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Headphones unplugged (or Bluetooth dropped): the voice journal and the music each pause.
        for (name in listOf("mindpulse/audio_noisy", "mindpulse/music_noisy")) noisyChannel(flutterEngine, name)
        // Games start muted when the phone is on silent, vibrate or Do Not Disturb (read-only; no permission needed).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mindpulse/device_sound").setMethodCallHandler { call, result ->
            if (call.method == "isSilent") result.success(isSilent()) else result.notImplemented()
        }
        // In-app updates for the APK we publish (see AppUpdater).
        AppUpdater.register(this, flutterEngine.dartExecutor.binaryMessenger)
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

    private fun noisyChannel(flutterEngine: FlutterEngine, name: String) {
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, name).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                noisyReceivers.remove(name)?.let { runCatching { applicationContext.unregisterReceiver(it) } }
                val receiver = object : BroadcastReceiver() {
                    override fun onReceive(context: Context?, intent: Intent?) {
                        if (intent?.action == AudioManager.ACTION_AUDIO_BECOMING_NOISY) events.success(null)
                    }
                }
                noisyReceivers[name] = receiver
                val filter = IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) applicationContext.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
                else applicationContext.registerReceiver(receiver, filter)
            }

            override fun onCancel(arguments: Any?) {
                noisyReceivers.remove(name)?.let { runCatching { applicationContext.unregisterReceiver(it) } }
            }
        })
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
