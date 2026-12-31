package app.apert.forma

import android.Manifest
import android.app.UiModeManager
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Flutter supplies both palettes; Android must not recolor its view
        // hierarchy when composing the window or its task snapshot.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.decorView.isForceDarkAllowed = false
        }
    }

    private var notificationResult: MethodChannel.Result? = null

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 81) {
            notificationResult?.success(
                grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED,
            )
            notificationResult = null
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.apert.forma/workout")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "sample" -> result.success(
                            mapOf(
                                "utc_ms" to System.currentTimeMillis(),
                                "elapsed_ms" to SystemClock.elapsedRealtime(),
                                "boot_id" to Settings.Global.getInt(
                                    contentResolver,
                                    Settings.Global.BOOT_COUNT,
                                    0,
                                ).toString(),
                            ),
                        )
                        "cancel" -> {
                            WorkoutAlarm.cancel(this)
                            result.success(null)
                        }
                        "schedule" -> {
                            val remaining = call.argument<Number>("remaining_ms")?.toLong() ?: 0
                            require(remaining in 0..86400000)
                            WorkoutAlarm.schedule(
                                this,
                                remaining,
                                call.argument<Boolean>("sound") ?: true,
                                call.argument<Boolean>("vibration") ?: true,
                                call.argument<Boolean>("notifications") ?: false,
                            )
                            result.success(null)
                        }
                        "requestNotifications" -> {
                            if (Build.VERSION.SDK_INT < 33 ||
                                checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                                PackageManager.PERMISSION_GRANTED
                            ) {
                                result.success(true)
                            } else if (notificationResult != null) {
                                result.success(false)
                            } else {
                                notificationResult = result
                                requestPermissions(
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    81,
                                )
                            }
                        }
                        else -> result.notImplemented()
                    }
                } catch (_: Exception) {
                    result.error("workout_device", "Device operation unavailable", null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.apert.forma/time")
            .setMethodCallHandler { call, result ->
                if (call.method == "zoneId") result.success(TimeZone.getDefault().id)
                else result.notImplemented()
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.apert.forma/theme")
            .setMethodCallHandler { call, result ->
                if (call.method == "setTheme") {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            val mode = when (call.argument<String>("mode")) {
                                "light" -> UiModeManager.MODE_NIGHT_NO
                                "dark" -> UiModeManager.MODE_NIGHT_YES
                                else -> UiModeManager.MODE_NIGHT_AUTO
                            }
                            getSystemService(UiModeManager::class.java)?.setApplicationNightMode(mode)
                        }
                    } catch (_: Exception) {
                        // Ignore unsupported device implementations.
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
