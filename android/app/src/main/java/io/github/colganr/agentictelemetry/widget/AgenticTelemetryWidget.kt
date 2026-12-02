package io.github.colganr.agentictelemetry.widget

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.action.ActionParameters
import androidx.glance.action.actionStartActivity
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.action.ActionCallback
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import io.github.colganr.agentictelemetry.MainActivity
import io.github.colganr.agentictelemetry.data.SecureSyncStore
import io.github.colganr.agentictelemetry.data.TelemetryFormatters
import io.github.colganr.agentictelemetry.data.TelemetryRepository
import io.github.colganr.agentictelemetry.ui.theme.LiquidGlassColors
import kotlin.math.roundToInt

object TelemetryWidgetUpdater {
    suspend fun updateAll(context: Context) {
        runCatching {
            val manager = GlanceAppWidgetManager(context)
            val ids = manager.getGlanceIds(AgenticTelemetryWidget::class.java)
            ids.forEach { id ->
                AgenticTelemetryWidget().update(context, id)
            }
        }
    }
}

class RefreshWidgetAction : ActionCallback {
    override suspend fun onAction(
        context: Context,
        glanceId: GlanceId,
        parameters: ActionParameters,
    ) {
        val store = SecureSyncStore(context)
        if (store.isPaired()) {
            TelemetryRepository(store).fetchOnce(allowDirectAgyFallback = store.directAgyFallbackEnabled)
        }
        AgenticTelemetryWidget().update(context, glanceId)
    }
}

class TelemetryWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = AgenticTelemetryWidget()

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        val store = SecureSyncStore(context)
        if (store.isPaired()) {
            TelemetrySyncWorker.schedule(context, store.widgetSyncMinutes)
        }
    }

    override fun onDisabled(context: Context) {
        TelemetrySyncWorker.schedule(context, 0)
        super.onDisabled(context)
    }
}

class AgenticTelemetryWidget : GlanceAppWidget() {
    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val store = SecureSyncStore(context)
        val repo = TelemetryRepository(store)
        val cached = repo.loadCachedImmediately()
        val isPaired = store.isPaired()
        val showAgy = store.showAgySection
        val showClaude = store.showClaudeSection
        val showChat = store.showGeminiChatSection ?: (cached?.payload?.config?.hudShowGeminiChat ?: false)
        val frostedGlass = store.widgetFrostedGlass

        provideContent {
            WidgetContent(
                isPaired = isPaired,
                cached = cached,
                showAgy = showAgy,
                showClaude = showClaude,
                showChat = showChat,
                frostedGlass = frostedGlass,
            )
        }
    }

    @Composable
    private fun WidgetContent(
        isPaired: Boolean,
        cached: io.github.colganr.agentictelemetry.data.SyncResult?,
        showAgy: Boolean,
        showClaude: Boolean,
        showChat: Boolean,
        frostedGlass: Boolean,
    ) {
        val rimColor = ColorProvider(if (frostedGlass) Color(0x4DFFFFFF) else Color(0x28FFFFFF))
        val bgColor = ColorProvider(if (frostedGlass) Color(0xA8111622) else Color(0xFF0E1016))
        val chipBg = ColorProvider(if (frostedGlass) Color(0x5A232B3D) else Color(0xFF1A1D26))
        val cyan = ColorProvider(LiquidGlassColors.ElectricCyan)
        val gold = ColorProvider(LiquidGlassColors.WarmGold)
        val terracotta = ColorProvider(LiquidGlassColors.ClaudeTerracotta)
        val primary = ColorProvider(LiquidGlassColors.PrimaryText)
        val secondary = ColorProvider(Color(0xB8EBEBEF))

        Box(
            modifier = GlanceModifier
                .fillMaxSize()
                .background(rimColor)
                .cornerRadius(19.dp)
                .padding(1.dp)
                .clickable(actionStartActivity<MainActivity>()),
        ) {
            Column(
                modifier = GlanceModifier
                    .fillMaxSize()
                    .background(bgColor)
                    .cornerRadius(18.dp)
                    .padding(12.dp),
            ) {
            Row(
                modifier = GlanceModifier.fillMaxWidth(),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(
                    text = "AGENTIC TELEMETRY",
                    style = TextStyle(color = cyan, fontSize = 11.sp, fontWeight = FontWeight.Bold),
                )
                Spacer(modifier = GlanceModifier.defaultWeight())
                if (cached != null) {
                    Text(
                        text = TelemetryFormatters.formatRelativeAge(cached.effectiveEpoch),
                        style = TextStyle(color = secondary, fontSize = 9.sp),
                    )
                    Spacer(modifier = GlanceModifier.width(8.dp))
                }
                Box(
                    modifier = GlanceModifier
                        .background(chipBg)
                        .cornerRadius(10.dp)
                        .padding(horizontal = 8.dp, vertical = 3.dp)
                        .clickable(actionRunCallback<RefreshWidgetAction>()),
                ) {
                    Text(
                        text = "↻ SYNC",
                        style = TextStyle(color = cyan, fontSize = 9.sp, fontWeight = FontWeight.Bold),
                    )
                }
            }

            Spacer(modifier = GlanceModifier.height(8.dp))

            if (!isPaired || cached == null) {
                Box(
                    modifier = GlanceModifier.fillMaxSize(),
                    contentAlignment = Alignment.Center,
                ) {
                    Text(
                        text = if (!isPaired) "TAP TO PAIR WITH MAC" else "WAITING FOR FIRST SYNC · TAP ↻",
                        style = TextStyle(color = gold, fontSize = 11.sp, fontWeight = FontWeight.Bold),
                    )
                }
                return@Column
            }

            val p = cached.payload
            val nowEpoch = System.currentTimeMillis() / 1000L

            // Ledger row: Separated AI Studio & Cloud $300 Trial
            Row(
                modifier = GlanceModifier
                    .fillMaxWidth()
                    .background(chipBg)
                    .cornerRadius(10.dp)
                    .padding(horizontal = 10.dp, vertical = 6.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(
                    text = "AI STUDIO $${String.format("%.2f", p.cloudLedger.aiStudioAvailableUsd)}",
                    style = TextStyle(color = gold, fontSize = 10.sp, fontWeight = FontWeight.Bold),
                )
                Spacer(modifier = GlanceModifier.defaultWeight())
                Text(
                    text = "CLOUD $${String.format("%.2f", p.cloudLedger.freeTrialRemainingUsd)}",
                    style = TextStyle(color = cyan, fontSize = 10.sp, fontWeight = FontWeight.Bold),
                )
            }

            Spacer(modifier = GlanceModifier.height(8.dp))

            if (showAgy) {
                val g5Rem = p.geminiUsage.fiveHourGauge.pctRemaining.roundToInt()
                val g5Clr = ColorProvider(LiquidGlassColors.gaugeColor(p.geminiUsage.fiveHourGauge.pctRemaining))
                val g5Rst = TelemetryFormatters.formatDuration(
                    TelemetryFormatters.adjustSecondsRemaining(
                        p.geminiUsage.fiveHourGauge.effectiveSecondsToReset,
                        cached.effectiveEpoch,
                        nowEpoch,
                    )
                )
                val g7Rem = p.geminiUsage.weeklyGauge.pctRemaining.roundToInt()
                val g7Clr = ColorProvider(LiquidGlassColors.gaugeColor(p.geminiUsage.weeklyGauge.pctRemaining))
                val g7Rst = TelemetryFormatters.formatDuration(
                    TelemetryFormatters.adjustSecondsRemaining(
                        p.geminiUsage.weeklyGauge.secondsUntilReset ?: 0,
                        cached.effectiveEpoch,
                        nowEpoch,
                    )
                )
                Row(modifier = GlanceModifier.fillMaxWidth()) {
                    Text(
                        text = "GEM 5H $g5Rem% ($g5Rst)",
                        style = TextStyle(color = g5Clr, fontSize = 10.sp, fontWeight = FontWeight.Bold),
                    )
                    Spacer(modifier = GlanceModifier.defaultWeight())
                    Text(
                        text = "WK $g7Rem% ($g7Rst)",
                        style = TextStyle(color = g7Clr, fontSize = 10.sp, fontWeight = FontWeight.Bold),
                    )
                }
            }

            val cu = p.claudeUsage
            if (showClaude && cu != null) {
                Spacer(modifier = GlanceModifier.height(4.dp))
                val c5Rem = cu.fiveHourGauge.pctRemaining.roundToInt()
                val c5Rst = TelemetryFormatters.formatDuration(
                    TelemetryFormatters.adjustSecondsRemaining(
                        cu.fiveHourGauge.effectiveSecondsToReset,
                        cached.macSnapshotEpoch,
                        nowEpoch,
                    )
                )
                val c7Rem = cu.weeklyGauge.pctRemaining.roundToInt()
                val c7Rst = TelemetryFormatters.formatDuration(
                    TelemetryFormatters.adjustSecondsRemaining(
                        cu.weeklyGauge.secondsUntilReset ?: 0,
                        cached.macSnapshotEpoch,
                        nowEpoch,
                    )
                )
                Row(modifier = GlanceModifier.fillMaxWidth()) {
                    Text(
                        text = "CLD 5H $c5Rem% ($c5Rst)",
                        style = TextStyle(color = terracotta, fontSize = 10.sp, fontWeight = FontWeight.Bold),
                    )
                    Spacer(modifier = GlanceModifier.defaultWeight())
                    Text(
                        text = "WK $c7Rem% ($c7Rst)",
                        style = TextStyle(color = primary, fontSize = 10.sp, fontWeight = FontWeight.Bold),
                    )
                }
            }

            if (showChat) {
                Spacer(modifier = GlanceModifier.height(4.dp))
                val web = p.geminiUsage.geminiWebGauge
                val chat5Clr = ColorProvider(LiquidGlassColors.usageBarColor(web.pct5hUsed))
                Text(
                    text = "CHAT 5H ${web.pct5hUsed.roundToInt()}% USED · WK ${web.pct7dUsed.roundToInt()}% USED",
                    style = TextStyle(color = chat5Clr, fontSize = 9.sp, fontWeight = FontWeight.Bold),
                )
            }
            }
        }
    }
}
