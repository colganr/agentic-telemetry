package io.github.colganr.agentictelemetry.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import io.github.colganr.agentictelemetry.data.FiveHourGauge
import io.github.colganr.agentictelemetry.data.GaugeClusterMode
import io.github.colganr.agentictelemetry.data.PaceVisualStyle
import io.github.colganr.agentictelemetry.data.SyncSourceTag
import io.github.colganr.agentictelemetry.data.TelemetryFormatters
import io.github.colganr.agentictelemetry.data.TelemetryPayload
import io.github.colganr.agentictelemetry.data.WeeklyGauge
import io.github.colganr.agentictelemetry.ui.AndroidDashboardTab
import io.github.colganr.agentictelemetry.ui.TelemetryAndroidViewModel
import io.github.colganr.agentictelemetry.ui.TelemetryUiState
import io.github.colganr.agentictelemetry.ui.components.CircularQuotaGauge
import io.github.colganr.agentictelemetry.ui.components.Hybrid360Outer270TachGauge
import io.github.colganr.agentictelemetry.ui.components.LiquidGlassCard
import io.github.colganr.agentictelemetry.ui.components.LiquidProgressBar
import io.github.colganr.agentictelemetry.ui.components.LocalMacLiquidGlass
import io.github.colganr.agentictelemetry.ui.components.TahoeLiquidBackdrop
import io.github.colganr.agentictelemetry.ui.theme.LiquidGlassColors
import io.github.colganr.agentictelemetry.ui.theme.conthraxStyle
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

@Composable
fun TelemetryDashboardScreen(
    state: TelemetryUiState,
    viewModel: TelemetryAndroidViewModel,
) {
    CompositionLocalProvider(LocalMacLiquidGlass provides state.useMacLiquidGlass) {
        TahoeLiquidBackdrop(enabled = state.useMacLiquidGlass) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .statusBarsPadding()
                    .navigationBarsPadding(),
            ) {
                DashboardHeader(state = state, onRefresh = { viewModel.refreshNow() })
                TabBarRow(
                    selected = state.selectedTab,
                    onSelect = { viewModel.selectTab(it) },
                )

                val payload = state.payload
                if (payload == null) {
                    Column(
                        modifier = Modifier
                            .fillMaxSize()
                            .padding(20.dp),
                        verticalArrangement = Arrangement.Center,
                        horizontalAlignment = Alignment.CenterHorizontally,
                    ) {
                        LiquidGlassCard(accentTint = LiquidGlassColors.ElectricCyan, contentPadding = 18.dp) {
                            Column(
                                horizontalAlignment = Alignment.CenterHorizontally,
                                verticalArrangement = Arrangement.spacedBy(10.dp),
                            ) {
                                Text(
                                    text = if (state.isSyncing) "SYNCING FROM CLOUD..." else "WAITING FOR SNAPSHOT",
                                    style = conthraxStyle(12f, LiquidGlassColors.ElectricCyan),
                                )
                                Text(
                                    text = "Paired to ${state.pairedHost}. Tap SYNC NOW below or wait for Mac telemetry push.",
                                    style = conthraxStyle(9f, LiquidGlassColors.SecondaryText),
                                )
                                if (!state.errorMessage.isNullOrBlank()) {
                                    Text(
                                        text = state.errorMessage,
                                        style = conthraxStyle(8.5f, LiquidGlassColors.CoralRed),
                                    )
                                }
                                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                                    ActionChip(
                                        label = "SYNC NOW",
                                        selected = true,
                                        selectedColor = LiquidGlassColors.ElectricCyan,
                                        onClick = { viewModel.refreshNow() },
                                    )
                                    ActionChip(
                                        label = "SETTINGS",
                                        selected = false,
                                        selectedColor = LiquidGlassColors.WarmGold,
                                        onClick = { viewModel.selectTab(AndroidDashboardTab.SETTINGS) },
                                    )
                                }
                            }
                        }
                    }
                    return@TahoeLiquidBackdrop
                }

                Column(
                    modifier = Modifier
                        .weight(1f)
                        .verticalScroll(rememberScrollState())
                        .padding(horizontal = 14.dp, vertical = 10.dp),
                    verticalArrangement = Arrangement.spacedBy(12.dp),
                ) {
                    if (!state.errorMessage.isNullOrBlank()) {
                        LiquidGlassCard(accentTint = LiquidGlassColors.CoralRed, contentPadding = 10.dp) {
                            Text(
                                text = state.errorMessage,
                                style = conthraxStyle(8.5f, LiquidGlassColors.CoralRed),
                            )
                        }
                    }

                    when (state.selectedTab) {
                        AndroidDashboardTab.HUD -> HudOverviewTab(state, payload)
                        AndroidDashboardTab.LEDGER -> LedgerTab(state, payload)
                        AndroidDashboardTab.LIVE_FEED -> LiveFeedTab(payload)
                        AndroidDashboardTab.SETTINGS -> SettingsTab(state, viewModel)
                    }
                }
            }
        }
    }
}

@Composable
private fun DashboardHeader(
    state: TelemetryUiState,
    onRefresh: () -> Unit,
) {
    val ageStr = TelemetryFormatters.formatRelativeAge(state.effectiveEpoch, state.nowEpoch)
    val badgeColor = when (state.sourceTag) {
        SyncSourceTag.FIRESTORE_LIVE -> LiquidGlassColors.EmeraldGreen
        SyncSourceTag.DIRECT_ANTIGRAVITY -> LiquidGlassColors.ElectricCyan
        SyncSourceTag.FIRESTORE_CACHED -> LiquidGlassColors.WarmGold
        SyncSourceTag.LOCAL_CACHE -> LiquidGlassColors.SunsetOrange
    }

    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 14.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                Box(
                    modifier = Modifier
                        .height(8.dp)
                        .width(8.dp)
                        .clip(CircleShape)
                        .background(badgeColor)
                )
                Text(
                    text = "AGENTIC TELEMETRY",
                    style = conthraxStyle(13.5f, LiquidGlassColors.PrimaryText),
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            }
            Text(
                text = "${state.sourceTag.label} · ${state.pairedHost.uppercase()} · $ageStr",
                style = conthraxStyle(7.6f, badgeColor),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
        }

        Box(
            modifier = Modifier
                .clip(CircleShape)
                .background(Color.White.copy(alpha = 0.08f))
                .border(1.dp, LiquidGlassColors.ElectricCyan.copy(alpha = 0.35f), CircleShape)
                .clickable(onClick = onRefresh)
                .padding(horizontal = 12.dp, vertical = 7.dp),
        ) {
            Text(
                text = if (state.isSyncing) "SYNC..." else "↻ SYNC",
                style = conthraxStyle(8.5f, LiquidGlassColors.ElectricCyan),
            )
        }
    }
}

@Composable
private fun TabBarRow(
    selected: AndroidDashboardTab,
    onSelect: (AndroidDashboardTab) -> Unit,
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 14.dp)
            .clip(RoundedCornerShape(14.dp))
            .background(Color.White.copy(alpha = 0.05f))
            .padding(4.dp),
        horizontalArrangement = Arrangement.spacedBy(4.dp),
    ) {
        AndroidDashboardTab.entries.forEach { tab ->
            val isSel = tab == selected
            Box(
                modifier = Modifier
                    .weight(1f)
                    .clip(RoundedCornerShape(10.dp))
                    .background(if (isSel) LiquidGlassColors.ElectricCyan else Color.Transparent)
                    .clickable { onSelect(tab) }
                    .padding(vertical = 8.dp),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = tab.label,
                    style = conthraxStyle(
                        8.2f,
                        if (isSel) LiquidGlassColors.ObsidianBase else LiquidGlassColors.SecondaryText,
                    ),
                    maxLines = 1,
                )
            }
        }
    }
}

@Composable
private fun HudOverviewTab(
    state: TelemetryUiState,
    payload: TelemetryPayload,
) {
    val cl = payload.cloudLedger
    val macEpoch = state.macSnapshotEpoch
    val gemEpoch = if (state.sourceTag == SyncSourceTag.DIRECT_ANTIGRAVITY) state.effectiveEpoch else macEpoch
    val nowEpoch = state.nowEpoch

    // 1. Separated AI STUDIO + CLOUD $300 Ledger Card (Compact Dual Bucket)
    LiquidGlassCard(accentTint = LiquidGlassColors.WarmGold, contentPadding = 12.dp) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text("CREDIT LEDGER", style = conthraxStyle(9f, LiquidGlassColors.SecondaryText))
                Spacer(modifier = Modifier.weight(1f))
                Text(
                    text = if (state.sourceTag == SyncSourceTag.DIRECT_ANTIGRAVITY) "MAC SLEEPING · CACHED"
                    else "LIVE BALANCES",
                    style = conthraxStyle(7.4f, LiquidGlassColors.MutedText),
                )
            }

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(12.dp))
                        .background(Color.White.copy(alpha = 0.05f))
                        .padding(10.dp),
                ) {
                    Text("AI STUDIO", style = conthraxStyle(8.2f, LiquidGlassColors.WarmGold))
                    Spacer(modifier = Modifier.height(3.dp))
                    Text(
                        text = "$${String.format("%.2f", cl.aiStudioAvailableUsd)}",
                        style = conthraxStyle(17f, LiquidGlassColors.PrimaryText),
                    )
                    Text(
                        text = "PREPAY + \$${cl.gdpMonthlyRemainingUsd.roundToInt()} GDP",
                        style = conthraxStyle(7.0f, LiquidGlassColors.MutedText),
                    )
                }

                Column(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(12.dp))
                        .background(Color.White.copy(alpha = 0.05f))
                        .padding(10.dp),
                ) {
                    Text("CLOUD", style = conthraxStyle(8.2f, LiquidGlassColors.ElectricCyan))
                    Spacer(modifier = Modifier.height(3.dp))
                    Text(
                        text = "$${String.format("%.2f", cl.freeTrialRemainingUsd)}",
                        style = conthraxStyle(17f, LiquidGlassColors.PrimaryText),
                    )
                    Text(
                        text = "${cl.daysToFreeTrialExpiry}D LEFT · TRIAL",
                        style = conthraxStyle(7.0f, LiquidGlassColors.MutedText),
                    )
                }
            }
        }
    }

    // 2. GEMINI MODELS (ANTIGRAVITY)
    if (state.showAgySection) {
        val g5 = payload.geminiUsage.fiveHourGauge
        val g7 = payload.geminiUsage.weeklyGauge
        val g5Rst = TelemetryFormatters.adjustSecondsRemaining(g5.effectiveSecondsToReset, gemEpoch, nowEpoch)
        val g7Rst = TelemetryFormatters.adjustSecondsRemaining(g7.secondsUntilReset ?: 0, gemEpoch, nowEpoch)

        QuotaClusterCard(
            header = "GEMINI MODELS",
            subHeader = state.gaugeClusterMode.badge,
            accentTint = LiquidGlassColors.ElectricCyan,
            primaryAccentColor = LiquidGlassColors.gaugeColor(g5.pctRemaining),
            secondaryAccentColor = LiquidGlassColors.gaugeColor(g7.pctRemaining),
            fiveHour = g5,
            weekly = g7,
            rem5hSeconds = g5Rst,
            rem7dSeconds = g7Rst,
            gaugeMode = state.gaugeClusterMode,
            paceStyle = state.paceVisualStyle,
        )
    }

    // 3. GEMINI CHAT (Optional Mac-synced)
    if (state.showChatSection) {
        val web = payload.geminiUsage.geminiWebGauge
        val (lead5, trail5) = LiquidGlassColors.usageBarColors(web.pct5hUsed)
        val (lead7, trail7) = LiquidGlassColors.usageBarColors(web.pct7dUsed)

        LiquidGlassCard(accentTint = LiquidGlassColors.ElectricBlue, contentPadding = 12.dp) {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(modifier = Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                    Text("GEMINI CHAT", style = conthraxStyle(9.5f, LiquidGlassColors.ElectricBlue))
                    Spacer(modifier = Modifier.weight(1f))
                    Text(
                        text = web.planLabel ?: "WEB USAGE",
                        style = conthraxStyle(7.5f, LiquidGlassColors.MutedText),
                    )
                }

                Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Row(modifier = Modifier.fillMaxWidth()) {
                        Text("CURRENT 5H · ${web.pct5hUsed.roundToInt()}% USED", style = conthraxStyle(8.4f, trail5))
                        Spacer(modifier = Modifier.weight(1f))
                        Text(web.reset5hLabel ?: "Ready", style = conthraxStyle(7.8f, LiquidGlassColors.SecondaryText))
                    }
                    LiquidProgressBar(fraction = web.pct5hUsed / 100.0, leadColor = lead5, trailColor = trail5, height = 7.dp)
                }

                Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Row(modifier = Modifier.fillMaxWidth()) {
                        Text("WEEKLY · ${web.pct7dUsed.roundToInt()}% USED", style = conthraxStyle(8.4f, trail7))
                        Spacer(modifier = Modifier.weight(1f))
                        Text(web.reset7dLabel ?: "Ready", style = conthraxStyle(7.8f, LiquidGlassColors.SecondaryText))
                    }
                    LiquidProgressBar(fraction = web.pct7dUsed / 100.0, leadColor = lead7, trailColor = trail7, height = 7.dp)
                }
            }
        }
    }

    // 4. CLAUDE QUOTA
    val cu = payload.claudeUsage
    if (state.showClaudeSection && cu != null) {
        val c5 = cu.fiveHourGauge
        val c7 = cu.weeklyGauge
        val c5Rst = TelemetryFormatters.adjustSecondsRemaining(c5.effectiveSecondsToReset, macEpoch, nowEpoch)
        val c7Rst = TelemetryFormatters.adjustSecondsRemaining(c7.secondsUntilReset ?: 0, macEpoch, nowEpoch)

        QuotaClusterCard(
            header = "CLAUDE",
            subHeader = if (state.sourceTag == SyncSourceTag.DIRECT_ANTIGRAVITY) "MAC SNAPSHOT" else (cu.subscriptionType ?: "MAX").uppercase(),
            accentTint = LiquidGlassColors.ClaudeTerracotta,
            primaryAccentColor = LiquidGlassColors.ClaudeTerracotta,
            secondaryAccentColor = LiquidGlassColors.ClaudeTerracotta,
            fiveHour = c5,
            weekly = c7,
            rem5hSeconds = c5Rst,
            rem7dSeconds = c7Rst,
            gaugeMode = state.gaugeClusterMode,
            paceStyle = state.paceVisualStyle,
        )
    }

    // 5. Arbitrage / Alert Banner
    if (!payload.arbitrageAlert.isNullOrBlank()) {
        LiquidGlassCard(accentTint = LiquidGlassColors.SunsetOrange, contentPadding = 12.dp) {
            Text(
                text = "ALERT · ${payload.arbitrageAlert}",
                style = conthraxStyle(8.5f, LiquidGlassColors.WarmGold),
            )
        }
    }
}

@Composable
private fun QuotaClusterCard(
    header: String,
    subHeader: String,
    accentTint: Color,
    primaryAccentColor: Color,
    secondaryAccentColor: Color,
    fiveHour: FiveHourGauge,
    weekly: WeeklyGauge,
    rem5hSeconds: Int,
    rem7dSeconds: Int,
    gaugeMode: GaugeClusterMode,
    paceStyle: PaceVisualStyle,
) {
    val sub5 = TelemetryFormatters.formatDuration(rem5hSeconds)
    val sub7 = TelemetryFormatters.formatDuration(rem7dSeconds)
    val isClaude = header.equals("CLAUDE", ignoreCase = true)
    val title5h = if (isClaude) "CLAUDE 5H" else "5H LIMIT"
    val title7d = if (isClaude) "CLAUDE WK" else "WEEKLY"

    LiquidGlassCard(accentTint = accentTint, contentPadding = 12.dp) {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(modifier = Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                Text(header, style = conthraxStyle(9.5f, accentTint))
                Spacer(modifier = Modifier.weight(1f))
                Text(subHeader, style = conthraxStyle(7.4f, LiquidGlassColors.MutedText))
            }

            if (gaugeMode == GaugeClusterMode.CLASSIC) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceEvenly,
                ) {
                    CircularQuotaGauge(
                        title = "5H",
                        remainingPct = fiveHour.pctRemaining,
                        subtitle = sub5,
                        accentColor = primaryAccentColor,
                        paceRatio = fiveHour.paceRatio,
                        peakPaceRatio = fiveHour.peakPaceRatio,
                        projectedRemPct = fiveHour.projectedRemAtResetPct,
                        willExhaust = fiveHour.willExhaustBeforeReset == true,
                        paceStyle = paceStyle,
                        size = 104.dp,
                    )
                    CircularQuotaGauge(
                        title = "WK",
                        remainingPct = weekly.pctRemaining,
                        subtitle = sub7,
                        accentColor = secondaryAccentColor,
                        paceRatio = weekly.paceRatio,
                        peakPaceRatio = weekly.peakPaceRatio,
                        projectedRemPct = weekly.projectedRemAtResetPct,
                        willExhaust = weekly.willExhaustBeforeReset == true,
                        paceStyle = paceStyle,
                        size = 104.dp,
                    )
                }

                val p5 = fiveHour.paceRatio ?: 0.0
                val p7 = weekly.paceRatio ?: 0.0
                if (p5 > 0.05 || p7 > 0.05) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                    ) {
                        val elapsed5 = TelemetryFormatters.computeTimeElapsedPct(rem5hSeconds, 5.0 * 3600.0, fiveHour.pctUsed) / 100.0
                        val elapsed7 = TelemetryFormatters.computeTimeElapsedPct(rem7dSeconds, 7.0 * 86400.0, weekly.pctUsed) / 100.0
                        val eta5 = if (fiveHour.willExhaustBeforeReset == true && fiveHour.etaExhaustionSeconds != null) {
                            "5H ETA ${TelemetryFormatters.formatETA(fiveHour.etaExhaustionSeconds)}"
                        } else {
                            TelemetryFormatters.formatTachCallout(p5, fiveHour.pctRemaining, elapsed5)
                        }
                        val eta7 = TelemetryFormatters.formatTachCallout(p7, weekly.pctRemaining, elapsed7)
                        Text(eta5, style = conthraxStyle(7.2f, LiquidGlassColors.paceColor(p5, fiveHour.willExhaustBeforeReset == true)))
                        Text(eta7, style = conthraxStyle(7.2f, LiquidGlassColors.paceColor(p7, weekly.willExhaustBeforeReset == true)))
                    }
                }
            } else {
                val elapsed5h = TelemetryFormatters.computeTimeElapsedPct(
                    resetSeconds = rem5hSeconds,
                    windowTotalSeconds = 18_000.0,
                    usedPct = fiveHour.pctUsed,
                )
                val elapsed7d = TelemetryFormatters.computeTimeElapsedPct(
                    resetSeconds = rem7dSeconds,
                    windowTotalSeconds = 604_800.0,
                    usedPct = weekly.pctUsed,
                )

                MacTachHudRow(
                    title = title5h,
                    rstLabel = sub5,
                    usedPct = fiveHour.pctUsed,
                    remainingPct = fiveHour.pctRemaining,
                    timeElapsedPct = elapsed5h,
                    paceRatio = fiveHour.paceRatio ?: 0.0,
                    peakPaceRatio = fiveHour.peakPaceRatio ?: fiveHour.paceRatio ?: 0.0,
                    burnRateText = String.format("%.1f%%/HR", fiveHour.burnPctPerHour ?: 0.0),
                    willExhaust = fiveHour.willExhaustBeforeReset == true,
                    resetSeconds = rem5hSeconds,
                    mode = gaugeMode,
                    resetLabelColor = if (isClaude) LiquidGlassColors.ClaudeTerracotta else LiquidGlassColors.ElectricCyan,
                )

                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(1.dp)
                        .background(Color.White.copy(alpha = 0.09f)),
                )

                MacTachHudRow(
                    title = title7d,
                    rstLabel = sub7,
                    usedPct = weekly.pctUsed,
                    remainingPct = weekly.pctRemaining,
                    timeElapsedPct = elapsed7d,
                    paceRatio = weekly.paceRatio ?: 0.0,
                    peakPaceRatio = weekly.peakPaceRatio ?: weekly.paceRatio ?: 0.0,
                    burnRateText = String.format("%.1f%%/D", weekly.burnPctPerDay ?: 0.0),
                    willExhaust = weekly.willExhaustBeforeReset == true,
                    resetSeconds = rem7dSeconds,
                    mode = gaugeMode,
                    resetLabelColor = if (isClaude) LiquidGlassColors.ClaudeTerracotta else LiquidGlassColors.ElectricCyan,
                )
            }
        }
    }
}

@Composable
private fun MacTachHudRow(
    title: String,
    rstLabel: String,
    usedPct: Double,
    remainingPct: Double,
    timeElapsedPct: Double,
    paceRatio: Double,
    peakPaceRatio: Double,
    burnRateText: String,
    willExhaust: Boolean,
    resetSeconds: Int,
    mode: GaugeClusterMode,
    resetLabelColor: Color,
) {
    val callout = TelemetryFormatters.formatMacTachCallout(
        usedPct = usedPct,
        timeElapsedPct = timeElapsedPct,
        paceRatio = paceRatio,
        willExhaust = willExhaust,
        resetSeconds = resetSeconds,
    )
    val calloutColor = when (callout.level) {
        "coral" -> LiquidGlassColors.CoralRed
        "gold" -> LiquidGlassColors.WarmGold
        else -> LiquidGlassColors.EmeraldGreen
    }
    val headlineText = if (mode == GaugeClusterMode.TANK_COUNTDOWN) {
        "${remainingPct.roundToInt()}% LEFT"
    } else {
        "${usedPct.roundToInt()}% BURNED"
    }
    val badgeText = if (mode == GaugeClusterMode.TANK_COUNTDOWN) {
        "${usedPct.roundToInt()}% USED"
    } else {
        "${remainingPct.roundToInt()}% LEFT"
    }

    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 2.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(14.dp),
    ) {
        Hybrid360Outer270TachGauge(
            title = title,
            subtitle = "RST $rstLabel",
            usedPct = usedPct,
            timeElapsedPct = timeElapsedPct,
            paceRatio = paceRatio,
            peakPaceRatio = peakPaceRatio,
            willExhaust = willExhaust,
            mode = mode,
            size = 76.dp,
        )

        Column(
            modifier = Modifier.weight(1f),
            verticalArrangement = Arrangement.spacedBy(4.dp),
        ) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween,
            ) {
                Text(
                    text = headlineText,
                    style = conthraxStyle(13.5f, LiquidGlassColors.PrimaryText),
                    maxLines = 1,
                )
                Box(
                    modifier = Modifier
                        .clip(RoundedCornerShape(6.dp))
                        .background(Color.White.copy(alpha = 0.06f))
                        .border(0.75.dp, Color.White.copy(alpha = 0.14f), RoundedCornerShape(6.dp))
                        .padding(horizontal = 6.dp, vertical = 2.dp),
                ) {
                    Text(
                        text = badgeText,
                        style = conthraxStyle(7.4f, LiquidGlassColors.SecondaryText),
                        maxLines = 1,
                    )
                }
            }

            Text(
                text = callout.text,
                style = conthraxStyle(9.4f, calloutColor),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )

            Text(
                text = "${String.format("%.1f", paceRatio)}x RPM · $burnRateText",
                style = conthraxStyle(7.8f, LiquidGlassColors.SecondaryText),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )

            if (willExhaust) {
                val emptyClk = min(100, (timeElapsedPct + (remainingPct / max(0.25, paceRatio))).roundToInt())
                Text(
                    text = "EMPTY @ ${emptyClk}% · $rstLabel",
                    style = conthraxStyle(7.8f, LiquidGlassColors.WarmGold),
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            } else {
                Text(
                    text = "${timeElapsedPct.roundToInt()}% CLK · RST $rstLabel",
                    style = conthraxStyle(7.8f, resetLabelColor),
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
            }
        }
    }
}

@Composable
private fun LedgerTab(state: TelemetryUiState, payload: TelemetryPayload) {
    val cl = payload.cloudLedger

    LiquidGlassCard(accentTint = LiquidGlassColors.WarmGold, contentPadding = 12.dp) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(modifier = Modifier.fillMaxWidth()) {
                Text("AI STUDIO & CLOUD LEDGER", style = conthraxStyle(9.5f, LiquidGlassColors.WarmGold))
                Spacer(modifier = Modifier.weight(1f))
                Text(cl.syncStatus.uppercase(), style = conthraxStyle(7.5f, LiquidGlassColors.EmeraldGreen))
            }
            MetricRow("AI STUDIO TOTAL", "$${String.format("%.2f", cl.aiStudioAvailableUsd)}", LiquidGlassColors.WarmGold)
            MetricRow("  PREPAY WALLET", "$${String.format("%.2f", cl.prepayRemainingUsd ?: 0.0)}", LiquidGlassColors.PrimaryText)
            MetricRow("  GDP MONTHLY", "$${String.format("%.2f", cl.gdpMonthlyRemainingUsd)} / $${String.format("%.0f", cl.gdpMonthlyInitialUsd)}", LiquidGlassColors.PrimaryText)
            MetricRow("CLOUD \$300 TRIAL", "$${String.format("%.2f", cl.freeTrialRemainingUsd)} (${cl.daysToFreeTrialExpiry}D LEFT)", LiquidGlassColors.ElectricCyan)
            MetricRow("UNSETTLED LIVE SPEND", "$${String.format("%.4f", cl.unsettledLiveUsd)}", LiquidGlassColors.SunsetOrange)
            MetricRow("TARGET BURN (GDP)", "$${String.format("%.2f", cl.targetDailyBurnGdpUsd)} / DAY", LiquidGlassColors.SecondaryText)
        }
    }

    if (cl.grants.isNotEmpty()) {
        LiquidGlassCard(accentTint = LiquidGlassColors.ElectricCyan, contentPadding = 12.dp) {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text("CREDIT GRANTS (${cl.grants.size})", style = conthraxStyle(9.5f, LiquidGlassColors.ElectricCyan))
                cl.grants.forEach { g ->
                    val frac = if (g.initialUsd > 0.0) max(0.0, g.remainingUsd / g.initialUsd) else 0.0
                    val barClr = LiquidGlassColors.remainingBarColor(frac, LiquidGlassColors.ElectricCyan)
                    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Row(modifier = Modifier.fillMaxWidth()) {
                            Text(
                                text = g.creditName.ifBlank { g.creditId },
                                style = conthraxStyle(8.4f, LiquidGlassColors.PrimaryText),
                                modifier = Modifier.weight(1f),
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis,
                            )
                            Text(
                                text = "$${String.format("%.2f", g.remainingUsd)}",
                                style = conthraxStyle(8.8f, barClr),
                            )
                        }
                        LiquidProgressBar(fraction = frac, leadColor = barClr.copy(alpha = 0.7f), trailColor = barClr, height = 5.dp)
                        Text("EXPIRES ${g.expiresDate}", style = conthraxStyle(7.0f, LiquidGlassColors.MutedText))
                    }
                }
            }
        }
    }

    if (cl.unsettledByModel.isNotEmpty()) {
        LiquidGlassCard(accentTint = LiquidGlassColors.SunsetOrange, contentPadding = 12.dp) {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("UNSETTLED BY MODEL", style = conthraxStyle(9.2f, LiquidGlassColors.SunsetOrange))
                cl.unsettledByModel.forEach { m ->
                    MetricRow(
                        label = "${m.model} (${m.calls} CALLS)",
                        value = "$${String.format("%.4f", m.usd)}",
                        valueColor = LiquidGlassColors.PrimaryText,
                    )
                }
            }
        }
    }
}

@Composable
private fun LiveFeedTab(payload: TelemetryPayload) {
    val calls = payload.cloudLedger.liveMonitoringCalls
    LiquidGlassCard(accentTint = LiquidGlassColors.ElectricCyan, contentPadding = 12.dp) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text("CLOUD MONITORING CALLS (<60S)", style = conthraxStyle(9.5f, LiquidGlassColors.ElectricCyan))
            if (calls.isEmpty()) {
                Text("No recent metered API calls in current window.", style = conthraxStyle(8.5f, LiquidGlassColors.SecondaryText))
            } else {
                calls.take(15).forEach { c ->
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(8.dp))
                            .background(Color.White.copy(alpha = 0.04f))
                            .padding(8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(c.model, style = conthraxStyle(8.2f, LiquidGlassColors.PrimaryText), maxLines = 1, overflow = TextOverflow.Ellipsis)
                            Text("${c.local.ifBlank { c.utc }} · ${c.detail}", style = conthraxStyle(7.0f, LiquidGlassColors.MutedText), maxLines = 1, overflow = TextOverflow.Ellipsis)
                        }
                        Text(
                            text = "$${String.format("%.4f", c.costUsd)}",
                            style = conthraxStyle(8.5f, if (c.settled) LiquidGlassColors.EmeraldGreen else LiquidGlassColors.WarmGold),
                        )
                    }
                }
            }
        }
    }

    val models5h = payload.geminiUsage.models5h
    if (models5h.isNotEmpty()) {
        LiquidGlassCard(accentTint = LiquidGlassColors.ElectricBlue, contentPadding = 12.dp) {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("5H ANTIGRAVITY MODELS", style = conthraxStyle(9.2f, LiquidGlassColors.ElectricBlue))
                models5h.forEach { m ->
                    MetricRow(
                        label = "${m.model} (${m.turns}T)",
                        value = TelemetryFormatters.formatTokens(m.totalTokens),
                        valueColor = LiquidGlassColors.ElectricCyan,
                    )
                }
            }
        }
    }
}

@Composable
private fun SettingsTab(state: TelemetryUiState, viewModel: TelemetryAndroidViewModel) {
    // 1. Battery & Polling Controls
    LiquidGlassCard(accentTint = LiquidGlassColors.EmeraldGreen, contentPadding = 12.dp) {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Text("BATTERY & POLLING CADENCE", style = conthraxStyle(9.5f, LiquidGlassColors.EmeraldGreen))
            Text(
                text = "Foreground polling stops the instant you leave the app. Background updates ONLY run when the Home Widget is placed, batched by Android OS.",
                style = conthraxStyle(7.6f, LiquidGlassColors.SecondaryText),
            )

            Text("OPEN-APP POLL INTERVAL", style = conthraxStyle(8.2f, LiquidGlassColors.PrimaryText))
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                listOf(30 to "30S", 60 to "1M", 300 to "5M", 0 to "MANUAL").forEach { (sec, lbl) ->
                    ActionChip(
                        label = lbl,
                        selected = state.foregroundPollSeconds == sec,
                        selectedColor = LiquidGlassColors.ElectricCyan,
                        modifier = Modifier.weight(1f),
                        onClick = { viewModel.setForegroundPollSeconds(sec) },
                    )
                }
            }

            Text("HOME WIDGET BACKGROUND SYNC", style = conthraxStyle(8.2f, LiquidGlassColors.PrimaryText))
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                listOf(15 to "15M", 30 to "30M", 60 to "60M", 0 to "MANUAL").forEach { (mins, lbl) ->
                    ActionChip(
                        label = lbl,
                        selected = state.widgetSyncMinutes == mins,
                        selectedColor = LiquidGlassColors.WarmGold,
                        modifier = Modifier.weight(1f),
                        onClick = { viewModel.setWidgetSyncMinutes(mins) },
                    )
                }
            }

            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                ActionChip(
                    label = "BATTERY SAVER PAUSE: ${if (state.batterySaverAutoPause) "ON" else "OFF"}",
                    selected = state.batterySaverAutoPause,
                    selectedColor = LiquidGlassColors.EmeraldGreen,
                    modifier = Modifier.weight(1f),
                    onClick = { viewModel.toggleBatterySaverAutoPause() },
                )
            }
            if (state.hasOfflineAgyToken) {
                ActionChip(
                    label = "MAC-OFF DIRECT GEMINI SYNC: ${if (state.directAgyFallbackEnabled) "ON" else "OFF"}",
                    selected = state.directAgyFallbackEnabled,
                    selectedColor = LiquidGlassColors.ElectricCyan,
                    modifier = Modifier.fillMaxWidth(),
                    onClick = { viewModel.toggleDirectAgyFallback() },
                )
            }
        }
    }

    // 2. Surface Theme & Visual Gauges
    LiquidGlassCard(accentTint = LiquidGlassColors.ElectricCyan, contentPadding = 12.dp) {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Text("THEME & VISUAL GLASS", style = conthraxStyle(9.5f, LiquidGlassColors.ElectricCyan))

            Text("APP SURFACE STYLE", style = conthraxStyle(8.0f, LiquidGlassColors.SecondaryText))
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                ActionChip(
                    label = "MAC LIQUID GLASS",
                    selected = state.useMacLiquidGlass,
                    selectedColor = LiquidGlassColors.ElectricCyan,
                    modifier = Modifier.weight(1f),
                    onClick = { viewModel.setMacLiquidGlass(true) },
                )
                ActionChip(
                    label = "OBSIDIAN STEALTH",
                    selected = !state.useMacLiquidGlass,
                    selectedColor = LiquidGlassColors.WarmGold,
                    modifier = Modifier.weight(1f),
                    onClick = { viewModel.setMacLiquidGlass(false) },
                )
            }

            Text("HOME WIDGET TRANSPARENCY", style = conthraxStyle(8.0f, LiquidGlassColors.SecondaryText))
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                ActionChip(
                    label = "FROSTED GLASS",
                    selected = state.widgetFrostedGlass,
                    selectedColor = LiquidGlassColors.ElectricCyan,
                    modifier = Modifier.weight(1f),
                    onClick = { viewModel.setWidgetFrostedGlass(true) },
                )
                ActionChip(
                    label = "SOLID OBSIDIAN",
                    selected = !state.widgetFrostedGlass,
                    selectedColor = LiquidGlassColors.WarmGold,
                    modifier = Modifier.weight(1f),
                    onClick = { viewModel.setWidgetFrostedGlass(false) },
                )
            }

            Text("GAUGE ARCHITECTURE", style = conthraxStyle(8.0f, LiquidGlassColors.SecondaryText))
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState()),
                horizontalArrangement = Arrangement.spacedBy(6.dp),
            ) {
                GaugeClusterMode.entries.forEach { m ->
                    ActionChip(
                        label = m.label,
                        selected = state.gaugeClusterMode == m,
                        selectedColor = LiquidGlassColors.ElectricCyan,
                        onClick = { viewModel.setGaugeClusterMode(m) },
                    )
                }
            }

            Text("PACE OVERLAY STYLE", style = conthraxStyle(8.0f, LiquidGlassColors.SecondaryText))
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                PaceVisualStyle.entries.forEach { s ->
                    ActionChip(
                        label = s.label,
                        selected = state.paceVisualStyle == s,
                        selectedColor = LiquidGlassColors.WarmGold,
                        modifier = Modifier.weight(1f),
                        onClick = { viewModel.setPaceVisualStyle(s) },
                    )
                }
            }

            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                ActionChip(
                    label = "GEM: ${if (state.showAgySection) "ON" else "OFF"}",
                    selected = state.showAgySection,
                    selectedColor = LiquidGlassColors.ElectricCyan,
                    modifier = Modifier.weight(1f),
                    onClick = { viewModel.toggleShowAgy() },
                )
                ActionChip(
                    label = "CHAT: ${if (state.showChatSection) "ON" else "OFF"}",
                    selected = state.showChatSection,
                    selectedColor = LiquidGlassColors.ElectricBlue,
                    modifier = Modifier.weight(1f),
                    onClick = { viewModel.toggleShowChat() },
                )
                ActionChip(
                    label = "CLD: ${if (state.showClaudeSection) "ON" else "OFF"}",
                    selected = state.showClaudeSection,
                    selectedColor = LiquidGlassColors.ClaudeTerracotta,
                    modifier = Modifier.weight(1f),
                    onClick = { viewModel.toggleShowClaude() },
                )
            }
        }
    }

    // 3. Pairing Status
    LiquidGlassCard(accentTint = LiquidGlassColors.CoralRed, contentPadding = 12.dp) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text("PAIRED COMPUTER", style = conthraxStyle(9.2f, LiquidGlassColors.PrimaryText))
            MetricRow("HOST", state.pairedHost.uppercase(), LiquidGlassColors.ElectricCyan)
            MetricRow("MAC-OFF GEMINI TOKEN", if (state.hasOfflineAgyToken) "PROVISIONED" else "NOT INCLUDED", if (state.hasOfflineAgyToken) LiquidGlassColors.EmeraldGreen else LiquidGlassColors.WarmGold)
            Spacer(modifier = Modifier.height(4.dp))
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(12.dp))
                    .background(LiquidGlassColors.CoralRed.copy(alpha = 0.16f))
                    .border(1.dp, LiquidGlassColors.CoralRed.copy(alpha = 0.5f), RoundedCornerShape(12.dp))
                    .clickable { viewModel.unpairDevice() }
                    .padding(vertical = 10.dp),
                contentAlignment = Alignment.Center,
            ) {
                Text("UNPAIR & CLEAR CREDENTIALS", style = conthraxStyle(8.8f, LiquidGlassColors.CoralRed))
            }
        }
    }
}

@Composable
private fun ActionChip(
    label: String,
    selected: Boolean,
    selectedColor: Color,
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
) {
    Box(
        modifier = modifier
            .clip(RoundedCornerShape(10.dp))
            .background(if (selected) selectedColor else Color.White.copy(alpha = 0.08f))
            .clickable(onClick = onClick)
            .padding(horizontal = 10.dp, vertical = 8.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            text = label,
            style = conthraxStyle(
                7.6f,
                if (selected) LiquidGlassColors.ObsidianBase else LiquidGlassColors.PrimaryText,
            ),
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
    }
}

@Composable
private fun MetricRow(label: String, value: String, valueColor: Color) {
    Row(modifier = Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Text(
            text = label,
            style = conthraxStyle(8.0f, LiquidGlassColors.SecondaryText),
            modifier = Modifier.weight(1f),
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
        Text(
            text = value,
            style = conthraxStyle(8.8f, valueColor),
            maxLines = 1,
        )
    }
}
