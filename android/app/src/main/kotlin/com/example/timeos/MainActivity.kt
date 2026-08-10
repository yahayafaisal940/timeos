package com.example.timeos

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val DND_CHANNEL = "com.example.timeos/dnd"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, DND_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {

                    "hasPermission" -> {
                        result.success(
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M)
                                nm.isNotificationPolicyAccessGranted
                            else true
                        )
                    }

                    "enableDnd" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            if (nm.isNotificationPolicyAccessGranted) {
                                nm.setInterruptionFilter(
                                    NotificationManager.INTERRUPTION_FILTER_NONE
                                )
                                result.success(true)
                            } else {
                                result.success(false)
                            }
                        } else {
                            result.success(false)
                        }
                    }

                    "disableDnd" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            if (nm.isNotificationPolicyAccessGranted) {
                                nm.setInterruptionFilter(
                                    NotificationManager.INTERRUPTION_FILTER_ALL
                                )
                            }
                        }
                        result.success(null)
                    }

                    "openPermissionSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            startActivity(
                                Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                            )
                        }
                        result.success(null)
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
