package io.github.colganr.agentictelemetry.ui.components

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.github.colganr.agentictelemetry.data.GaugeClusterMode
import io.github.colganr.agentictelemetry.data.PaceVisualStyle
import io.github.colganr.agentictelemetry.ui.theme.LiquidGlassColors
import io.github.colganr.agentictelemetry.ui.theme.conthraxStyle
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

val LocalMacLiquidGlass = compositionLocalOf { true }

@Composable
fun TahoeLiquidBackdrop(
    enabled: Boolean,
    modifier: Modifier = Modifier,
    content: @Composable BoxScope.() -> Unit,
) {
    Box(
        modifier = modifier
            .fillMaxSize()
            .background(
                Brush.verticalGradient(
                    if (enabled) {
                        listOf(
                            Color(0xFF07090E),
                            Color(0xFF0E1424),
                            Color(0xFF080A0F),
                        )
                    } else {
                        listOf(
                            LiquidGlassColors.ObsidianBase,
                            Color(0xFF10131C),
                            LiquidGlassColors.ObsidianBase,
                        )
                    }
                )
            )
    ) {
        if (enabled) {
            Canvas(modifier = Modifier.fillMaxSize()) {
                val w = size.width
                val h = size.height
                drawCircle(
                    brush = Brush.radialGradient(
                        colors = listOf(
                            LiquidGlassColors.ElectricCyan.copy(alpha = 0.22f),
                            LiquidGlassColors.ElectricBlue.copy(alpha = 0.08f),
                            Color.Transparent,
                        ),
                        center = Offset(w * 0.12f, h * 0.14f),
                        radius = w * 0.72f,
                    ),
                    radius = w * 0.72f,
                    center = Offset(w * 0.12f, h * 0.14f),
                )
                drawCircle(
                    brush = Brush.radialGradient(
                        colors = listOf(
                            LiquidGlassColors.WarmGold.copy(alpha = 0.16f),
                            LiquidGlassColors.ClaudeTerracotta.copy(alpha = 0.07f),
                            Color.Transparent,
                        ),
                        center = Offset(w * 0.92f, h * 0.44f),
                        radius = w * 0.68f,
                    ),
                    radius = w * 0.68f,
                    center = Offset(w * 0.92f, h * 0.44f),
                )
                drawCircle(
                    brush = Brush.radialGradient(
                        colors = listOf(
                            LiquidGlassColors.ElectricBlue.copy(alpha = 0.18f),
                            Color.Transparent,
                        ),
                        center = Offset(w * 0.25f, h * 0.86f),
                        radius = w * 0.75f,
                    ),
                    radius = w * 0.75f,
                    center = Offset(w * 0.25f, h * 0.86f),
                )
            }
        }
        content()
    }
}

@Composable
fun LiquidGlassCard(
    modifier: Modifier = Modifier,
    cornerRadius: Dp = 18.dp,
    accentTint: Color = LiquidGlassColors.ElectricCyan,
    contentPadding: Dp = 12.dp,
    content: @Composable BoxScope.() -> Unit,
) {
    val shape = RoundedCornerShape(cornerRadius)
    val isMacGlass = LocalMacLiquidGlass.current
    val baseModifier = if (isMacGlass) {
        modifier.shadow(
            elevation = 10.dp,
            shape = shape,
            ambientColor = Color.Black,
            spotColor = accentTint.copy(alpha = 0.28f),
        )
    } else modifier

    Box(
        modifier = baseModifier
            .clip(shape)
            .background(
                brush = Brush.verticalGradient(
                    colors = if (isMacGlass) {
                        listOf(
                            LiquidGlassColors.SmokedGlassFill.copy(alpha = 0.56f),
                            LiquidGlassColors.ObsidianBase.copy(alpha = 0.66f),
                        )
                    } else {
                        listOf(
                            LiquidGlassColors.SmokedGlassFill.copy(alpha = 0.90f),
                            LiquidGlassColors.ObsidianBase.copy(alpha = 0.86f),
                        )
                    }
                )
            )
            .background(
                brush = Brush.radialGradient(
                    colors = listOf(
                        accentTint.copy(alpha = if (isMacGlass) 0.15f else 0.08f),
                        Color.Transparent,
                    )
                )
            )
            .then(
                if (isMacGlass) {
                    Modifier.background(
                        brush = Brush.linearGradient(
                            colors = listOf(
                                Color.White.copy(alpha = 0.10f),
                                Color.Transparent,
                                Color.Black.copy(alpha = 0.22f),
                            ),
                            start = Offset(0f, 0f),
                            end = Offset(600f, 600f),
                        )
                    )
                } else Modifier
            )
            .border(
                width = 1.dp,
                brush = Brush.linearGradient(
                    colors = if (isMacGlass) {
                        listOf(
                            Color.White.copy(alpha = 0.42f),
                            accentTint.copy(alpha = 0.34f),
                            Color.White.copy(alpha = 0.08f),
                            Color.White.copy(alpha = 0.20f),
                        )
                    } else {
                        listOf(
                            Color.White.copy(alpha = 0.28f),
                            accentTint.copy(alpha = 0.26f),
                            Color.White.copy(alpha = 0.06f),
                        )
                    }
                ),
                shape = shape,
            )
            .padding(contentPadding),
        content = content
    )
}

@Composable
fun LiquidProgressBar(
    fraction: Double,
    leadColor: Color = LiquidGlassColors.ElectricBlue,
    trailColor: Color = LiquidGlassColors.ElectricCyan,
    height: Dp = 7.dp,
    modifier: Modifier = Modifier,
) {
    val clamped = min(1.0, max(0.0, fraction)).toFloat()
    val shape = RoundedCornerShape(height / 2)
    Box(
        modifier = modifier
            .fillMaxWidth()
            .height(height)
            .clip(shape)
            .background(Color.White.copy(alpha = 0.09f))
    ) {
        if (clamped > 0.005f) {
            Box(
                modifier = Modifier
                    .fillMaxWidth(clamped)
                    .height(height)
                    .clip(shape)
                    .background(
                        brush = Brush.horizontalGradient(
                            colors = listOf(leadColor, trailColor)
                        )
                    )
            )
        }
    }
}

@Composable
fun CircularQuotaGauge(
    title: String,
    remainingPct: Double,
    subtitle: String,
    accentColor: Color,
    size: Dp = 94.dp,
    lineWidth: Dp = 8.dp,
    paceRatio: Double? = null,
    peakPaceRatio: Double? = null,
    projectedRemPct: Double? = null,
    willExhaust: Boolean = false,
    paceStyle: PaceVisualStyle = PaceVisualStyle.DUAL_RING,
    modifier: Modifier = Modifier,
) {
    val clampedRem = min(100.0, max(0.0, remainingPct))
    val remFraction = (clampedRem / 100.0).toFloat()
    val pRatio = max(0.0, paceRatio ?: 0.0)
    val pkRatio = max(pRatio, peakPaceRatio ?: pRatio)
    val showInner = paceRatio != null && pRatio > 0.02
    val innerClr = LiquidGlassColors.paceColor(pRatio, willExhaust)
    val peakClr = LiquidGlassColors.paceColor(pkRatio, pkRatio > 1.05)

    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = modifier,
    ) {
        Box(
            contentAlignment = Alignment.Center,
            modifier = Modifier.size(size),
        ) {
            Canvas(modifier = Modifier.size(size)) {
                val strokePx = lineWidth.toPx()
                val pad = strokePx / 2f + 2f
                val arcSize = Size(this.size.width - pad * 2f, this.size.height - pad * 2f)
                val topLeft = Offset(pad, pad)

                // Ghost sector if applicable
                if (paceStyle == PaceVisualStyle.GHOST_ARC && projectedRemPct != null && pRatio > 0.03) {
                    val projFrac = min(1.0, max(0.0, projectedRemPct / 100.0)).toFloat()
                    drawArc(
                        color = accentColor.copy(alpha = 0.24f),
                        startAngle = -90f,
                        sweepAngle = 360f * remFraction,
                        useCenter = false,
                        topLeft = topLeft,
                        size = arcSize,
                        style = Stroke(width = strokePx, cap = StrokeCap.Round),
                    )
                    if (projFrac > 0.01f) {
                        drawArc(
                            color = accentColor,
                            startAngle = -90f,
                            sweepAngle = 360f * projFrac,
                            useCenter = false,
                            topLeft = topLeft,
                            size = arcSize,
                            style = Stroke(width = strokePx, cap = StrokeCap.Round),
                        )
                    }
                } else {
                    drawArc(
                        color = Color.White.copy(alpha = 0.09f),
                        startAngle = -90f,
                        sweepAngle = 360f,
                        useCenter = false,
                        topLeft = topLeft,
                        size = arcSize,
                        style = Stroke(width = strokePx),
                    )
                    if (remFraction > 0.005f) {
                        drawArc(
                            brush = Brush.sweepGradient(
                                0.0f to accentColor.copy(alpha = 0.78f),
                                0.55f to accentColor,
                                1.0f to LiquidGlassColors.ElectricCyan,
                            ),
                            startAngle = -90f,
                            sweepAngle = 360f * remFraction,
                            useCenter = false,
                            topLeft = topLeft,
                            size = arcSize,
                            style = Stroke(width = strokePx, cap = StrokeCap.Round),
                        )
                    }
                }

                // Dual Ring VU pace burn + peak-hold needle
                if (showInner && paceStyle == PaceVisualStyle.DUAL_RING) {
                    val innerInset = strokePx + 5f
                    val innerPad = pad + innerInset
                    val innerArcSize = Size(
                        max(8f, this.size.width - innerPad * 2f),
                        max(8f, this.size.height - innerPad * 2f),
                    )
                    val innerTopLeft = Offset(innerPad, innerPad)
                    val innerFrac = min(1.0, pRatio / 1.5).toFloat()

                    drawArc(
                        color = Color.White.copy(alpha = 0.06f),
                        startAngle = -90f,
                        sweepAngle = 360f,
                        useCenter = false,
                        topLeft = innerTopLeft,
                        size = innerArcSize,
                        style = Stroke(width = strokePx * 0.46f),
                    )
                    drawArc(
                        color = innerClr.copy(alpha = 0.92f),
                        startAngle = -90f,
                        sweepAngle = 360f * innerFrac,
                        useCenter = false,
                        topLeft = innerTopLeft,
                        size = innerArcSize,
                        style = Stroke(width = strokePx * 0.46f, cap = StrokeCap.Round),
                    )

                    // 1.0x Pace Break-Even tick at 240 deg clockwise (2/3 of 360 around from -90 => 150 deg)
                    val center = Offset(this.size.width / 2f, this.size.height / 2f)
                    val innerRadius = innerArcSize.width / 2f
                    val breakEvenRad = ((150.0) * PI / 180.0)
                    drawLine(
                        color = Color.White.copy(alpha = 0.55f),
                        start = Offset(
                            center.x + ((innerRadius - 3.5f) * cos(breakEvenRad)).toFloat(),
                            center.y + ((innerRadius - 3.5f) * sin(breakEvenRad)).toFloat(),
                        ),
                        end = Offset(
                            center.x + ((innerRadius + 3.5f) * cos(breakEvenRad)).toFloat(),
                            center.y + ((innerRadius + 3.5f) * sin(breakEvenRad)).toFloat(),
                        ),
                        strokeWidth = 1.6f,
                    )

                    // Studio VU Peak-Hold needle
                    val peakFrac = min(1.0, pkRatio / 1.5)
                    if (peakFrac > 0.02) {
                        val peakDeg = -90.0 + peakFrac * 360.0
                        val peakRad = peakDeg * PI / 180.0
                        drawLine(
                            color = peakClr,
                            start = Offset(
                                center.x + ((innerRadius - 5f) * cos(peakRad)).toFloat(),
                                center.y + ((innerRadius - 5f) * sin(peakRad)).toFloat(),
                            ),
                            end = Offset(
                                center.x + ((innerRadius + 5f) * cos(peakRad)).toFloat(),
                                center.y + ((innerRadius + 5f) * sin(peakRad)).toFloat(),
                            ),
                            strokeWidth = 2.6f,
                            cap = StrokeCap.Round,
                        )
                    }
                }
            }

            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Text(
                    text = "${clampedRem.roundToInt()}%",
                    style = conthraxStyle(sizeSp = (size.value * 0.21f), color = LiquidGlassColors.PrimaryText, letterSpacing = 0.sp),
                )
                Text(
                    text = title,
                    style = conthraxStyle(sizeSp = 8.0f, color = LiquidGlassColors.SecondaryText),
                )
            }
        }

        if (paceStyle == PaceVisualStyle.RUNWAY_BAR && showInner) {
            Spacer(modifier = Modifier.height(4.dp))
            LiquidProgressBar(
                fraction = min(1.0, pRatio / 1.5),
                leadColor = innerClr.copy(alpha = 0.75f),
                trailColor = innerClr,
                height = 4.dp,
                modifier = Modifier.size(width = size * 0.88f, height = 4.dp),
            )
        }

        Spacer(modifier = Modifier.height(3.dp))
        Text(
            text = subtitle,
            style = conthraxStyle(sizeSp = 8.4f, color = LiquidGlassColors.SecondaryText),
            textAlign = TextAlign.Center,
            maxLines = 1,
        )
    }
}

/**
 * 1:1 Port of Mac `Hybrid360Outer270TachGauge`:
 * - Outer 360° Clockwise Cycle Ring (begins/ends at 12:00 gold crown + clockwise arrow)
 * - Inner 270° Open-Bottom Automotive RPM Tachometer (7:30 -> 4:30) with Redline + VU Peak-Hold needle
 * - Center Digital Readout (`%` BURNED / `%` LEFT in tank_countdown + `0.2x` pace + `RPM` open-throat label)
 */
@Composable
fun Hybrid360Outer270TachGauge(
    title: String,
    subtitle: String,
    usedPct: Double,
    timeElapsedPct: Double,
    paceRatio: Double,
    peakPaceRatio: Double,
    willExhaust: Boolean,
    mode: GaugeClusterMode,
    etaText: String? = null,
    size: Dp = 74.dp,
    modifier: Modifier = Modifier,
) {
    val startOuterDeg = -90f
    val gateHalfGap = 0.015f
    val usableSpan = 1f - gateHalfGap * 2f
    val clampedUsed = min(100.0, max(0.0, usedPct))
    val remPct = max(0.0, 100.0 - clampedUsed)

    val uFrac = gateHalfGap + min(0.995, max(0.012, clampedUsed / 100.0)).toFloat() * usableSpan
    val tFrac = gateHalfGap + min(0.992, max(0.012, timeElapsedPct / 100.0)).toFloat() * usableSpan
    // Outer 360° ring strictly compares cumulative usage (`usedPct`) vs. elapsed cycle time (`timeElapsedPct`),
    // so `34% BURNED` is always clearly shown instead of painted over by solid gold when under clock!
    val isPastClock = clampedUsed > timeElapsedPct + 1.0
    val isOverBurning = isPastClock || willExhaust
    val needleHaloColor = when {
        isPastClock -> LiquidGlassColors.CoralRed
        willExhaust -> LiquidGlassColors.WarmGold
        else -> LiquidGlassColors.EmeraldGreen
    }

    // Inner 270° Automotive RPM Tach Geometry (7:30 = 135° clockwise 270° to 4:30 = 405°)
    val startInnerDeg = 135f
    val innerSpan = 0.75f
    val redlineStartFrac = 0.66f

    val safePace = max(0.0, paceRatio)
    val effPeak = max(safePace, max(0.0, peakPaceRatio))
    val liveRpmFrac = if (safePace <= 1.0) {
        max(0.04, safePace).toFloat() * redlineStartFrac
    } else {
        min(1.0, redlineStartFrac + min(1.0, safePace - 1.0) * (1.0 - redlineStartFrac)).toFloat()
    }
    val peakRpmFrac = if (effPeak <= 1.0) {
        max(0.04, effPeak).toFloat() * redlineStartFrac
    } else {
        min(0.995, redlineStartFrac + min(1.0, effPeak - 1.0) * (1.0 - redlineStartFrac)).toFloat()
    }

    val liveRpmTrim = liveRpmFrac * innerSpan
    val peakRpmTrim = peakRpmFrac * innerSpan
    val redlineTrimStart = redlineStartFrac * innerSpan

    val remClockNeeded = ((remPct / 100.0) / max(0.25, safePace)).toFloat() * usableSpan
    val projectedEmptyClockFrac = min(1f - gateHalfGap, tFrac + remClockNeeded)
    val pushVectorLen = min((1f - gateHalfGap) - uFrac, min(0.25, max(0.02, safePace * 0.14)).toFloat() * usableSpan)

    val pColor = LiquidGlassColors.paceColor(safePace, willExhaust)
    val peakColor = LiquidGlassColors.paceColor(effPeak, effPeak > 1.0 || willExhaust)
    val isLarge = size.value >= 76f

    Column(
        horizontalAlignment = Alignment.CenterHorizontally,
        modifier = modifier,
    ) {
        Box(
            contentAlignment = Alignment.Center,
            modifier = Modifier.size(width = size, height = size + (if (isLarge) 6.dp else 4.dp)),
        ) {
            Canvas(modifier = Modifier.size(size)) {
                val outerStroke = (if (isLarge) 6.4f else 5.2f).dp.toPx()
                val innerStroke = (if (isLarge) 4.2f else 3.5f).dp.toPx()
                val innerInset = outerStroke + (if (isLarge) 5.0f else 4.0f).dp.toPx()
                val center = Offset(this.size.width / 2f, this.size.height / 2f)

                val outerPad = outerStroke / 2f + 2f
                val outerArcSize = Size(this.size.width - outerPad * 2f, this.size.height - outerPad * 2f)
                val outerTopLeft = Offset(outerPad, outerPad)
                val outerRadius = outerArcSize.width / 2f

                val innerPad = outerPad + innerInset
                val innerArcSize = Size(
                    max(10f, this.size.width - innerPad * 2f),
                    max(10f, this.size.height - innerPad * 2f),
                )
                val innerTopLeft = Offset(innerPad, innerPad)
                val innerRadius = innerArcSize.width / 2f

                fun trimArc(
                    from: Float,
                    to: Float,
                    color: Color,
                    width: Float,
                    cap: StrokeCap = StrokeCap.Butt,
                    dash: FloatArray? = null,
                    radiusOffset: Float = 0f,
                ) {
                    val span = to - from
                    if (span <= 0.001f) return
                    val tl = Offset(outerTopLeft.x - radiusOffset, outerTopLeft.y - radiusOffset)
                    val sz = Size(outerArcSize.width + radiusOffset * 2f, outerArcSize.height + radiusOffset * 2f)
                    drawArc(
                        color = color,
                        startAngle = startOuterDeg + from * 360f,
                        sweepAngle = span * 360f,
                        useCenter = false,
                        topLeft = tl,
                        size = sz,
                        style = Stroke(
                            width = width,
                            cap = cap,
                            pathEffect = dash?.let { PathEffect.dashPathEffect(it, 0f) },
                        ),
                    )
                }

                // A. OUTER 360° CLOCKWISE CYCLE RING (12:00 ▸ 12:00)
                trimArc(
                    from = gateHalfGap,
                    to = 1f - gateHalfGap,
                    color = Color.White.copy(alpha = 0.11f),
                    width = outerStroke,
                )

                when (mode) {
                    GaugeClusterMode.CHRONO_ZONE -> {
                        if (!isPastClock) {
                            trimArc(
                                from = gateHalfGap,
                                to = uFrac,
                                color = LiquidGlassColors.ElectricCyan,
                                width = outerStroke,
                            )
                            if (tFrac > uFrac + 0.010f) {
                                trimArc(
                                    from = uFrac,
                                    to = tFrac,
                                    color = LiquidGlassColors.EmeraldGreen.copy(alpha = 0.74f),
                                    width = outerStroke * 0.78f,
                                )
                            }
                        } else {
                            trimArc(
                                from = gateHalfGap,
                                to = tFrac,
                                color = LiquidGlassColors.WarmGold,
                                width = outerStroke,
                            )
                            if (uFrac > tFrac + 0.006f) {
                                trimArc(
                                    from = tFrac,
                                    to = uFrac,
                                    color = LiquidGlassColors.CoralRed,
                                    width = outerStroke,
                                )
                            }
                        }
                        // Clock Needle Bar Halo + Bright Core
                        trimArc(
                            from = max(gateHalfGap, tFrac - 0.014f),
                            to = min(1f - gateHalfGap, tFrac + 0.014f),
                            color = needleHaloColor.copy(alpha = 0.55f),
                            width = outerStroke + 7.dp.toPx(),
                        )
                        trimArc(
                            from = max(gateHalfGap, tFrac - 0.010f),
                            to = min(1f - gateHalfGap, tFrac + 0.010f),
                            color = Color.White,
                            width = outerStroke + 3.8f.dp.toPx(),
                        )
                    }

                    GaugeClusterMode.PACE_VECTOR -> {
                        trimArc(
                            from = gateHalfGap,
                            to = uFrac,
                            color = if (isPastClock) LiquidGlassColors.CoralRed else LiquidGlassColors.ElectricCyan,
                            width = outerStroke,
                        )
                        if (!isPastClock && tFrac > uFrac + 0.015f) {
                            trimArc(
                                from = uFrac + pushVectorLen,
                                to = max(uFrac + pushVectorLen, tFrac),
                                color = LiquidGlassColors.EmeraldGreen.copy(alpha = 0.82f),
                                width = outerStroke * 0.48f,
                                dash = floatArrayOf(6f, 6f),
                            )
                        }
                        if (pushVectorLen > 0.014f && safePace > 0.08) {
                            trimArc(
                                from = uFrac,
                                to = uFrac + pushVectorLen,
                                color = if (isOverBurning) LiquidGlassColors.WarmGold else LiquidGlassColors.EmeraldGreen,
                                width = outerStroke * 0.82f,
                                dash = floatArrayOf(9f, 4f),
                            )
                        }
                        val beadRad = (startOuterDeg + tFrac * 360f) * PI / 180.0
                        val beadCenter = Offset(
                            center.x + (outerRadius * cos(beadRad)).toFloat(),
                            center.y + (outerRadius * sin(beadRad)).toFloat(),
                        )
                        drawCircle(
                            color = Color.White,
                            radius = (outerStroke * 0.72f),
                            center = beadCenter,
                        )
                        drawCircle(
                            color = needleHaloColor,
                            radius = (outerStroke * 0.48f),
                            center = beadCenter,
                        )
                    }

                    GaugeClusterMode.TANK_COUNTDOWN -> {
                        trimArc(
                            from = gateHalfGap,
                            to = tFrac,
                            color = Color.White.copy(alpha = 0.68f),
                            width = 1.9.dp.toPx(),
                            radiusOffset = 2.6.dp.toPx(),
                        )
                        if (!isPastClock) {
                            trimArc(
                                from = gateHalfGap,
                                to = uFrac,
                                color = LiquidGlassColors.EmeraldGreen,
                                width = outerStroke,
                            )
                            if (tFrac > uFrac + 0.01f) {
                                trimArc(
                                    from = uFrac,
                                    to = tFrac,
                                    color = LiquidGlassColors.ElectricCyan.copy(alpha = 0.50f),
                                    width = outerStroke * 0.62f,
                                    dash = floatArrayOf(7f, 6f),
                                )
                            }
                        } else {
                            trimArc(
                                from = gateHalfGap,
                                to = tFrac,
                                color = LiquidGlassColors.WarmGold,
                                width = outerStroke,
                            )
                            if (uFrac > tFrac + 0.006f) {
                                trimArc(
                                    from = tFrac,
                                    to = uFrac,
                                    color = LiquidGlassColors.CoralRed,
                                    width = outerStroke,
                                )
                            }
                        }
                        trimArc(
                            from = max(gateHalfGap, tFrac - 0.010f),
                            to = min(1f - gateHalfGap, tFrac + 0.010f),
                            color = Color.White,
                            width = outerStroke + 4.2f.dp.toPx(),
                        )
                    }

                    else -> {
                        // DAYTONA_COUPLED (+ fallback)
                        trimArc(
                            from = gateHalfGap,
                            to = uFrac,
                            color = if (isPastClock) LiquidGlassColors.CoralRed else LiquidGlassColors.ElectricCyan,
                            width = outerStroke,
                        )
                        val lowT = min(uFrac, tFrac)
                        val highT = max(uFrac, tFrac)
                        if (highT > lowT + 0.012f) {
                            trimArc(
                                from = lowT,
                                to = highT,
                                color = (if (isPastClock) LiquidGlassColors.CoralRed else LiquidGlassColors.EmeraldGreen).copy(alpha = 0.85f),
                                width = outerStroke * 0.48f,
                                dash = floatArrayOf(6f, 6f),
                            )
                        }
                        if (willExhaust && projectedEmptyClockFrac > uFrac + 0.03f) {
                            trimArc(
                                from = uFrac,
                                to = projectedEmptyClockFrac,
                                color = LiquidGlassColors.WarmGold.copy(alpha = 0.55f),
                                width = outerStroke * 0.36f,
                                dash = floatArrayOf(5f, 7f),
                            )
                            trimArc(
                                from = max(gateHalfGap, projectedEmptyClockFrac - 0.009f),
                                to = min(1f - gateHalfGap, projectedEmptyClockFrac + 0.009f),
                                color = LiquidGlassColors.WarmGold,
                                width = outerStroke + 3.2f.dp.toPx(),
                            )
                        }
                        val uRad = (startOuterDeg + uFrac * 360f) * PI / 180.0
                        drawCircle(
                            color = Color.White,
                            radius = outerStroke * 0.58f,
                            center = Offset(
                                center.x + (outerRadius * cos(uRad)).toFloat(),
                                center.y + (outerRadius * sin(uRad)).toFloat(),
                            ),
                        )
                        trimArc(
                            from = max(gateHalfGap, tFrac - 0.010f),
                            to = min(1f - gateHalfGap, tFrac + 0.010f),
                            color = Color.White,
                            width = outerStroke + 3.8f.dp.toPx(),
                        )
                    }
                }

                // A2. Quarter-hour bezel ticks (3:00, 6:00, 9:00) + 12:00 Gold Crown Gate & Clockwise `▸` Arrow
                listOf(0.25f, 0.50f, 0.75f).forEach { q ->
                    trimArc(
                        from = q - 0.0035f,
                        to = q + 0.0035f,
                        color = Color.White.copy(alpha = 0.38f),
                        width = outerStroke + 1.8f.dp.toPx(),
                    )
                }

                val crownTopY = outerTopLeft.y - outerStroke * 0.78f
                val crownBottomY = outerTopLeft.y + outerStroke * 0.78f
                drawLine(
                    color = LiquidGlassColors.WarmGold,
                    start = Offset(center.x, crownTopY),
                    end = Offset(center.x, crownBottomY),
                    strokeWidth = (if (isLarge) 2.5f else 2.1f).dp.toPx(),
                    cap = StrokeCap.Round,
                )
                val triSize = (if (isLarge) 4.4f else 3.6f).dp.toPx()
                val triLeft = center.x + (if (isLarge) 3.4f else 2.8f).dp.toPx()
                val triCy = outerTopLeft.y - outerStroke * 0.1f
                val arrowPath = Path().apply {
                    moveTo(triLeft, triCy - triSize * 0.55f)
                    lineTo(triLeft + triSize, triCy)
                    lineTo(triLeft, triCy + triSize * 0.55f)
                    close()
                }
                drawPath(arrowPath, color = LiquidGlassColors.WarmGold)

                // B. INNER 270° OPEN-BOTTOM AUTOMOTIVE RPM TACHOMETER (7:30 -> 4:30)
                fun innerArc(
                    fromTrim: Float,
                    toTrim: Float,
                    color: Color,
                    width: Float,
                    cap: StrokeCap = StrokeCap.Round,
                    dash: FloatArray? = null,
                ) {
                    val span = toTrim - fromTrim
                    if (span <= 0.001f) return
                    drawArc(
                        color = color,
                        startAngle = startInnerDeg + fromTrim * 360f,
                        sweepAngle = span * 360f,
                        useCenter = false,
                        topLeft = innerTopLeft,
                        size = innerArcSize,
                        style = Stroke(
                            width = width,
                            cap = cap,
                            pathEffect = dash?.let { PathEffect.dashPathEffect(it, 0f) },
                        ),
                    )
                }

                innerArc(0f, redlineTrimStart, Color.White.copy(alpha = 0.09f), innerStroke, StrokeCap.Round)
                innerArc(
                    fromTrim = redlineTrimStart,
                    toTrim = innerSpan,
                    color = LiquidGlassColors.CoralRed.copy(alpha = 0.30f),
                    width = innerStroke,
                    cap = StrokeCap.Butt,
                    dash = if (mode == GaugeClusterMode.TANK_COUNTDOWN) floatArrayOf(6f, 4f) else null,
                )

                listOf(0.0f, 0.33f, 0.66f, 1.0f).forEach { rTick ->
                    val tPos = rTick * innerSpan
                    innerArc(
                        fromTrim = max(0f, tPos - 0.005f),
                        toTrim = min(innerSpan, tPos + 0.005f),
                        color = if (rTick >= 0.66f) LiquidGlassColors.CoralRed.copy(alpha = 0.78f) else Color.White.copy(alpha = 0.34f),
                        width = innerStroke + 1.8f.dp.toPx(),
                        cap = StrokeCap.Butt,
                    )
                }

                if (peakRpmTrim > liveRpmTrim + 0.008f) {
                    innerArc(liveRpmTrim, peakRpmTrim, peakColor.copy(alpha = 0.34f), innerStroke * 0.85f, StrokeCap.Butt)
                }

                if (mode == GaugeClusterMode.PACE_VECTOR) {
                    innerArc(0f, liveRpmTrim, pColor, innerStroke, StrokeCap.Butt, dash = floatArrayOf(8f, 4f))
                } else {
                    innerArc(0f, liveRpmTrim, pColor, innerStroke, StrokeCap.Round)
                }

                // White VU Peak-Hold Needle
                val peakRad = (startInnerDeg + peakRpmTrim * 360f) * PI / 180.0
                val needleHalf = (innerStroke * 0.58f) + 1.2.dp.toPx()
                drawLine(
                    color = Color.White.copy(alpha = 0.96f),
                    start = Offset(
                        center.x + ((innerRadius - needleHalf) * cos(peakRad)).toFloat(),
                        center.y + ((innerRadius - needleHalf) * sin(peakRad)).toFloat(),
                    ),
                    end = Offset(
                        center.x + ((innerRadius + needleHalf) * cos(peakRad)).toFloat(),
                        center.y + ((innerRadius + needleHalf) * sin(peakRad)).toFloat(),
                    ),
                    strokeWidth = (if (isLarge) 2.3f else 1.9f).dp.toPx(),
                    cap = StrokeCap.Butt,
                )
            }

            // C. CENTER DIGITAL READOUT + 270° OPEN-THROAT `RPM` CALLOUT
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                modifier = Modifier.offset(y = (-1.5).dp),
            ) {
                val centerNum = if (mode == GaugeClusterMode.TANK_COUNTDOWN) {
                    "${remPct.roundToInt()}%"
                } else {
                    "${clampedUsed.roundToInt()}%"
                }
                Text(
                    text = centerNum,
                    style = conthraxStyle(
                        sizeSp = (size.value * 0.176f),
                        color = LiquidGlassColors.PrimaryText,
                        letterSpacing = 0.sp,
                    ),
                )
                Text(
                    text = String.format("%.1fx", safePace),
                    style = conthraxStyle(
                        sizeSp = (size.value * 0.110f),
                        color = pColor,
                        letterSpacing = 0.sp,
                    ),
                )
            }

            Text(
                text = "RPM",
                style = conthraxStyle(
                    sizeSp = if (isLarge) 6.6f else 5.5f,
                    color = if (isOverBurning) LiquidGlassColors.CoralRed.copy(alpha = 0.9f) else LiquidGlassColors.SecondaryText,
                    letterSpacing = 0.3.sp,
                ),
                modifier = Modifier.offset(y = (size * 0.25f)),
            )
        }

        if (title.isNotBlank()) {
            Text(
                text = title,
                style = conthraxStyle(sizeSp = if (isLarge) 9.4f else 8.8f, color = LiquidGlassColors.PrimaryText),
                textAlign = TextAlign.Center,
                maxLines = 1,
            )
        }

        if (etaText != null) {
            Text(
                text = etaText,
                style = conthraxStyle(
                    sizeSp = if (isLarge) 8.0f else 7.4f,
                    color = if (willExhaust) LiquidGlassColors.CoralRed else LiquidGlassColors.SecondaryText,
                ),
                textAlign = TextAlign.Center,
                maxLines = 1,
            )
        } else if (subtitle.isNotBlank()) {
            Text(
                text = subtitle,
                style = conthraxStyle(sizeSp = if (isLarge) 8.2f else 7.6f, color = LiquidGlassColors.SecondaryText),
                textAlign = TextAlign.Center,
                maxLines = 1,
            )
        }
    }
}
