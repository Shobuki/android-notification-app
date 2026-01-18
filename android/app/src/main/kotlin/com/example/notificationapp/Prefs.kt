package com.example.notificationapp

import android.content.Context

object Prefs {
    private const val prefsName = "notification_forwarder"
    private const val keyAllowedPackages = "allowed_packages"
    private const val keyServerUrl = "server_url"
    private const val keyAuthToken = "auth_token"
    private const val keyDeviceId = "device_id"
    private const val keyLoginUrl = "login_url"
    private const val keyLoginAuthHeader = "login_auth_header"
    private const val keyLoginEmail = "login_email"
    private const val keyLoginPassword = "login_password"

    private fun prefs(context: Context) =
        context.getSharedPreferences(prefsName, Context.MODE_PRIVATE)

    fun getAllowedPackages(context: Context): Set<String> {
        return prefs(context).getStringSet(keyAllowedPackages, emptySet()) ?: emptySet()
    }

    fun setAllowedPackages(context: Context, packages: Set<String>) {
        prefs(context).edit().putStringSet(keyAllowedPackages, packages).apply()
    }

    fun getServerUrl(context: Context): String {
        return prefs(context).getString(keyServerUrl, "") ?: ""
    }

    fun setServerUrl(context: Context, url: String) {
        prefs(context).edit().putString(keyServerUrl, url).apply()
    }

    fun getAuthToken(context: Context): String {
        return prefs(context).getString(keyAuthToken, "") ?: ""
    }

    fun setAuthToken(context: Context, token: String) {
        prefs(context).edit().putString(keyAuthToken, token).apply()
    }

    fun getDeviceId(context: Context): String {
        return prefs(context).getString(keyDeviceId, "") ?: ""
    }

    fun setDeviceId(context: Context, deviceId: String) {
        prefs(context).edit().putString(keyDeviceId, deviceId).apply()
    }

    fun getLoginUrl(context: Context): String {
        return prefs(context).getString(keyLoginUrl, "") ?: ""
    }

    fun setLoginUrl(context: Context, url: String) {
        prefs(context).edit().putString(keyLoginUrl, url).apply()
    }

    fun getLoginAuthHeader(context: Context): String {
        return prefs(context).getString(keyLoginAuthHeader, "") ?: ""
    }

    fun setLoginAuthHeader(context: Context, header: String) {
        prefs(context).edit().putString(keyLoginAuthHeader, header).apply()
    }

    fun getLoginEmail(context: Context): String {
        return prefs(context).getString(keyLoginEmail, "") ?: ""
    }

    fun setLoginEmail(context: Context, email: String) {
        prefs(context).edit().putString(keyLoginEmail, email).apply()
    }

    fun getLoginPassword(context: Context): String {
        return prefs(context).getString(keyLoginPassword, "") ?: ""
    }

    fun setLoginPassword(context: Context, password: String) {
        prefs(context).edit().putString(keyLoginPassword, password).apply()
    }
}
