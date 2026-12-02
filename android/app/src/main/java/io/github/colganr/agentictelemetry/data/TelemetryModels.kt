package io.github.colganr.agentictelemetry.data

import android.net.Uri
import android.util.Base64
import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

val TelemetryJson = Json {
    ignoreUnknownKeys = true
    coerceInputValues = true
    isLenient = true
    encodeDefaults = true
}

@Serializable
data class PairingPayload(
    val v: Int = 1,
    val p: String = "your-firebase-project-id",
    val e: String,
    val pw: String,
    val u: String,
    val h: String = "Mac",
    val rt: String? = null,
) {
    companion object {
        fun parse(rawInput: String): Result<PairingPayload> = runCatching {
            val trimmed = rawInput.trim()
            val payloadJson = when {
                trimmed.startsWith("agentictelemetry://", ignoreCase = true) -> {
                    val uri = Uri.parse(trimmed)
                    val encoded = uri.getQueryParameter("d")
                        ?: error("Missing 'd' pairing parameter in URI")
                    val padded = encoded + "=".repeat((4 - encoded.length % 4) % 4)
                    String(Base64.decode(padded, Base64.URL_SAFE or Base64.NO_WRAP), Charsets.UTF_8)
                }
                trimmed.startsWith("{") -> trimmed
                else -> {
                    val padded = trimmed + "=".repeat((4 - trimmed.length % 4) % 4)
                    String(Base64.decode(padded, Base64.URL_SAFE or Base64.NO_WRAP), Charsets.UTF_8)
                }
            }
            val parsed = TelemetryJson.decodeFromString<PairingPayload>(payloadJson)
            require(parsed.e.isNotBlank() && parsed.pw.isNotBlank() && parsed.u.isNotBlank()) {
                "Incomplete pairing payload"
            }
            parsed
        }
    }
}

@Serializable
data class TelemetryPayload(
    @SerialName("generated_at") val generatedAt: String = "",
    @SerialName("generated_at_epoch") val generatedAtEpoch: Long = 0L,
    val subscription: String = "Google AI Ultra 5x",
    val config: WidgetConfig = WidgetConfig(),
    @SerialName("gemini_usage") val geminiUsage: GeminiUsage = GeminiUsage(),
    @SerialName("cloud_ledger") val cloudLedger: CloudLedger = CloudLedger(),
    @SerialName("arbitrage_alert") val arbitrageAlert: String? = null,
    @SerialName("claude_preview") val claudePreview: ClaudePreview = ClaudePreview(),
    @SerialName("claude_usage") val claudeUsage: ClaudeUsage? = null,
)

@Serializable
data class ClaudeUsage(
    @SerialName("quota_source") val quotaSource: String? = null,
    @SerialName("subscription_type") val subscriptionType: String? = null,
    @SerialName("five_hour_gauge") val fiveHourGauge: FiveHourGauge = FiveHourGauge(),
    @SerialName("weekly_gauge") val weeklyGauge: WeeklyGauge = WeeklyGauge(),
)

@Serializable
data class WidgetConfig(
    @SerialName("subscription_tier") val subscriptionTier: String = "Google AI Ultra 5x",
    @SerialName("five_hour_turn_budget") val fiveHourTurnBudget: Int = 300,
    @SerialName("weekly_turn_budget") val weeklyTurnBudget: Int = 7500,
    @SerialName("five_hour_web_prompt_budget") val fiveHourWebPromptBudget: Int = 250,
    @SerialName("weekly_web_prompt_budget") val weeklyWebPromptBudget: Int = 1750,
    @SerialName("gemini_web_5h_manual_prompts") val geminiWeb5hManualPrompts: Int = 0,
    @SerialName("gemini_web_7d_manual_prompts") val geminiWeb7dManualPrompts: Int = 0,
    @SerialName("refresh_interval_seconds") val refreshIntervalSeconds: Int = 60,
    @SerialName("cloud_sync_ttl_seconds") val cloudSyncTtlSeconds: Int = 300,
    @SerialName("cloud_sync_enabled") val cloudSyncEnabled: Boolean = true,
    @SerialName("hud_layout_mode") val hudLayoutMode: String? = "vertical",
    @SerialName("pace_visual_style") val paceVisualStyle: String? = "dual_ring",
    @SerialName("gauge_cluster_mode") val gaugeClusterMode: String? = "chrono_zone",
    @SerialName("hud_show_antigravity") val hudShowAntigravity: Boolean? = true,
    @SerialName("hud_show_gemini_chat") val hudShowGeminiChat: Boolean? = false,
    @SerialName("hud_show_claude") val hudShowClaude: Boolean? = true,
    @SerialName("vu_peak_decay_minutes") val vuPeakDecayMinutes: Int? = 60,
)

@Serializable
data class GeminiUsage(
    @SerialName("quota_source") val quotaSource: String? = null,
    val windows: Map<String, WindowMetrics> = emptyMap(),
    @SerialName("five_hour_gauge") val fiveHourGauge: FiveHourGauge = FiveHourGauge(),
    @SerialName("weekly_gauge") val weeklyGauge: WeeklyGauge = WeeklyGauge(),
    @SerialName("gemini_web_gauge") val geminiWebGauge: GeminiWebGauge = GeminiWebGauge(),
    @SerialName("models_5h") val models5h: List<ModelBreakdown> = emptyList(),
    @SerialName("models_7d") val models7d: List<ModelBreakdown> = emptyList(),
    @SerialName("by_day") val byDay: List<DailyTrend> = emptyList(),
    @SerialName("sparkline_24h") val sparkline24h: List<Int> = emptyList(),
)

@Serializable
data class WindowMetrics(
    val turns: Int = 0,
    @SerialName("user_prompts") val userPrompts: Int = 0,
    @SerialName("media_reads") val mediaReads: Int = 0,
    @SerialName("image_turn_equiv") val imageTurnEquiv: Int = 0,
    @SerialName("total_tokens") val totalTokens: Long = 0L,
    @SerialName("api_spend_usd") val apiSpendUsd: Double = 0.0,
)

@Serializable
data class FiveHourGauge(
    @SerialName("used_turns") val turnsUsed: Int = 0,
    @SerialName("budget_turns") val turnBudget: Int = 0,
    @SerialName("remaining_turns") val turnsRemaining: Int = 0,
    @SerialName("used_pct") val pctUsed: Double = 0.0,
    @SerialName("remaining_pct") val pctRemaining: Double = 100.0,
    @SerialName("seconds_until_reset") val secondsUntilReset: Int? = null,
    @SerialName("next_turn_rolloff_seconds") val secondsUntilRolloff: Int = 0,
    @SerialName("full_window_reset_seconds") val secondsUntilFullClear: Int = 0,
    @SerialName("reset_time_iso") val resetTimeIso: String? = null,
    @SerialName("burn_pct_per_hour") val burnPctPerHour: Double? = null,
    @SerialName("sustainable_pct_per_hour") val sustainablePctPerHour: Double? = null,
    @SerialName("pace_ratio") val paceRatio: Double? = null,
    @SerialName("peak_pace_ratio") val peakPaceRatio: Double? = null,
    @SerialName("eta_exhaustion_seconds") val etaExhaustionSeconds: Int? = null,
    @SerialName("projected_rem_at_reset_pct") val projectedRemAtResetPct: Double? = null,
    @SerialName("will_exhaust_before_reset") val willExhaustBeforeReset: Boolean? = null,
    val status: String = "OK",
) {
    val effectiveSecondsToReset: Int
        get() = max(secondsUntilReset ?: 0, max(secondsUntilRolloff, secondsUntilFullClear))
}

@Serializable
data class WeeklyGauge(
    @SerialName("used_turns") val turnsUsed: Int = 0,
    @SerialName("budget_turns") val turnBudget: Int = 0,
    @SerialName("remaining_turns") val turnsRemaining: Int = 0,
    @SerialName("used_pct") val pctUsed: Double = 0.0,
    @SerialName("remaining_pct") val pctRemaining: Double = 100.0,
    @SerialName("reset_seconds") val secondsUntilReset: Int? = null,
    @SerialName("reset_time_iso") val resetTimeIso: String? = null,
    @SerialName("burn_pct_per_hour") val burnPctPerHour: Double? = null,
    @SerialName("burn_pct_per_day") val burnPctPerDay: Double? = null,
    @SerialName("sustainable_pct_per_day") val sustainablePctPerDay: Double? = null,
    @SerialName("pace_ratio") val paceRatio: Double? = null,
    @SerialName("peak_pace_ratio") val peakPaceRatio: Double? = null,
    @SerialName("eta_exhaustion_seconds") val etaExhaustionSeconds: Int? = null,
    @SerialName("projected_rem_at_reset_pct") val projectedRemAtResetPct: Double? = null,
    @SerialName("will_exhaust_before_reset") val willExhaustBeforeReset: Boolean? = null,
    val status: String = "OK",
)

@Serializable
data class GeminiWebGauge(
    @SerialName("five_hour_used") val used5h: Int = 0,
    @SerialName("five_hour_budget") val budget5h: Int = 250,
    @SerialName("five_hour_used_pct") val pct5hUsed: Double = 0.0,
    @SerialName("five_hour_remaining_pct") val pct5hRemaining: Double = 100.0,
    @SerialName("weekly_used") val used7d: Int = 0,
    @SerialName("weekly_budget") val budget7d: Int = 1750,
    @SerialName("weekly_used_pct") val pct7dUsed: Double = 0.0,
    @SerialName("weekly_remaining_pct") val pct7dRemaining: Double = 100.0,
    @SerialName("five_hour_reset_seconds") val secondsUntil5hReset: Int? = null,
    @SerialName("weekly_reset_seconds") val secondsUntil7dReset: Int? = null,
    @SerialName("five_hour_reset_label") val reset5hLabel: String? = null,
    @SerialName("weekly_reset_label") val reset7dLabel: String? = null,
    @SerialName("sync_badge") val syncBadge: String? = null,
    @SerialName("updated_label") val updatedLabel: String? = null,
    @SerialName("web_signed_in") val webSignedIn: Boolean? = null,
    @SerialName("is_stale") val isStale: Boolean? = null,
    val source: String? = null,
) {
    val planLabel: String? get() = syncBadge ?: updatedLabel
}

@Serializable
data class ModelBreakdown(
    val model: String = "",
    val turns: Int = 0,
    @SerialName("input_tokens") val inputTokens: Long = 0L,
    @SerialName("output_tokens") val outputTokens: Long = 0L,
    @SerialName("total_tokens") val totalTokens: Long = 0L,
)

@Serializable
data class DailyTrend(
    val date: String = "",
    val turns: Int = 0,
    @SerialName("user_prompts") val userPrompts: Int = 0,
    @SerialName("media_reads") val mediaReads: Int = 0,
    @SerialName("image_turn_equiv") val imageTurnEquiv: Int = 0,
    @SerialName("total_tokens") val totalTokens: Long = 0L,
    @SerialName("api_spend_usd") val apiSpendUsd: Double = 0.0,
)

@Serializable
data class CloudLedger(
    @SerialName("sync_status") val syncStatus: String = "cached",
    @SerialName("gcp_account") val gcpAccount: String = "",
    @SerialName("gcp_project") val gcpProject: String = "",
    @SerialName("latest_export_utc") val latestExportUtc: String = "",
    @SerialName("latest_usage_end_utc") val latestUsageEndUtc: String = "",
    @SerialName("total_live_remaining_usd") val totalLiveRemainingUsd: Double = 0.0,
    @SerialName("total_settled_remaining_usd") val totalSettledRemainingUsd: Double = 0.0,
    @SerialName("total_initial_usd") val totalInitialUsd: Double = 0.0,
    @SerialName("settled_bq_used_usd") val settledBqUsedUsd: Double = 0.0,
    @SerialName("unsettled_live_usd") val unsettledLiveUsd: Double = 0.0,
    @SerialName("gdp_monthly_remaining_usd") val gdpMonthlyRemainingUsd: Double = 0.0,
    @SerialName("gdp_monthly_initial_usd") val gdpMonthlyInitialUsd: Double = 40.0,
    @SerialName("prepay_remaining_usd") val prepayRemainingUsd: Double? = null,
    @SerialName("prepay_deposited_usd") val prepayDepositedUsd: Double? = null,
    @SerialName("prepay_used_with_tax_usd") val prepayUsedWithTaxUsd: Double? = null,
    @SerialName("prepay_tax_rate_pct") val prepayTaxRatePct: Double? = null,
    @SerialName("ai_studio_total_remaining_usd") val aiStudioTotalRemainingUsd: Double? = null,
    @SerialName("free_trial_remaining_usd") val freeTrialRemainingUsd: Double = 0.0,
    @SerialName("free_trial_initial_usd") val freeTrialInitialUsd: Double = 300.0,
    @SerialName("days_to_free_trial_expiry") val daysToFreeTrialExpiry: Int = 0,
    @SerialName("days_to_next_gdp_grant") val daysToNextGdpGrant: Int = 0,
    @SerialName("target_daily_burn_gdp_usd") val targetDailyBurnGdpUsd: Double = 0.0,
    @SerialName("target_daily_burn_all_usd") val targetDailyBurnAllUsd: Double = 0.0,
    val grants: List<CreditGrant> = emptyList(),
    @SerialName("unsettled_by_model") val unsettledByModel: List<UnsettledModelSpend> = emptyList(),
    @SerialName("recent_transactions") val recentTransactions: List<LedgerTransaction> = emptyList(),
    @SerialName("live_monitoring_calls") val liveMonitoringCalls: List<LiveMonitoringCall> = emptyList(),
) {
    val aiStudioAvailableUsd: Double
        get() = aiStudioTotalRemainingUsd ?: (gdpMonthlyRemainingUsd + (prepayRemainingUsd ?: 0.0))
}

@Serializable
data class CreditGrant(
    @SerialName("credit_name") val creditName: String = "",
    @SerialName("credit_id") val creditId: String = "",
    val type: String? = null,
    @SerialName("issued_date") val issuedDate: String = "",
    @SerialName("expires_date") val expiresDate: String = "",
    @SerialName("initial_usd") val initialUsd: Double = 0.0,
    @SerialName("remaining_usd") val remainingUsd: Double = 0.0,
    @SerialName("settled_remaining_usd") val settledRemainingUsd: Double? = null,
)

@Serializable
data class UnsettledModelSpend(
    val model: String = "",
    val calls: Int = 0,
    val usd: Double = 0.0,
    @SerialName("vid_tok") val vidTok: Long = 0L,
    @SerialName("img_tok") val imgTok: Long = 0L,
    @SerialName("txt_tok") val txtTok: Long = 0L,
    @SerialName("in_tok") val inTok: Long = 0L,
)

@Serializable
data class LedgerTransaction(
    val timestamp: String = "",
    val item: String = "",
    val units: Double = 0.0,
    @SerialName("cost_usd") val costUsd: Double = 0.0,
    val note: String = "",
)

@Serializable
data class LiveMonitoringCall(
    val utc: String = "",
    val local: String = "",
    val model: String = "",
    val count: Int = 0,
    @SerialName("latency_s") val latencyS: Double = 0.0,
    @SerialName("cost_usd") val costUsd: Double = 0.0,
    val detail: String = "",
    val settled: Boolean = false,
)

@Serializable
data class ClaudePreview(
    val installed: Boolean = false,
    val status: String = "",
    @SerialName("local_sessions_detected") val localSessionsDetected: Int = 0,
    @SerialName("agy_3p_5h_remaining_pct") val agy3p5hRemainingPct: Double? = null,
    @SerialName("agy_3p_weekly_remaining_pct") val agy3pWeeklyRemainingPct: Double? = null,
    @SerialName("agy_3p_5h_reset_seconds") val agy3p5hResetSeconds: Int? = null,
    @SerialName("agy_3p_weekly_reset_seconds") val agy3pWeeklyResetSeconds: Int? = null,
)

enum class GaugeClusterMode(val rawValue: String, val label: String, val badge: String) {
    CHRONO_ZONE("chrono_zone", "EX 1", "360/270 · EX 1 ZONE"),
    PACE_VECTOR("pace_vector", "EX 2", "360/270 · EX 2 VECTOR"),
    TANK_COUNTDOWN("tank_countdown", "EX 3", "360/270 · EX 3 % LEFT"),
    DAYTONA_COUPLED("daytona_coupled", "EX 4", "360/270 · EX 4 COUPLED"),
    CLASSIC("classic", "CLASSIC", "CLASSIC (% LEFT)");

    companion object {
        fun fromRaw(raw: String?): GaugeClusterMode =
            entries.firstOrNull { it.rawValue == raw } ?: CHRONO_ZONE
    }
}

enum class PaceVisualStyle(val rawValue: String, val label: String, val caption: String) {
    DUAL_RING("dual_ring", "INNER RING", "Concentric inner burn ring + VU peak-hold limit line"),
    GHOST_ARC("ghost_arc", "GHOST ARC", "Bright survivor arc at reset vs dimmed projected burn zone"),
    RUNWAY_BAR("runway_bar", "RUNWAY BAR", "Outer ring + horizontal burn bar with peak-hold line");

    companion object {
        fun fromRaw(raw: String?): PaceVisualStyle =
            entries.firstOrNull { it.rawValue == raw } ?: DUAL_RING
    }
}

enum class SyncSourceTag(val label: String) {
    FIRESTORE_LIVE("MAC SYNC · LIVE"),
    FIRESTORE_CACHED("MAC SYNC · CACHED"),
    DIRECT_ANTIGRAVITY("PHONE DIRECT · MAC SLEEPING"),
    LOCAL_CACHE("OFFLINE CACHE"),
}

data class TachCallout(
    val text: String,
    val level: String, // "emerald" | "gold" | "coral"
)

object TelemetryFormatters {
    fun formatDuration(seconds: Int): String {
        val s = max(0, seconds)
        if (s == 0) return "Now"
        val days = s / 86400
        val hours = (s % 86400) / 3600
        val mins = (s % 3600) / 60
        return when {
            days > 0 -> "${days}d ${hours}h"
            hours > 0 -> "${hours}h ${mins}m"
            else -> "${mins}m"
        }
    }

    fun formatETA(seconds: Int?): String {
        if (seconds == null || seconds <= 0) return "Now"
        val s = seconds
        val days = s / 86400
        val hours = (s % 86400) / 3600
        val mins = (s % 3600) / 60
        return when {
            days > 0 -> "${days}d ${hours}h"
            hours > 0 -> "${hours}h ${mins}m"
            else -> "${mins}m"
        }
    }

    fun formatTokens(count: Long): String = when {
        count >= 1_000_000L -> String.format("%.2fM", count / 1_000_000.0)
        count >= 1_000L -> String.format("%.1fK", count / 1_000.0)
        else -> count.toString()
    }

    fun formatRelativeAge(snapshotEpoch: Long, nowEpoch: Long = System.currentTimeMillis() / 1000L): String {
        if (snapshotEpoch <= 0L) return "Never"
        val diff = max(0L, nowEpoch - snapshotEpoch)
        return when {
            diff < 15 -> "Just now"
            diff < 60 -> "${diff}s ago"
            diff < 3600 -> "${diff / 60}m ago"
            diff < 86400 -> "${diff / 3600}h ${(diff % 3600) / 60}m ago"
            else -> "${diff / 86400}d ago"
        }
    }

    fun computeTimeElapsedPct(resetSeconds: Int, windowTotalSeconds: Double, usedPct: Double): Double {
        if (windowTotalSeconds <= 0.0) return 0.0
        if (resetSeconds <= 0) return if (usedPct < 0.5) 0.0 else 100.0
        val clampedRem = min(windowTotalSeconds, max(0.0, resetSeconds.toDouble()))
        val elapsed = ((windowTotalSeconds - clampedRem) / windowTotalSeconds) * 100.0
        return min(100.0, max(0.0, elapsed))
    }

    fun formatMacTachCallout(
        usedPct: Double,
        timeElapsedPct: Double,
        paceRatio: Double,
        willExhaust: Boolean,
        resetSeconds: Int,
    ): TachCallout {
        if (resetSeconds <= 0 && usedPct < 0.5) {
            return TachCallout("READY @ 12:00", "emerald")
        }
        val delta = timeElapsedPct - usedPct
        return when {
            (willExhaust && paceRatio > 1.05 && delta < 15.0) || (usedPct >= 80.0 && willExhaust) ->
                TachCallout("HOT! USE FLASH", "coral")
            willExhaust && paceRatio > 1.05 ->
                TachCallout("FAST · +${delta.roundToInt()}% FREE", "gold")
            usedPct > timeElapsedPct + 2.0 ->
                TachCallout("AHEAD +${kotlin.math.abs(delta).roundToInt()}% CLK", "gold")
            delta >= 10.0 ->
                TachCallout("SEND IT! +${delta.roundToInt()}% FREE", "emerald")
            else ->
                TachCallout("ON PACE · SAFE", "emerald")
        }
    }

    fun formatTachCallout(paceRatio: Double, remainingPct: Double, timeElapsedFraction: Double): String {
        val elapsedPct = timeElapsedFraction * 100.0
        val usedPct = 100.0 - remainingPct
        return formatMacTachCallout(
            usedPct = usedPct,
            timeElapsedPct = elapsedPct,
            paceRatio = paceRatio,
            willExhaust = false,
            resetSeconds = if (remainingPct < 99.5) 1 else 0,
        ).text
    }

    fun adjustSecondsRemaining(baseSeconds: Int, snapshotEpoch: Long, nowEpoch: Long = System.currentTimeMillis() / 1000L): Int {
        if (baseSeconds <= 0 || snapshotEpoch <= 0L) return max(0, baseSeconds)
        val drift = max(0L, nowEpoch - snapshotEpoch).toInt()
        return max(0, baseSeconds - drift)
    }
}
