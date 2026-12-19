package dev.mindpulse.mindpulse

import android.app.Activity
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

/** Hands a downloaded update to Android's installer (its own class, so it never clashes with a plugin's provider). */
class UpdateFileProvider : FileProvider()

/**
 * In-app updates for the APK we publish ourselves (not on Google Play).
 *
 * The app downloads the new APK into cache/updates/. Before Android's installer is opened, this checks that the
 * file is exactly the one published (SHA-256), is MindPulse, is a newer build, and is signed with the SAME key as
 * the installed app. Only a same-key update installs over the app; Android then keeps all its data (account,
 * Safe Box, playlists, settings). The person always confirms the install in Android's own dialog.
 */
object AppUpdater {
    fun register(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, "mindpulse/updater").setMethodCallHandler { call, result ->
            when (call.method) {
                "versionCode" -> result.success(versionCode(activity.packageManager.getPackageInfo(activity.packageName, 0)))
                "canInstall" -> result.success(canInstall(activity))
                "openInstallSettings" -> {
                    openInstallSettings(activity)
                    result.success(null)
                }
                "install" -> {
                    val path = call.argument<String>("path")
                    val sha256 = call.argument<String>("sha256")
                    if (path == null) return@setMethodCallHandler result.success("bad_file")
                    // Hashing ~75 MB takes a moment: off the main thread.
                    Thread {
                        val outcome = try {
                            install(activity, File(path), sha256)
                        } catch (e: Exception) {
                            "error"
                        }
                        activity.runOnUiThread { result.success(outcome) }
                    }.start()
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun versionCode(info: PackageInfo): Long =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.longVersionCode else @Suppress("DEPRECATION") info.versionCode.toLong()

    private fun canInstall(activity: Activity): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O || activity.packageManager.canRequestPackageInstalls()

    /** Android 8+: "Allow from this source" for MindPulse, asked once. */
    private fun openInstallSettings(activity: Activity) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        activity.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${activity.packageName}")))
    }

    private fun sha256Of(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buf = ByteArray(1 shl 16)
            while (true) {
                val n = input.read(buf)
                if (n < 0) break
                digest.update(buf, 0, n)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

    @Suppress("DEPRECATION")
    private fun signerDigests(pm: PackageManager, info: PackageInfo?): Set<String>? {
        if (info == null) return null
        val sigs = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val s = info.signingInfo ?: return null
            if (s.hasMultipleSigners()) s.apkContentsSigners else s.signingCertificateHistory
        } else info.signatures
        if (sigs == null || sigs.isEmpty()) return null
        val md = MessageDigest.getInstance("SHA-256")
        return sigs.map { sig -> md.digest(sig.toByteArray()).joinToString("") { "%02x".format(it) } }.toSet()
    }

    @Suppress("DEPRECATION")
    private fun install(activity: Activity, file: File, sha256: String?): String {
        if (!file.isFile || file.length() == 0L) return "bad_file"
        if (sha256 != null && sha256.isNotBlank() && !sha256Of(file).equals(sha256.trim(), ignoreCase = true)) {
            file.delete()
            return "bad_checksum"
        }
        val pm = activity.packageManager
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) PackageManager.GET_SIGNING_CERTIFICATES else PackageManager.GET_SIGNATURES
        val archive = pm.getPackageArchiveInfo(file.path, flags) ?: return "bad_file"
        if (archive.packageName != activity.packageName) return "bad_file"
        val installed = pm.getPackageInfo(activity.packageName, flags)
        if (versionCode(archive) <= versionCode(installed)) return "not_newer"
        // Same signing key, or Android would refuse it (and the only way out would be uninstalling, losing data).
        val theirs = signerDigests(pm, archive)
        val ours = signerDigests(pm, installed)
        if (theirs != null && ours != null && theirs.intersect(ours).isEmpty()) return "wrong_signature"
        if (!canInstall(activity)) return "needs_permission"

        val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.updates", file)
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        activity.runOnUiThread { activity.startActivity(intent) }
        return "started"
    }
}
