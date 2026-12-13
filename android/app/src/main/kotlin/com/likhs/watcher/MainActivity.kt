package com.likhs.watcher

import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.Surface
import android.view.SurfaceView
import android.view.View
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.security.MessageDigest
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    private val targetHz = 120.0f

    private val updateExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            UPDATE_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "canInstallPackages" -> result.success(canInstallPackages())

                "openInstallPermissionSettings" -> {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startActivity(
                                Intent(
                                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                    Uri.parse("package:$packageName")
                                )
                            )
                        }
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("settings_failed", e.message, null)
                    }
                }

                "verifyApk" -> {
                    val path = call.argument<String>("path")
                    val sha256 = call.argument<String>("sha256")
                    if (path == null) {
                        result.error("bad_args", "Missing path", null)
                        return@setMethodCallHandler
                    }
                    // Hashing ~60 MB must stay off the UI thread.
                    updateExecutor.execute {
                        val outcome = try {
                            verifyApk(File(path), sha256)
                        } catch (e: Exception) {
                            mapOf("ok" to false, "reason" to "The update could not be checked.")
                        }
                        mainHandler.post { result.success(outcome) }
                    }
                }

                "installApk" -> {
                    val path = call.argument<String>("path")
                    if (path == null) {
                        result.error("bad_args", "Missing path", null)
                        return@setMethodCallHandler
                    }
                    try {
                        installApk(File(path))
                        result.success(null)
                    } catch (e: Exception) {
                        result.error(
                            "install_failed",
                            "Could not open the Android installer.",
                            e.message
                        )
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        updateExecutor.shutdown()
        super.onDestroy()
    }

    private fun canInstallPackages(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun installApk(apk: File) {
        val updatesDir = File(cacheDir, "updates").canonicalFile
        val canonical = apk.canonicalFile
        require(canonical.parentFile == updatesDir && canonical.exists()) {
            "Update file is missing"
        }

        val uri = FileProvider.getUriForFile(this, "$packageName.updates", canonical)
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
    }

    /**
     * Refuses an APK that is not this app, not newer than the installed build,
     * signed with a different key, or (when [expectedSha256] is given) not the
     * file GitHub published.
     */
    private fun verifyApk(apk: File, expectedSha256: String?): Map<String, Any> {
        fun fail(reason: String) = mapOf("ok" to false, "reason" to reason)

        if (!apk.exists() || apk.length() == 0L) {
            return fail("The downloaded file is missing.")
        }

        if (!expectedSha256.isNullOrBlank()) {
            val actual = sha256Of(apk)
            if (!actual.equals(expectedSha256.trim(), ignoreCase = true)) {
                return fail("The download is corrupted (checksum mismatch).")
            }
        }

        val archive = archiveInfo(apk.absolutePath)
            ?: return fail("The downloaded file is not a valid app package.")

        if (archive.packageName != packageName) {
            return fail("The downloaded file is a different app.")
        }

        val installed = installedInfo()
            ?: return fail("Could not read the installed app.")

        if (versionCodeOf(archive) <= versionCodeOf(installed)) {
            return fail("The downloaded build is not newer than the installed one.")
        }

        val installedCerts = certDigests(installed)
        val archiveCerts = certDigests(archive)
        if (installedCerts.isEmpty() || installedCerts != archiveCerts) {
            return fail("The update is signed with a different key and cannot be installed.")
        }

        return mapOf("ok" to true, "reason" to "Verified")
    }

    private fun sha256Of(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        FileInputStream(file).use { input ->
            val buffer = ByteArray(64 * 1024)
            while (true) {
                val read = input.read(buffer)
                if (read < 0) break
                digest.update(buffer, 0, read)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }

    @Suppress("DEPRECATION")
    private fun signingFlags(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            PackageManager.GET_SIGNATURES
        }
    }

    private fun archiveInfo(path: String): PackageInfo? {
        val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getPackageArchiveInfo(
                path,
                PackageManager.PackageInfoFlags.of(signingFlags().toLong())
            )
        } else {
            @Suppress("DEPRECATION")
            packageManager.getPackageArchiveInfo(path, signingFlags())
        }
        info?.applicationInfo?.let {
            it.sourceDir = path
            it.publicSourceDir = path
        }
        return info
    }

    private fun installedInfo(): PackageInfo? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(signingFlags().toLong())
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, signingFlags())
            }
        } catch (e: PackageManager.NameNotFoundException) {
            null
        }
    }

    private fun versionCodeOf(info: PackageInfo): Long {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            info.versionCode.toLong()
        }
    }

    private fun certDigests(info: PackageInfo): Set<String> {
        val signatures: Array<Signature>? =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val signing = info.signingInfo
                when {
                    signing == null -> null
                    signing.hasMultipleSigners() -> signing.apkContentsSigners
                    else -> signing.signingCertificateHistory
                }
            } else {
                @Suppress("DEPRECATION")
                info.signatures
            }

        return signatures.orEmpty().map { sig ->
            MessageDigest.getInstance("SHA-256")
                .digest(sig.toByteArray())
                .joinToString("") { "%02x".format(it) }
        }.toSet()
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        applyHighRefreshRequests()
    }

    override fun onResume() {
        super.onResume()

        // Re-apply because some vendor builds reset refresh policy
        // when the Activity loses/regains focus.
        window.decorView.post {
            applyHighRefreshRequests()
        }

        window.decorView.postDelayed({
            applyHighRefreshRequests()
        }, 500L)

        window.decorView.postDelayed({
            requestFlutterSurfaceFrameRate()
        }, 1200L)
    }

    private fun applyHighRefreshRequests() {
        requestHighestDisplayMode()
        requestFlutterSurfaceFrameRate()
    }

    private fun requestHighestDisplayMode() {
        try {
            val params = window.attributes
            params.preferredRefreshRate = targetHz

            val currentDisplay = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                display
            } else {
                @Suppress("DEPRECATION")
                windowManager.defaultDisplay
            }

            val currentMode = currentDisplay?.mode

            if (currentDisplay != null && currentMode != null) {
                val bestMode = currentDisplay.supportedModes
                    .filter {
                        it.physicalWidth == currentMode.physicalWidth &&
                        it.physicalHeight == currentMode.physicalHeight
                    }
                    .maxByOrNull { it.refreshRate }

                if (bestMode != null && bestMode.refreshRate > 60.0f) {
                    params.preferredDisplayModeId = bestMode.modeId
                    params.preferredRefreshRate = bestMode.refreshRate
                }
            }

            window.attributes = params
        } catch (_: Throwable) {
            // Keep the app usable if a vendor implementation rejects this.
        }
    }

    private fun requestFlutterSurfaceFrameRate() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return
        }

        try {
            val root = window.decorView.rootView
            applyFrameRateToSurfaceViews(root)
        } catch (_: Throwable) {
            // Safe fallback.
        }
    }

    private fun applyFrameRateToSurfaceViews(view: View) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return
        }

        if (view is SurfaceView) {
            val surface = view.holder.surface

            if (surface != null && surface.isValid) {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        surface.setFrameRate(
                            targetHz,
                            Surface.FRAME_RATE_COMPATIBILITY_DEFAULT,
                            Surface.CHANGE_FRAME_RATE_ALWAYS
                        )
                    } else {
                        surface.setFrameRate(
                            targetHz,
                            Surface.FRAME_RATE_COMPATIBILITY_DEFAULT
                        )
                    }
                } catch (_: Throwable) {
                    // Ignore vendor/API-specific failure.
                }
            }
        }

        if (view is android.view.ViewGroup) {
            for (i in 0 until view.childCount) {
                applyFrameRateToSurfaceViews(view.getChildAt(i))
            }
        }
    }

    companion object {
        private const val UPDATE_CHANNEL = "watcher/update_installer"
    }
}
