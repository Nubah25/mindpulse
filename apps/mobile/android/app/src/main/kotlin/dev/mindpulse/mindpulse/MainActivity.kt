package dev.mindpulse.mindpulse

import android.app.NotificationManager
import android.content.Context
import android.media.AudioManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Games start muted when the phone is on silent, vibrate or Do Not Disturb (read-only; no permission needed).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mindpulse/device_sound").setMethodCallHandler { call, result ->
            if (call.method == "isSilent") result.success(isSilent()) else result.notImplemented()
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
