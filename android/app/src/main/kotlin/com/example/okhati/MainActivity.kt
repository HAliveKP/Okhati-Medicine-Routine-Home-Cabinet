package com.example.okhati

import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    private val channelName = "com.okhati/permission_help"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getStatuses" -> result.success(getStatuses())
                    "openSettings" -> {
                        val kind = call.argument<String>("kind")
                        result.success(openSettings(kind))
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "okhati/device_time_zone"
        ).setMethodCallHandler { call, result ->
            if (call.method == "getLocalTimeZone") {
                result.success(TimeZone.getDefault().id)
            } else {
                result.notImplemented()
            }
        }
    }

    private fun getStatuses(): Map<String, Boolean?> {
        val notifications = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) !=
            android.content.pm.PackageManager.PERMISSION_GRANTED) {
            false
        } else {
            val manager = getSystemService(NOTIFICATION_SERVICE) as? NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                manager?.areNotificationsEnabled()
            } else {
                true
            }
        }

        val exactAlarms = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(ALARM_SERVICE) as? AlarmManager
            manager?.canScheduleExactAlarms()
        } else {
            true
        }

        val battery = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val manager = getSystemService(POWER_SERVICE) as? PowerManager
            manager?.isIgnoringBatteryOptimizations(packageName)
        } else {
            true
        }

        return mapOf(
            "notifications" to notifications,
            "exactAlarms" to exactAlarms,
            "battery" to battery,
        )
    }

    private fun openSettings(kind: String?): Boolean {
        val target = when (kind) {
            "notifications" -> Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            }
            "exactAlarms" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM)
                    .setData(Uri.parse("package:$packageName"))
            } else {
                appDetailsIntent()
            }
            "battery" -> Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            else -> return false
        }

        return try {
            startActivity(target)
            true
        } catch (_: Exception) {
            try {
                startActivity(appDetailsIntent())
            } catch (_: Exception) {
                // The help screen will show manual steps if Android has no page to open.
            }
            false
        }
    }

    private fun appDetailsIntent() = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
        .setData(Uri.parse("package:$packageName"))
}
