package io.github.colganr.agentictelemetry.data

import android.content.Context
import android.content.SharedPreferences
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey

class SecureSyncStore(context: Context) {
    private val prefs: SharedPreferences

    init {
        val appCtx = context.applicationContext
        val masterKey = MasterKey.Builder(appCtx)
            .setKeyScheme(MasterKey.KeyScheme.AES256_GCM)
            .build()

        prefs = EncryptedSharedPreferences.create(
            appCtx,
            PREFS_FILE,
            masterKey,
            EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
            EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM
        )
    }

    fun isPaired(): Boolean =
        !prefs.getString(KEY_EMAIL, null).isNullOrBlank() &&
            !prefs.getString(KEY_PASSWORD, null).isNullOrBlank() &&
            !prefs.getString(KEY_UID, null).isNullOrBlank()

    fun savePairing(pairing: PairingPayload) {
        prefs.edit().apply {
            putString(KEY_PROJECT_ID, pairing.p)
            putString(KEY_EMAIL, pairing.e)
            putString(KEY_PASSWORD, pairing.pw)
            putString(KEY_UID, pairing.u)
            putString(KEY_HOST, pairing.h)
            if (!pairing.rt.isNullOrBlank()) {
                putString(KEY_AGY_REFRESH_TOKEN, pairing.rt)
            } else {
                remove(KEY_AGY_REFRESH_TOKEN)
            }
            apply()
        }
    }

    fun clearPairing() {
        prefs.edit().apply {
            remove(KEY_PROJECT_ID)
            remove(KEY_EMAIL)
            remove(KEY_PASSWORD)
            remove(KEY_UID)
            remove(KEY_HOST)
            remove(KEY_AGY_REFRESH_TOKEN)
            remove(KEY_CACHED_TELEMETRY_JSON)
            remove(KEY_SNAPSHOT_EPOCH)
            remove(KEY_SYNC_SOURCE)
            apply()
        }
    }

    fun getPairing(): PairingPayload? {
        if (!isPaired()) return null
        return PairingPayload(
            p = prefs.getString(KEY_PROJECT_ID, "") ?: "",
            e = prefs.getString(KEY_EMAIL, "") ?: "",
            pw = prefs.getString(KEY_PASSWORD, "") ?: "",
            u = prefs.getString(KEY_UID, "") ?: "",
            h = prefs.getString(KEY_HOST, "Mac") ?: "Mac",
            rt = prefs.getString(KEY_AGY_REFRESH_TOKEN, null),
        )
    }

    fun hasOfflineAgyToken(): Boolean = !prefs.getString(KEY_AGY_REFRESH_TOKEN, null).isNullOrBlank()

    fun saveCachedTelemetry(json: String, snapshotEpoch: Long, sourceLabel: String) {
        prefs.edit()
            .putString(KEY_CACHED_TELEMETRY_JSON, json)
            .putLong(KEY_SNAPSHOT_EPOCH, snapshotEpoch)
            .putString(KEY_SYNC_SOURCE, sourceLabel)
            .apply()
    }

    fun getCachedTelemetryJson(): String? = prefs.getString(KEY_CACHED_TELEMETRY_JSON, null)

    fun getLastSnapshotEpoch(): Long = prefs.getLong(KEY_SNAPSHOT_EPOCH, 0L)

    fun getLastSyncSource(): String = prefs.getString(KEY_SYNC_SOURCE, SyncSourceTag.LOCAL_CACHE.name) ?: SyncSourceTag.LOCAL_CACHE.name

    // Battery & Polling Preferences
    // Foreground poll while app screen is visible: 30, 60 (default), 300, or 0 (Manual)
    var foregroundPollSeconds: Int
        get() = prefs.getInt(KEY_FG_POLL_SECONDS, 60)
        set(value) = prefs.edit().putInt(KEY_FG_POLL_SECONDS, value).apply()

    // Home Widget WorkManager background sync: 0 (Manual), 15, 30 (default), 60 minutes
    var widgetSyncMinutes: Int
        get() = prefs.getInt(KEY_WIDGET_SYNC_MINUTES, 30)
        set(value) = prefs.edit().putInt(KEY_WIDGET_SYNC_MINUTES, value).apply()

    var batterySaverAutoPause: Boolean
        get() = prefs.getBoolean(KEY_BATTERY_SAVER_PAUSE, true)
        set(value) = prefs.edit().putBoolean(KEY_BATTERY_SAVER_PAUSE, value).apply()

    var directAgyFallbackEnabled: Boolean
        get() = prefs.getBoolean(KEY_DIRECT_AGY_ENABLED, true)
        set(value) = prefs.edit().putBoolean(KEY_DIRECT_AGY_ENABLED, value).apply()

    // Display overrides synced or customized on Android
    var overrideGaugeClusterMode: String?
        get() = prefs.getString(KEY_GAUGE_MODE_OVERRIDE, null)
        set(value) = prefs.edit().apply {
            if (value == null) remove(KEY_GAUGE_MODE_OVERRIDE) else putString(KEY_GAUGE_MODE_OVERRIDE, value)
        }.apply()

    var overridePaceVisualStyle: String?
        get() = prefs.getString(KEY_PACE_STYLE_OVERRIDE, null)
        set(value) = prefs.edit().apply {
            if (value == null) remove(KEY_PACE_STYLE_OVERRIDE) else putString(KEY_PACE_STYLE_OVERRIDE, value)
        }.apply()

    var showAgySection: Boolean
        get() = prefs.getBoolean(KEY_SHOW_AGY, true)
        set(value) = prefs.edit().putBoolean(KEY_SHOW_AGY, value).apply()

    var showGeminiChatSection: Boolean?
        get() = if (prefs.contains(KEY_SHOW_CHAT)) prefs.getBoolean(KEY_SHOW_CHAT, false) else null
        set(value) = prefs.edit().apply {
            if (value == null) remove(KEY_SHOW_CHAT) else putBoolean(KEY_SHOW_CHAT, value)
        }.apply()

    var showClaudeSection: Boolean
        get() = prefs.getBoolean(KEY_SHOW_CLAUDE, true)
        set(value) = prefs.edit().putBoolean(KEY_SHOW_CLAUDE, value).apply()

    var useMacLiquidGlass: Boolean
        get() = prefs.getBoolean(KEY_MAC_LIQUID_GLASS, true)
        set(value) = prefs.edit().putBoolean(KEY_MAC_LIQUID_GLASS, value).apply()

    var widgetFrostedGlass: Boolean
        get() = prefs.getBoolean(KEY_WIDGET_FROSTED_GLASS, true)
        set(value) = prefs.edit().putBoolean(KEY_WIDGET_FROSTED_GLASS, value).apply()

    companion object {
        private const val PREFS_FILE = "agentic_telemetry_secure_prefs"
        private const val KEY_PROJECT_ID = "project_id"
        private const val KEY_EMAIL = "auth_email"
        private const val KEY_PASSWORD = "auth_password"
        private const val KEY_UID = "auth_uid"
        private const val KEY_HOST = "source_host"
        private const val KEY_AGY_REFRESH_TOKEN = "agy_refresh_token"
        private const val KEY_CACHED_TELEMETRY_JSON = "cached_telemetry_json"
        private const val KEY_SNAPSHOT_EPOCH = "snapshot_epoch"
        private const val KEY_SYNC_SOURCE = "sync_source"
        private const val KEY_FG_POLL_SECONDS = "fg_poll_seconds"
        private const val KEY_WIDGET_SYNC_MINUTES = "widget_sync_minutes"
        private const val KEY_BATTERY_SAVER_PAUSE = "battery_saver_pause"
        private const val KEY_DIRECT_AGY_ENABLED = "direct_agy_enabled"
        private const val KEY_GAUGE_MODE_OVERRIDE = "gauge_mode_override"
        private const val KEY_PACE_STYLE_OVERRIDE = "pace_style_override"
        private const val KEY_SHOW_AGY = "show_agy"
        private const val KEY_SHOW_CHAT = "show_chat"
        private const val KEY_SHOW_CLAUDE = "show_claude"
        private const val KEY_MAC_LIQUID_GLASS = "mac_liquid_glass"
        private const val KEY_WIDGET_FROSTED_GLASS = "widget_frosted_glass"
    }
}
