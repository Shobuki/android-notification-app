package com.example.notificationapp

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "notification_forwarder"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInstalledApps" -> {
                        result.success(loadInstalledApps())
                    }
                    "getAllowedPackages" -> {
                        result.success(Prefs.getAllowedPackages(this).toList())
                    }
                    "setAllowedPackages" -> {
                        val packages = call.arguments as? List<*> ?: emptyList<Any>()
                        val set = packages.mapNotNull { it?.toString() }.toSet()
                        Prefs.setAllowedPackages(this, set)
                        result.success(null)
                    }
                    "setServerUrl" -> {
                        val url = call.arguments?.toString() ?: ""
                        Prefs.setServerUrl(this, url)
                        result.success(null)
                    }
                    "getServerUrl" -> {
                        result.success(Prefs.getServerUrl(this))
                    }
                    "setAuthToken" -> {
                        val token = call.arguments?.toString() ?: ""
                        Prefs.setAuthToken(this, token)
                        result.success(null)
                    }
                    "getAuthToken" -> {
                        result.success(Prefs.getAuthToken(this))
                    }
                    "setDeviceId" -> {
                        val deviceId = call.arguments?.toString() ?: ""
                        Prefs.setDeviceId(this, deviceId)
                        result.success(null)
                    }
                    "getDeviceId" -> {
                        result.success(Prefs.getDeviceId(this))
                    }
                    "setLoginUrl" -> {
                        val url = call.arguments?.toString() ?: ""
                        Prefs.setLoginUrl(this, url)
                        result.success(null)
                    }
                    "getLoginUrl" -> {
                        result.success(Prefs.getLoginUrl(this))
                    }
                    "setLoginEmail" -> {
                        val email = call.arguments?.toString() ?: ""
                        Prefs.setLoginEmail(this, email)
                        result.success(null)
                    }
                    "getLoginEmail" -> {
                        result.success(Prefs.getLoginEmail(this))
                    }
                    "setLoginPassword" -> {
                        val password = call.arguments?.toString() ?: ""
                        Prefs.setLoginPassword(this, password)
                        result.success(null)
                    }
                    "getLoginPassword" -> {
                        result.success(Prefs.getLoginPassword(this))
                    }
                    "setLoginAuthHeader" -> {
                        val header = call.arguments?.toString() ?: ""
                        Prefs.setLoginAuthHeader(this, header)
                        result.success(null)
                    }
                    "getLoginAuthHeader" -> {
                        result.success(Prefs.getLoginAuthHeader(this))
                    }
                    "openNotificationListenerSettings" -> {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(null)
                    }
                    "isNotificationListenerEnabled" -> {
                        result.success(isNotificationListenerEnabled())
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun loadInstalledApps(): List<Map<String, String>> {
        val pm = packageManager
        val apps = pm.getInstalledApplications(PackageManager.GET_META_DATA)
        return apps.mapNotNull { app ->
            val name = pm.getApplicationLabel(app).toString()
            mapOf(
                "packageName" to app.packageName,
                "appName" to name,
            )
        }
    }

    private fun isNotificationListenerEnabled(): Boolean {
        val enabledListeners =
            Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
                ?: return false
        val componentName = ComponentName(this, NotificationForwarder::class.java)
        return enabledListeners.contains(componentName.flattenToString())
    }
}
