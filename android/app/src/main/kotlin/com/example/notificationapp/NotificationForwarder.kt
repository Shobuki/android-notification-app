package com.example.notificationapp

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONObject

class NotificationForwarder : NotificationListenerService() {
    private val client = OkHttpClient()

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val serverUrl = Prefs.getServerUrl(this).trim()
        val authToken = Prefs.getAuthToken(this).trim()
        val deviceId = Prefs.getDeviceId(this).trim()

        if (serverUrl.isEmpty() || authToken.isEmpty() || deviceId.isEmpty()) {
            return
        }

        val allowedPackages = Prefs.getAllowedPackages(this)
        if (allowedPackages.isNotEmpty() && !allowedPackages.contains(sbn.packageName)) {
            return
        }

        val extras = sbn.notification.extras
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()
        val appName = try {
            packageManager.getApplicationLabel(
                packageManager.getApplicationInfo(sbn.packageName, 0),
            ).toString()
        } catch (_: Exception) {
            null
        }

        val payload = JSONObject().apply {
            put("packageName", sbn.packageName)
            if (!appName.isNullOrEmpty()) {
                put("appName", appName)
            }
            if (!title.isNullOrEmpty()) {
                put("title", title)
            }
            if (!text.isNullOrEmpty()) {
                put("text", text)
            }
            put("postedAt", sbn.postTime)
        }

        val body = payload.toString().toRequestBody("application/json".toMediaType())
        val request = Request.Builder()
            .url(serverUrl)
            .addHeader("Authorization", "Bearer $authToken")
            .addHeader("x-device-id", deviceId)
            .post(body)
            .build()

        client.newCall(request).execute().close()
    }
}
