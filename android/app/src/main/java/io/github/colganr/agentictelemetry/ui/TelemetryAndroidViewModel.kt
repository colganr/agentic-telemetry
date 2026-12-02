package io.github.colganr.agentictelemetry.ui

import android.app.Application
import android.content.Context
import android.os.PowerManager
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.google.firebase.firestore.ListenerRegistration
import io.github.colganr.agentictelemetry.data.GaugeClusterMode
import io.github.colganr.agentictelemetry.data.PaceVisualStyle
import io.github.colganr.agentictelemetry.data.PairingPayload
import io.github.colganr.agentictelemetry.data.SecureSyncStore
import io.github.colganr.agentictelemetry.data.SyncSourceTag
import io.github.colganr.agentictelemetry.data.TelemetryPayload
import io.github.colganr.agentictelemetry.data.TelemetryRepository
import io.github.colganr.agentictelemetry.widget.TelemetrySyncWorker
import io.github.colganr.agentictelemetry.widget.TelemetryWidgetUpdater
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlin.math.max

enum class AndroidDashboardTab(val label: String) {
    HUD("WINDOWS"),
    LEDGER("LEDGER"),
    LIVE_FEED("LIVE FEED"),
    SETTINGS("SETTINGS"),
}

data class TelemetryUiState(
    val isPaired: Boolean = false,
    val pairedHost: String = "Mac",
    val hasOfflineAgyToken: Boolean = false,
    val payload: TelemetryPayload? = null,
    val macSnapshotEpoch: Long = 0L,
    val effectiveEpoch: Long = 0L,
    val nowEpoch: Long = System.currentTimeMillis() / 1000L,
    val sourceTag: SyncSourceTag = SyncSourceTag.LOCAL_CACHE,
    val isSyncing: Boolean = false,
    val errorMessage: String? = null,
    val selectedTab: AndroidDashboardTab = AndroidDashboardTab.HUD,
    // Interactive visual & battery settings
    val foregroundPollSeconds: Int = 60,
    val widgetSyncMinutes: Int = 30,
    val batterySaverAutoPause: Boolean = true,
    val isDevicePowerSaveMode: Boolean = false,
    val directAgyFallbackEnabled: Boolean = true,
    val gaugeClusterMode: GaugeClusterMode = GaugeClusterMode.CHRONO_ZONE,
    val paceVisualStyle: PaceVisualStyle = PaceVisualStyle.DUAL_RING,
    val showAgySection: Boolean = true,
    val showChatSection: Boolean = false,
    val showClaudeSection: Boolean = true,
    val useMacLiquidGlass: Boolean = true,
    val widgetFrostedGlass: Boolean = true,
)

class TelemetryAndroidViewModel(app: Application) : AndroidViewModel(app) {
    private val store = SecureSyncStore(app)
    private val repo = TelemetryRepository(store)

    private val _uiState = MutableStateFlow(loadInitialState())
    val uiState: StateFlow<TelemetryUiState> = _uiState.asStateFlow()

    private var realtimeListener: ListenerRegistration? = null
    private var foregroundJob: Job? = null
    private var clockTickJob: Job? = null

    private fun loadInitialState(): TelemetryUiState {
        val paired = store.isPaired()
        val pairing = store.getPairing()
        val cached = repo.loadCachedImmediately()
        val payload = cached?.payload
        val gaugeMode = GaugeClusterMode.fromRaw(
            store.overrideGaugeClusterMode ?: payload?.config?.gaugeClusterMode
        )
        val paceStyle = PaceVisualStyle.fromRaw(
            store.overridePaceVisualStyle ?: payload?.config?.paceVisualStyle
        )
        return TelemetryUiState(
            isPaired = paired,
            pairedHost = pairing?.h ?: "Mac",
            hasOfflineAgyToken = store.hasOfflineAgyToken(),
            payload = payload,
            macSnapshotEpoch = cached?.macSnapshotEpoch ?: 0L,
            effectiveEpoch = cached?.effectiveEpoch ?: 0L,
            sourceTag = cached?.sourceTag ?: SyncSourceTag.LOCAL_CACHE,
            foregroundPollSeconds = store.foregroundPollSeconds,
            widgetSyncMinutes = store.widgetSyncMinutes,
            batterySaverAutoPause = store.batterySaverAutoPause,
            isDevicePowerSaveMode = isPowerSaveActive(),
            directAgyFallbackEnabled = store.directAgyFallbackEnabled,
            gaugeClusterMode = gaugeMode,
            paceVisualStyle = paceStyle,
            showAgySection = store.showAgySection,
            showChatSection = store.showGeminiChatSection ?: (payload?.config?.hudShowGeminiChat ?: false),
            showClaudeSection = store.showClaudeSection,
            useMacLiquidGlass = store.useMacLiquidGlass,
            widgetFrostedGlass = store.widgetFrostedGlass,
        )
    }

    private fun isPowerSaveActive(): Boolean {
        val pm = getApplication<Application>().getSystemService(Context.POWER_SERVICE) as? PowerManager
        return pm?.isPowerSaveMode == true
    }

    fun selectTab(tab: AndroidDashboardTab) {
        _uiState.update { it.copy(selectedTab = tab) }
    }

    fun applyPairingInput(raw: String): Result<Unit> {
        val parsed = PairingPayload.parse(raw)
        if (parsed.isFailure) {
            val err = parsed.exceptionOrNull()?.message ?: "Invalid pairing code"
            _uiState.update { it.copy(errorMessage = err) }
            return Result.failure(IllegalArgumentException(err))
        }
        val pairing = parsed.getOrThrow()
        store.savePairing(pairing)
        _uiState.update {
            it.copy(
                isPaired = true,
                pairedHost = pairing.h,
                hasOfflineAgyToken = !pairing.rt.isNullOrBlank(),
                errorMessage = null,
            )
        }
        TelemetrySyncWorker.schedule(getApplication(), store.widgetSyncMinutes)
        startForegroundSync()
        refreshNow()
        return Result.success(Unit)
    }

    fun unpairDevice() {
        stopForegroundSync()
        TelemetrySyncWorker.schedule(getApplication(), 0)
        repo.signOut()
        _uiState.update {
            TelemetryUiState(
                isPaired = false,
                foregroundPollSeconds = store.foregroundPollSeconds,
                widgetSyncMinutes = store.widgetSyncMinutes,
                batterySaverAutoPause = store.batterySaverAutoPause,
                directAgyFallbackEnabled = store.directAgyFallbackEnabled,
            )
        }
        viewModelScope.launch {
            TelemetryWidgetUpdater.updateAll(getApplication())
        }
    }

    fun onAppForegrounded() {
        _uiState.update { it.copy(isDevicePowerSaveMode = isPowerSaveActive()) }
        startClockTick()
        if (store.isPaired()) {
            startForegroundSync()
        }
    }

    fun onAppBackgrounded() {
        stopForegroundSync()
        clockTickJob?.cancel()
        clockTickJob = null
    }

    private fun startClockTick() {
        clockTickJob?.cancel()
        clockTickJob = viewModelScope.launch {
            while (true) {
                _uiState.update { it.copy(nowEpoch = System.currentTimeMillis() / 1000L) }
                delay(15_000L)
            }
        }
    }

    private fun startForegroundSync() {
        stopForegroundSync()
        if (!store.isPaired()) return

        viewModelScope.launch {
            val ok = repo.ensureAuthenticated()
            if (ok && realtimeListener == null) {
                realtimeListener = repo.attachForegroundRealtimeListener(
                    onUpdate = { res ->
                        applySyncResult(res)
                    },
                    onError = { err ->
                        _uiState.update { it.copy(errorMessage = err.message) }
                    }
                )
            }
            refreshNow()
        }

        val intervalSec = store.foregroundPollSeconds
        if (intervalSec > 0) {
            foregroundJob = viewModelScope.launch {
                while (true) {
                    delay(intervalSec * 1000L)
                    val powerSave = isPowerSaveActive()
                    _uiState.update { it.copy(isDevicePowerSaveMode = powerSave) }
                    if (!(store.batterySaverAutoPause && powerSave)) {
                        refreshNow()
                    }
                }
            }
        }
    }

    private fun stopForegroundSync() {
        realtimeListener?.remove()
        realtimeListener = null
        foregroundJob?.cancel()
        foregroundJob = null
    }

    fun refreshNow() {
        if (!store.isPaired()) return
        viewModelScope.launch {
            _uiState.update { it.copy(isSyncing = true, errorMessage = null) }
            val result = repo.fetchOnce(allowDirectAgyFallback = store.directAgyFallbackEnabled)
            if (result.isSuccess) {
                applySyncResult(result.getOrThrow())
            } else {
                _uiState.update {
                    it.copy(
                        isSyncing = false,
                        errorMessage = result.exceptionOrNull()?.message ?: "Sync failed",
                    )
                }
            }
        }
    }

    private fun applySyncResult(res: io.github.colganr.agentictelemetry.data.SyncResult) {
        val gMode = GaugeClusterMode.fromRaw(
            store.overrideGaugeClusterMode ?: res.payload.config.gaugeClusterMode
        )
        val pStyle = PaceVisualStyle.fromRaw(
            store.overridePaceVisualStyle ?: res.payload.config.paceVisualStyle
        )
        val chatVis = store.showGeminiChatSection ?: (res.payload.config.hudShowGeminiChat ?: false)
        _uiState.update {
            it.copy(
                payload = res.payload,
                macSnapshotEpoch = res.macSnapshotEpoch,
                effectiveEpoch = res.effectiveEpoch,
                nowEpoch = System.currentTimeMillis() / 1000L,
                sourceTag = res.sourceTag,
                pairedHost = res.sourceHost,
                isSyncing = false,
                errorMessage = null,
                gaugeClusterMode = gMode,
                paceVisualStyle = pStyle,
                showChatSection = chatVis,
            )
        }
        viewModelScope.launch {
            TelemetryWidgetUpdater.updateAll(getApplication())
        }
    }

    fun setForegroundPollSeconds(seconds: Int) {
        store.foregroundPollSeconds = max(0, seconds)
        _uiState.update { it.copy(foregroundPollSeconds = store.foregroundPollSeconds) }
        startForegroundSync()
    }

    fun setWidgetSyncMinutes(minutes: Int) {
        store.widgetSyncMinutes = max(0, minutes)
        _uiState.update { it.copy(widgetSyncMinutes = store.widgetSyncMinutes) }
        TelemetrySyncWorker.schedule(getApplication(), store.widgetSyncMinutes)
    }

    fun toggleBatterySaverAutoPause() {
        val next = !store.batterySaverAutoPause
        store.batterySaverAutoPause = next
        _uiState.update { it.copy(batterySaverAutoPause = next) }
    }

    fun toggleDirectAgyFallback() {
        val next = !store.directAgyFallbackEnabled
        store.directAgyFallbackEnabled = next
        _uiState.update { it.copy(directAgyFallbackEnabled = next) }
        if (next) refreshNow()
    }

    fun setGaugeClusterMode(mode: GaugeClusterMode) {
        store.overrideGaugeClusterMode = mode.rawValue
        _uiState.update { it.copy(gaugeClusterMode = mode) }
    }

    fun setPaceVisualStyle(style: PaceVisualStyle) {
        store.overridePaceVisualStyle = style.rawValue
        _uiState.update { it.copy(paceVisualStyle = style) }
    }

    fun toggleShowAgy() {
        val next = !store.showAgySection
        store.showAgySection = next
        _uiState.update { it.copy(showAgySection = next) }
    }

    fun toggleShowChat() {
        val next = !uiState.value.showChatSection
        store.showGeminiChatSection = next
        _uiState.update { it.copy(showChatSection = next) }
    }

    fun toggleShowClaude() {
        val next = !store.showClaudeSection
        store.showClaudeSection = next
        _uiState.update { it.copy(showClaudeSection = next) }
    }

    fun setMacLiquidGlass(enabled: Boolean) {
        store.useMacLiquidGlass = enabled
        _uiState.update { it.copy(useMacLiquidGlass = enabled) }
    }

    fun setWidgetFrostedGlass(enabled: Boolean) {
        store.widgetFrostedGlass = enabled
        _uiState.update { it.copy(widgetFrostedGlass = enabled) }
        viewModelScope.launch {
            TelemetryWidgetUpdater.updateAll(getApplication())
        }
    }

    override fun onCleared() {
        stopForegroundSync()
        clockTickJob?.cancel()
        super.onCleared()
    }
}
