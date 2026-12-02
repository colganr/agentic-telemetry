package io.github.colganr.agentictelemetry.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.sp
import io.github.colganr.agentictelemetry.R
import kotlin.math.max
import kotlin.math.min

object LiquidGlassColors {
    val ObsidianBase = Color(0xFF0A0A0C)
    val SmokedGlassFill = Color(0xFF161820)
    val WarmGold = Color(0xFFFFB928)
    val ElectricBlue = Color(0xFF0A84FF)
    val ElectricCyan = Color(0xFF00D0FF)
    val EmeraldGreen = Color(0xFF30D158)
    val SunsetOrange = Color(0xFFFF7A1A)
    val CoralRed = Color(0xFFFF453A)
    val ClaudeTerracotta = Color(0xFFE67D52)
    val PrimaryText = Color(0xFFF5F5F7)
    val SecondaryText = Color(0xADEBEBEF)
    val MutedText = Color(0x73D9D9E0)

    fun gaugeColor(remainingPct: Double): Color = when {
        remainingPct > 45.0 -> ElectricCyan
        remainingPct > 20.0 -> WarmGold
        else -> CoralRed
    }

    fun paceColor(paceRatio: Double, willExhaust: Boolean): Color = when {
        willExhaust || paceRatio > 1.05 -> CoralRed
        paceRatio > 0.78 -> WarmGold
        else -> EmeraldGreen
    }

    fun usageBarColors(usedPct: Double, healthyColor: Color = ElectricBlue): Pair<Color, Color> = when {
        usedPct >= 90.0 -> SunsetOrange to CoralRed
        usedPct >= 75.0 -> WarmGold to SunsetOrange
        usedPct >= 50.0 -> healthyColor to WarmGold
        else -> healthyColor.copy(alpha = 0.75f) to healthyColor
    }

    fun usageBarColor(usedPct: Double, healthyColor: Color = ElectricBlue): Color =
        usageBarColors(usedPct, healthyColor).second

    fun remainingBarColor(remainingFraction: Double, healthyColor: Color): Color {
        val clamped = min(1.0, max(0.0, remainingFraction))
        return when {
            clamped <= 0.10 -> CoralRed
            clamped <= 0.25 -> SunsetOrange
            clamped <= 0.50 -> WarmGold
            else -> healthyColor
        }
    }
}

/**
 * Typography uses Conthrax SemiBold (res/font/conthrax_sb.ttf) by Ray Larabie / Typodermic Fonts
 * (Freeware Desktop/Mobile Embedding License — see android/FONT_ATTRIBUTION.md).
 */
val ConthraxFontFamily = FontFamily(
    Font(R.font.conthrax_sb, FontWeight.Normal),
    Font(R.font.conthrax_sb, FontWeight.SemiBold),
    Font(R.font.conthrax_sb, FontWeight.Bold),
)

fun conthraxStyle(
    sizeSp: Float,
    color: Color = LiquidGlassColors.PrimaryText,
    letterSpacing: TextUnit = 0.4.sp,
) = TextStyle(
    fontFamily = ConthraxFontFamily,
    fontWeight = FontWeight.SemiBold,
    fontSize = sizeSp.sp,
    color = color,
    letterSpacing = letterSpacing,
)

private val DarkScheme = darkColorScheme(
    primary = LiquidGlassColors.ElectricCyan,
    secondary = LiquidGlassColors.WarmGold,
    tertiary = LiquidGlassColors.ClaudeTerracotta,
    background = LiquidGlassColors.ObsidianBase,
    surface = LiquidGlassColors.SmokedGlassFill,
    onPrimary = LiquidGlassColors.ObsidianBase,
    onSecondary = LiquidGlassColors.ObsidianBase,
    onBackground = LiquidGlassColors.PrimaryText,
    onSurface = LiquidGlassColors.PrimaryText,
)

@Composable
fun AgenticTelemetryTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = DarkScheme,
        typography = Typography(
            bodyMedium = TextStyle(
                fontFamily = ConthraxFontFamily,
                fontWeight = FontWeight.SemiBold,
                color = LiquidGlassColors.PrimaryText,
            )
        ),
        content = content
    )
}
