package com.gelsin.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.graphics.Color
import android.media.AudioAttributes
import android.os.Build
import android.os.Bundle
import androidx.activity.SystemBarStyle
import androidx.activity.enableEdgeToEdge
import com.android.installreferrer.api.InstallReferrerClient
import com.android.installreferrer.api.InstallReferrerStateListener
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.atomic.AtomicBoolean

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "com.gelsin.app/device_install"

    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.light(
                Color.TRANSPARENT,
                Color.TRANSPARENT
            )
        )
        super.onCreate(savedInstanceState)
        createOrderNotificationChannel()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "getDeviceAndInstallInfo") {
                    fetchDeviceAndInstallInfo(result)
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun fetchDeviceAndInstallInfo(result: MethodChannel.Result) {
        val info = HashMap<String, Any?>()
        val manufacturer = (Build.MANUFACTURER ?: "").trim()
        val model = (Build.MODEL ?: "").trim()
        val brandPretty = manufacturer.replaceFirstChar {
            if (it.isLowerCase()) it.titlecase() else it.toString()
        }
        val deviceName = if (model.lowercase().startsWith(manufacturer.lowercase()) && model.isNotEmpty()) {
            model
        } else {
            listOf(brandPretty, model).filter { it.isNotEmpty() }.joinToString(" ")
        }

        info["platform"] = "Android"
        info["brand"] = brandPretty
        info["model"] = model
        info["deviceName"] = deviceName
        info["osVersion"] = "Android ${Build.VERSION.RELEASE ?: ""} (SDK ${Build.VERSION.SDK_INT})"

        try {
            val pm = applicationContext.packageManager
            val pkgInfo = pm.getPackageInfo(packageName, 0)
            info["firstInstallTimeMs"] = pkgInfo.firstInstallTime
            info["appVersion"] = pkgInfo.versionName ?: ""
            info["installerPackageName"] = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                pm.getInstallSourceInfo(packageName).installingPackageName ?: ""
            } else {
                @Suppress("DEPRECATION")
                pm.getInstallerPackageName(packageName) ?: ""
            }
        } catch (_: Exception) {
            info["installerPackageName"] = ""
        }

        val replied = AtomicBoolean(false)
        fun finishOnce() {
            if (replied.compareAndSet(false, true)) {
                runOnUiThread {
                    result.success(info)
                }
            }
        }

        try {
            val referrerClient = InstallReferrerClient.newBuilder(applicationContext).build()
            referrerClient.startConnection(object : InstallReferrerStateListener {
                override fun onInstallReferrerSetupFinished(responseCode: Int) {
                    try {
                        if (responseCode == InstallReferrerClient.InstallReferrerResponse.OK) {
                            val response = referrerClient.installReferrer
                            info["installReferrer"] = response.installReferrer ?: ""
                            info["referrerClickTimestampSeconds"] = response.referrerClickTimestampSeconds
                            info["installBeginTimestampSeconds"] = response.installBeginTimestampSeconds
                            info["installBeginTimestampServerSeconds"] = response.installBeginTimestampServerSeconds
                            info["installVersion"] = response.installVersion ?: ""
                        }
                    } catch (_: Exception) {
                    } finally {
                        try {
                            referrerClient.endConnection()
                        } catch (_: Exception) {}
                        finishOnce()
                    }
                }

                override fun onInstallReferrerServiceDisconnected() {
                    finishOnce()
                }
            })
        } catch (_: Exception) {
            finishOnce()
        }
    }

    private fun createOrderNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val notificationManager = getSystemService(NotificationManager::class.java)
            // Delete legacy loud ringtone channel if present
            try {
                notificationManager?.deleteNotificationChannel("mugt_order_channel")
            } catch (_: Exception) {}

            val channelId = "mugt_order_channel_v2"
            val channelName = "Sargyt we Bildiriş Duýduryşlary"
            val channelDescription = "Standart bildiriş we habar sesi"
            val importance = NotificationManager.IMPORTANCE_HIGH

            val soundUri = android.media.RingtoneManager.getDefaultUri(android.media.RingtoneManager.TYPE_NOTIFICATION)
            val audioAttributes = AudioAttributes.Builder()
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                .build()

            val channel = NotificationChannel(channelId, channelName, importance).apply {
                description = channelDescription
                setSound(soundUri, audioAttributes)
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 150, 100, 150)
                enableLights(true)
                lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
            }

            notificationManager?.createNotificationChannel(channel)
        }
    }
}
