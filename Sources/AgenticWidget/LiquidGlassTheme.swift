import SwiftUI
import AppKit

enum LiquidGlassTheme {
    // Base Obsidian & Smoked Translucent Surfaces
    static let obsidianBase = Color(red: 0.04, green: 0.04, blue: 0.05)       // #0A0A0C
    static let smokedGlassFill = Color(red: 0.086, green: 0.094, blue: 0.125) // #161820

    // Semantic Tints
    static let warmGold = Color(red: 1.0, green: 0.725, blue: 0.157)          // #FFB928 / #FFBB00
    static let electricBlue = Color(red: 0.039, green: 0.518, blue: 1.0)      // #0A84FF
    static let electricCyan = Color(red: 0.0, green: 0.816, blue: 1.0)        // #00D0FF
    static let emeraldGreen = Color(red: 0.19, green: 0.82, blue: 0.35)       // #30D158
    static let sunsetOrange = Color(red: 1.0, green: 0.48, blue: 0.10)        // #FF7A1A
    static let coralRed = Color(red: 1.0, green: 0.27, blue: 0.23)            // #FF453A
    static let claudeTerracotta = Color(red: 0.90, green: 0.49, blue: 0.32)   // #E67D52

    // High-Contrast Foreground
    static let primaryText = Color(red: 0.96, green: 0.96, blue: 0.97)        // #F5F5F7
    static let secondaryText = Color(white: 0.92, opacity: 0.68)
    static let mutedText = Color(white: 0.85, opacity: 0.45)

    // Exclusive Typography Helper (Conthrax SemiBold with crisp SF Pro Rounded Bold / monospaced fallback)
    static func font(size: CGFloat) -> Font {
        if NSFont(name: "ConthraxSb-Regular", size: size) != nil {
            return .custom("ConthraxSb-Regular", size: size)
        } else if NSFont(name: "Conthrax SemiBold", size: size) != nil {
            return .custom("Conthrax SemiBold", size: size)
        } else if NSFont(name: "Conthrax", size: size) != nil {
            return .custom("Conthrax", size: size)
        }
        return .system(size: size, weight: .bold, design: .rounded)
    }

    static func monoFont(size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .monospaced)
    }

    static func gaugeColor(remainingPct: Double) -> Color {
        if remainingPct > 45 {
            return electricCyan
        } else if remainingPct > 20 {
            return warmGold
        } else {
            return coralRed
        }
    }

    static func paceColor(paceRatio: Double, willExhaust: Bool) -> Color {
        if willExhaust || paceRatio > 1.05 {
            return coralRed
        } else if paceRatio > 0.78 {
            return warmGold
        } else {
            return emeraldGreen
        }
    }

    /// 4-Stage Usage Bar Threshold Colors (0-49% Healthy, 50-74% Gold, 75-89% Low Orange, 90-100% Critical Red)
    static func usageBarColors(usedPct: Double, healthyColor: Color = electricBlue) -> (lead: Color, trail: Color) {
        if usedPct >= 90.0 {
            return (sunsetOrange, coralRed)
        } else if usedPct >= 75.0 {
            return (warmGold, sunsetOrange)
        } else if usedPct >= 50.0 {
            return (healthyColor, warmGold)
        } else {
            return (healthyColor.opacity(0.75), healthyColor)
        }
    }

    static func usageBarColor(usedPct: Double, healthyColor: Color = electricBlue) -> Color {
        usageBarColors(usedPct: usedPct, healthyColor: healthyColor).trail
    }

    /// 4-Stage Remaining Credit / Allowance Bar Color (>50% Healthy, 26-50% Gold, 11-25% Orange, <=10% Critical Red)
    static func remainingBarColor(remainingFraction: Double, healthyColor: Color) -> Color {
        let clamped = min(1.0, max(0.0, remainingFraction))
        if clamped <= 0.10 {
            return coralRed
        } else if clamped <= 0.25 {
            return sunsetOrange
        } else if clamped <= 0.50 {
            return warmGold
        } else {
            return healthyColor
        }
    }
}

/// Native NSVisualEffectView wrapper for macOS 26 Tahoe Vibrancy & Backdrop Blur
struct VisualEffectBlur: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow
    var state: NSVisualEffectView.State = .active

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = DraggableVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = state
        view.isEmphasized = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = state
    }
}

final class DraggableVisualEffectView: NSVisualEffectView {
    override var mouseDownCanMoveWindow: Bool { true }
}

/// 5-Layer Optical Liquid Glass Card Container
struct LiquidGlassCard<Content: View>: View {
    var cornerRadius: CGFloat = 16
    var tintColor: Color = LiquidGlassTheme.warmGold
    var tintOpacity: Double = 0.08
    var paddingAmount: CGFloat = 12
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(paddingAmount)
            .background(
                ZStack {
                    // Layer 1 & 2: Smoked Translucent Glass Fill + Radial Warm Infusion
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(LiquidGlassTheme.smokedGlassFill.opacity(0.66))

                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            RadialGradient(
                                colors: [
                                    tintColor.opacity(tintOpacity),
                                    Color.clear
                                ],
                                center: .topLeading,
                                startRadius: 4,
                                endRadius: 220
                            )
                        )

                    // Layer 3: 3D Inner Sheen
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.05),
                                    Color.clear,
                                    Color.black.opacity(0.18)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            )
            .overlay(
                // Layer 4: Directional 1px Optical Specular Rim ("Lensing Bevel")
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            stops: [
                                .init(color: Color.white.opacity(0.28), location: 0.0),
                                .init(color: tintColor.opacity(0.22), location: 0.25),
                                .init(color: Color.white.opacity(0.06), location: 0.65),
                                .init(color: Color.white.opacity(0.14), location: 1.0)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.0
                    )
            )
            .overlay(
                // Layer 5: Outer Anchor 1px Dark Separation Edge
                RoundedRectangle(cornerRadius: cornerRadius + 0.5, style: .continuous)
                    .stroke(Color.black.opacity(0.65), lineWidth: 0.8)
            )
            .shadow(color: Color.black.opacity(0.38), radius: 10, x: 0, y: 5)
    }
}

/// Circular Arc Quota Ring with 3 Switchable Velocity / Pace Projections:
/// - `dual_ring`: Concentric inner velocity ring (shows `paceRatio` vs `1.0x` sustainable limit)
/// - `ghost_arc`: Outer ring shows current `% left`, plus a translucent/bright inner-edge marker & arc showing `% left at Reset`
/// - `runway_bar`: Clean outer ring + horizontal Runway vs Reset comparison bar underneath
struct CircularQuotaGauge: View {
    let title: String
    let subtitle: String
    let remainingPct: Double
    let usedTurns: Int
    let budgetTurns: Int
    let accentColor: Color
    var paceStyle: String = "dual_ring"
    var paceRatio: Double = 0.0
    var peakPaceRatio: Double = 0.0
    var projectedRemAtResetPct: Double = 100.0
    var willExhaust: Bool = false
    var etaText: String? = nil
    var timeRemainingPct: Double? = nil
    var timeMarkerStyle: String = "none" // "none" | "chrono_needle" | "split_tone" | "orbital_halo" | "pacemaker_bead"
    var size: CGFloat = 78

    private static func mapPaceToTrim(_ p: Double) -> CGFloat {
        // 0.0..1.0 maps to 0.0..0.75 of inner ring; >1.0 fills up to 0.985 in Coral Red
        return CGFloat(max(0.04, min(0.985, p <= 1.0 ? (p * 0.75) : (0.75 + min(0.235, (p - 1.0) * 0.235)))))
    }

    var body: some View {
        let effectivePeakPace = max(paceRatio, peakPaceRatio)
        let pColor = LiquidGlassTheme.paceColor(paceRatio: paceRatio, willExhaust: willExhaust)
        let peakColor = LiquidGlassTheme.paceColor(paceRatio: effectivePeakPace, willExhaust: effectivePeakPace > 1.0 || willExhaust)
        let outerTrim = CGFloat(max(0.02, min(1.0, remainingPct / 100.0)))
        let projTrim = CGFloat(max(0.01, min(1.0, projectedRemAtResetPct / 100.0)))
        let timeTrim = CGFloat(max(0.02, min(0.985, (timeRemainingPct ?? remainingPct) / 100.0)))
        let isAheadOfClock = outerTrim >= timeTrim
        let innerVelocityTrim = Self.mapPaceToTrim(paceRatio)
        let innerPeakTrim = Self.mapPaceToTrim(effectivePeakPace)
        let outerStroke: CGFloat = size >= 76 ? 7.0 : 5.8
        let innerStroke: CGFloat = size >= 76 ? 4.2 : 3.4
        let innerInset: CGFloat = outerStroke + 3.5

        VStack(spacing: 5) {
            ZStack {
                // Outer Track
                Circle()
                    .stroke(Color.white.opacity(0.09), lineWidth: outerStroke)

                if paceStyle == "ghost_arc" {
                    // Option B: Ghost Depletion Arc (dimmed full current arc + bright survivor arc at reset)
                    Circle()
                        .trim(from: 0.0, to: outerTrim)
                        .stroke(
                            willExhaust ? LiquidGlassTheme.coralRed.opacity(0.35) : accentColor.opacity(0.28),
                            style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))

                    Circle()
                        .trim(from: 0.0, to: min(outerTrim, projTrim))
                        .stroke(
                            AngularGradient(
                                gradient: Gradient(colors: [pColor.opacity(0.8), accentColor]),
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .shadow(color: accentColor.opacity(0.45), radius: 4)
                } else if timeMarkerStyle == "split_tone", timeRemainingPct != nil {
                    // IDEA 2: Split-Tone Outer Ring (Clock Zone vs. Surplus Cushion / Deficit Zone)
                    if isAheadOfClock {
                        // Base required clock segment (0 .. timeTrim) in Ice Cyan/White
                        Circle()
                            .trim(from: 0.0, to: timeTrim)
                            .stroke(
                                Color.white.opacity(0.88),
                                style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))

                        // Surplus cushion ahead of the clock (timeTrim .. outerTrim) in vibrant Emerald Green
                        Circle()
                            .trim(from: timeTrim, to: outerTrim)
                            .stroke(
                                LiquidGlassTheme.emeraldGreen,
                                style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .shadow(color: LiquidGlassTheme.emeraldGreen.opacity(0.55), radius: 4)
                    } else {
                        // Deficit gap where clock is ahead of quota (outerTrim .. timeTrim) in Coral Red
                        Circle()
                            .trim(from: outerTrim, to: timeTrim)
                            .stroke(
                                LiquidGlassTheme.coralRed.opacity(0.85),
                                style: StrokeStyle(lineWidth: outerStroke, lineCap: .butt)
                            )
                            .rotationEffect(.degrees(-90))
                            .shadow(color: LiquidGlassTheme.coralRed.opacity(0.55), radius: 4)

                        // Remaining quota (0 .. outerTrim)
                        Circle()
                            .trim(from: 0.0, to: outerTrim)
                            .stroke(
                                accentColor,
                                style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                    }
                } else {
                    // Standard Outer Quota Ring
                    Circle()
                        .trim(from: 0.0, to: outerTrim)
                        .stroke(
                            AngularGradient(
                                gradient: Gradient(colors: [accentColor.opacity(0.75), accentColor]),
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .shadow(color: accentColor.opacity(0.45), radius: 5, x: 0, y: 0)
                }

                // IDEA 1: Chrono Needle & Delta Gap on Outer Ring
                if timeMarkerStyle == "chrono_needle", timeRemainingPct != nil {
                    if isAheadOfClock {
                        // Subtle emerald highlight along the surplus cushion (timeTrim .. outerTrim)
                        Circle()
                            .trim(from: timeTrim, to: outerTrim)
                            .stroke(
                                LiquidGlassTheme.emeraldGreen.opacity(0.55),
                                style: StrokeStyle(lineWidth: outerStroke * 0.55, lineCap: .butt)
                            )
                            .rotationEffect(.degrees(-90))
                    } else {
                        // Translucent Coral Red deficit bridge from quota end (outerTrim) to clock needle (timeTrim)
                        Circle()
                            .trim(from: outerTrim, to: timeTrim)
                            .stroke(
                                LiquidGlassTheme.coralRed.opacity(0.42),
                                style: StrokeStyle(lineWidth: outerStroke * 0.82, lineCap: .butt)
                            )
                            .rotationEffect(.degrees(-90))
                    }

                    // High-contrast radial Chrono Needle across the Outer Ring at `timeTrim`
                    Circle()
                        .trim(from: max(0.0, timeTrim - 0.014), to: min(1.0, timeTrim + 0.014))
                        .stroke(
                            Color.white.opacity(0.96),
                            style: StrokeStyle(lineWidth: outerStroke + 3.6, lineCap: .butt)
                        )
                        .rotationEffect(.degrees(-90))
                        .shadow(color: isAheadOfClock ? LiquidGlassTheme.emeraldGreen : LiquidGlassTheme.coralRed, radius: 3.5)
                }

                // IDEA 3: Thin 3rd Outer Orbital Clock Halo Bezel
                if timeMarkerStyle == "orbital_halo", timeRemainingPct != nil {
                    Circle()
                        .inset(by: -4.2)
                        .stroke(Color.white.opacity(0.06), lineWidth: 2.0)

                    if isAheadOfClock {
                        // Short outer clock bezel (0 .. timeTrim) in Ice Cyan/Emerald
                        Circle()
                            .inset(by: -4.2)
                            .trim(from: 0.0, to: timeTrim)
                            .stroke(
                                LiquidGlassTheme.emeraldGreen,
                                style: StrokeStyle(lineWidth: 2.3, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .shadow(color: LiquidGlassTheme.emeraldGreen.opacity(0.6), radius: 3)
                    } else {
                        // Clock bezel up to quota (0 .. outerTrim) in muted cyan
                        Circle()
                            .inset(by: -4.2)
                            .trim(from: 0.0, to: outerTrim)
                            .stroke(
                                LiquidGlassTheme.electricCyan.opacity(0.55),
                                style: StrokeStyle(lineWidth: 2.1, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))

                        // Overhanging clock deficit (outerTrim .. timeTrim) in bright Coral Red!
                        Circle()
                            .inset(by: -4.2)
                            .trim(from: outerTrim, to: timeTrim)
                            .stroke(
                                LiquidGlassTheme.coralRed,
                                style: StrokeStyle(lineWidth: 2.6, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .shadow(color: LiquidGlassTheme.coralRed.opacity(0.8), radius: 3.5)
                    }

                    // Crisp tip tick on the outer orbital clock bezel
                    Circle()
                        .inset(by: -4.2)
                        .trim(from: max(0.0, timeTrim - 0.012), to: min(1.0, timeTrim + 0.012))
                        .stroke(
                            Color.white,
                            style: StrokeStyle(lineWidth: 4.2, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                }

                // IDEA 4: Glowing Pacemaker Bead + Dashed Delta Bridge on Outer Ring
                if timeMarkerStyle == "pacemaker_bead", timeRemainingPct != nil {
                    let lowT = min(outerTrim, timeTrim)
                    let highT = max(outerTrim, timeTrim)
                    if highT > lowT + 0.015 {
                        Circle()
                            .trim(from: lowT, to: highT)
                            .stroke(
                                isAheadOfClock ? LiquidGlassTheme.emeraldGreen.opacity(0.75) : LiquidGlassTheme.coralRed.opacity(0.85),
                                style: StrokeStyle(lineWidth: outerStroke * 0.45, lineCap: .butt, dash: [2.2, 2.2])
                            )
                            .rotationEffect(.degrees(-90))
                    }

                    // Glowing Pacemaker Bead at `timeTrim`
                    Circle()
                        .trim(from: max(0.0, timeTrim - 0.001), to: min(1.0, timeTrim + 0.001))
                        .stroke(
                            Color.white,
                            style: StrokeStyle(lineWidth: outerStroke + 3.8, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .shadow(color: isAheadOfClock ? LiquidGlassTheme.emeraldGreen : LiquidGlassTheme.coralRed, radius: 4)

                    Circle()
                        .trim(from: max(0.0, timeTrim - 0.001), to: min(1.0, timeTrim + 0.001))
                        .stroke(
                            isAheadOfClock ? LiquidGlassTheme.emeraldGreen : LiquidGlassTheme.coralRed,
                            style: StrokeStyle(lineWidth: outerStroke + 1.4, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                }

                // Option A: Concentric Inner Velocity Ring (`dual_ring`) + VU Meter Peak-Hold Limit Line
                if paceStyle == "dual_ring" {
                    Circle()
                        .inset(by: innerInset)
                        .stroke(Color.white.opacity(0.07), lineWidth: innerStroke)

                    // VU Retraction Trail (afterglow between live leading edge and retracting peak-hold limit line)
                    if innerPeakTrim > innerVelocityTrim + 0.008 {
                        Circle()
                            .inset(by: innerInset)
                            .trim(from: innerVelocityTrim, to: innerPeakTrim)
                            .stroke(
                                peakColor.opacity(0.30),
                                style: StrokeStyle(lineWidth: innerStroke * 0.85, lineCap: .butt)
                            )
                            .rotationEffect(.degrees(-90))
                    }

                    // Live Inner Burn Velocity Ring
                    Circle()
                        .inset(by: innerInset)
                        .trim(from: 0.0, to: innerVelocityTrim)
                        .stroke(
                            pColor,
                            style: StrokeStyle(lineWidth: innerStroke, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .shadow(color: pColor.opacity(0.55), radius: 3)

                    // VU Meter Peak-Hold Limit Line (pushed up by leading edge on hard burn, slowly retracts toward leading edge)
                    Circle()
                        .inset(by: innerInset)
                        .trim(from: max(0.0, innerPeakTrim - 0.013), to: min(1.0, innerPeakTrim + 0.013))
                        .stroke(
                            Color.white.opacity(0.92),
                            style: StrokeStyle(lineWidth: innerStroke + 2.6, lineCap: .butt)
                        )
                        .rotationEffect(.degrees(-90))
                        .shadow(color: peakColor.opacity(0.85), radius: 3)
                }

                // Center Readout
                VStack(spacing: 1) {
                    Text("\(Int(remainingPct.rounded()))%")
                        .font(LiquidGlassTheme.font(size: size * (paceStyle == "dual_ring" ? 0.185 : 0.21)))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    if paceStyle == "ghost_arc" {
                        Text("→\(Int(projectedRemAtResetPct.rounded()))%")
                            .font(LiquidGlassTheme.font(size: size * 0.105))
                            .foregroundColor(pColor)
                    } else {
                        Text(String(format: "%.1fx", paceRatio))
                            .font(LiquidGlassTheme.font(size: size * 0.105))
                            .foregroundColor(pColor)
                    }
                }
            }
            .frame(width: size, height: size)

            // Option C: Runway Depletion Bar underneath (`runway_bar`) with VU Peak-Hold Limit Line
            if paceStyle == "runway_bar" {
                let liveBar = min(1.0, max(0.05, Double(innerVelocityTrim)))
                let peakBar = min(1.0, max(liveBar, Double(innerPeakTrim)))
                LiquidProgressBar(
                    progress: liveBar,
                    accentColor: pColor,
                    height: 4.5,
                    peakProgress: peakBar
                )
                .frame(width: size * 0.92)
            }

            Text(title)
                .font(LiquidGlassTheme.font(size: 9.5))
                .foregroundColor(LiquidGlassTheme.primaryText)
                .lineLimit(1)

            if let eta = etaText {
                Text(eta)
                    .font(LiquidGlassTheme.font(size: 8))
                    .foregroundColor(willExhaust ? LiquidGlassTheme.coralRed : LiquidGlassTheme.secondaryText)
                    .lineLimit(1)
            } else {
                Text(subtitle)
                    .font(LiquidGlassTheme.font(size: 8))
                    .foregroundColor(LiquidGlassTheme.secondaryText)
                    .lineLimit(1)
            }
        }
    }
}

/// Production `12:00 ▸` Clockwise `360°` Cycle Ring × `270°` Automotive Inner RPM Tachometer:
/// - **Outer Ring (`360°` Clockwise from `12:00 ▸ 12:00`)**: Cycle begins and ends at the Gold `12:00` Flag Gate (`|▸`), tracking both Time Elapsed and Quota Burn clockwise.
/// - **Inner Ring (`270°` Open-Bottom Tachometer from `7:30 -> 4:30`)**: Tracks live AI "RPM" (`paceRatio`), `1.0x–2.0x` Redline sector, and retracting Studio VU Peak-Hold needle.
/// - Supports all 4 optional styles: `"chrono_zone"` (`EX 1`), `"pace_vector"` (`EX 2`), `"tank_countdown"` (`EX 3`), and `"daytona_coupled"` (`EX 4`).
struct Hybrid360Outer270TachGauge: View {
    let title: String
    let subtitle: String
    let usedPct: Double          // 0..100 (sweeps 360° clockwise from 12:00!)
    let timeElapsedPct: Double   // 0..100 (sweeps 360° clockwise from 12:00!)
    let paceRatio: Double        // Live AI RPM (0.0x .. 2.0x+) on 270° inner tach
    let peakPaceRatio: Double    // Retracting VU Tell-Tale Peak RPM on 270° inner tach
    let willExhaust: Bool
    let hybridStyle: String      // "chrono_zone" | "pace_vector" | "tank_countdown" | "daytona_coupled"
    var etaText: String? = nil
    var size: CGFloat = 62

    var body: some View {
        let startOuterDeg: Double = -90.0
        let gateHalfGap: CGFloat = 0.015
        let remPct = max(0.0, 100.0 - usedPct)

        let usableSpan: CGFloat = 1.0 - (gateHalfGap * 2.0)
        let uFrac = gateHalfGap + CGFloat(min(0.995, max(0.012, usedPct / 100.0))) * usableSpan
        let tFrac = gateHalfGap + CGFloat(min(0.992, max(0.012, timeElapsedPct / 100.0))) * usableSpan
        // Outer 360° ring tracks cumulative cycle usage vs. elapsed clock (`isPastClock`),
        // never hiding `usedPct` behind a solid gold bar when you still have clock headroom!
        let isPastClock = usedPct > timeElapsedPct + 1.0
        let isOverBurning = isPastClock || willExhaust
        let needleHaloColor = isPastClock ? LiquidGlassTheme.coralRed : (willExhaust ? LiquidGlassTheme.warmGold : LiquidGlassTheme.emeraldGreen)

        // Inner 270° Automotive RPM Tach Geometry (7:30 = 135° clockwise 270° to 4:30 = 405°)
        let startInnerDeg: Double = 135.0
        let innerSpan: CGFloat = 0.75
        let redlineStartFrac: CGFloat = 0.66

        let liveRpmFrac: CGFloat = paceRatio <= 1.0
            ? CGFloat(max(0.04, paceRatio)) * redlineStartFrac
            : min(1.0, redlineStartFrac + CGFloat(min(1.0, paceRatio - 1.0)) * (1.0 - redlineStartFrac))
        let effPeak = max(paceRatio, peakPaceRatio)
        let peakRpmFrac: CGFloat = effPeak <= 1.0
            ? CGFloat(max(0.04, effPeak)) * redlineStartFrac
            : min(0.995, redlineStartFrac + CGFloat(min(1.0, effPeak - 1.0)) * (1.0 - redlineStartFrac))

        let liveRpmTrim = liveRpmFrac * innerSpan
        let peakRpmTrim = peakRpmFrac * innerSpan
        let redlineTrimStart = redlineStartFrac * innerSpan

        let remClockNeeded = CGFloat((remPct / 100.0) / max(0.25, paceRatio)) * usableSpan
        let projectedEmptyClockFrac = min(1.0 - gateHalfGap, tFrac + remClockNeeded)
        let pushVectorLen = min((1.0 - gateHalfGap) - uFrac, CGFloat(min(0.25, max(0.02, paceRatio * 0.14))) * usableSpan)

        let pColor = LiquidGlassTheme.paceColor(paceRatio: paceRatio, willExhaust: willExhaust)
        let peakColor = LiquidGlassTheme.paceColor(paceRatio: effPeak, willExhaust: effPeak > 1.0 || willExhaust)

        let isLarge = size >= 76
        let outerStroke: CGFloat = isLarge ? 6.6 : 5.4
        let innerStroke: CGFloat = isLarge ? 4.4 : 3.7
        let innerInset: CGFloat = outerStroke + (isLarge ? 5.2 : 4.2)

        VStack(spacing: isLarge ? 5 : 3) {
            ZStack {
                // A. OUTER 360° CLOCKWISE CYCLE RING (BEGINS AT 12:00 ▸ ENDS AT 12:00)
                Circle()
                    .trim(from: gateHalfGap, to: 1.0 - gateHalfGap)
                    .stroke(
                        Color.white.opacity(0.10),
                        style: StrokeStyle(lineWidth: outerStroke, lineCap: .butt)
                    )
                    .rotationEffect(.degrees(startOuterDeg))

                if hybridStyle == "chrono_zone" {
                    // EXAMPLE 1: 12:00 Clockwise Sweep + Idea 1 Chrono Needle + Cushion/Overburn Zones
                    if !isPastClock {
                        Circle()
                            .trim(from: gateHalfGap, to: uFrac)
                            .stroke(
                                LiquidGlassTheme.electricCyan,
                                style: StrokeStyle(lineWidth: outerStroke, lineCap: .butt)
                            )
                            .rotationEffect(.degrees(startOuterDeg))
                            .shadow(color: LiquidGlassTheme.electricCyan.opacity(0.45), radius: 3)

                        if tFrac > uFrac + 0.010 {
                            Circle()
                                .trim(from: uFrac, to: tFrac)
                                .stroke(
                                    LiquidGlassTheme.emeraldGreen.opacity(0.72),
                                    style: StrokeStyle(lineWidth: outerStroke * 0.78, lineCap: .butt)
                                )
                                .rotationEffect(.degrees(startOuterDeg))
                        }
                    } else {
                        Circle()
                            .trim(from: gateHalfGap, to: tFrac)
                            .stroke(
                                LiquidGlassTheme.warmGold,
                                style: StrokeStyle(lineWidth: outerStroke, lineCap: .butt)
                            )
                            .rotationEffect(.degrees(startOuterDeg))

                        if uFrac > tFrac + 0.006 {
                            Circle()
                                .trim(from: tFrac, to: uFrac)
                                .stroke(
                                    LiquidGlassTheme.coralRed,
                                    style: StrokeStyle(lineWidth: outerStroke, lineCap: .butt)
                                )
                                .rotationEffect(.degrees(startOuterDeg))
                                .shadow(color: LiquidGlassTheme.coralRed.opacity(0.75), radius: 4)
                        }
                    }

                    Circle()
                        .trim(from: max(gateHalfGap, tFrac - 0.011), to: min(1.0 - gateHalfGap, tFrac + 0.011))
                        .stroke(Color.white, style: StrokeStyle(lineWidth: outerStroke + 4.2, lineCap: .butt))
                        .rotationEffect(.degrees(startOuterDeg))
                        .shadow(color: needleHaloColor, radius: 3.5)

                } else if hybridStyle == "pace_vector" {
                    // EXAMPLE 2: 12:00 Clockwise Sweep + Idea 4 Pace Bead + RPM Push Vector
                    Circle()
                        .trim(from: gateHalfGap, to: uFrac)
                        .stroke(
                            isPastClock ? LiquidGlassTheme.coralRed : LiquidGlassTheme.electricCyan,
                            style: StrokeStyle(lineWidth: outerStroke, lineCap: .butt)
                        )
                        .rotationEffect(.degrees(startOuterDeg))
                        .shadow(color: (isPastClock ? LiquidGlassTheme.coralRed : LiquidGlassTheme.electricCyan).opacity(0.5), radius: 3.5)

                    if !isPastClock && tFrac > uFrac + 0.015 {
                        Circle()
                            .trim(from: uFrac + pushVectorLen, to: max(uFrac + pushVectorLen, tFrac))
                            .stroke(
                                LiquidGlassTheme.emeraldGreen.opacity(0.82),
                                style: StrokeStyle(lineWidth: outerStroke * 0.48, lineCap: .butt, dash: [2.2, 2.2])
                            )
                            .rotationEffect(.degrees(startOuterDeg))
                    }

                    if pushVectorLen > 0.014 && paceRatio > 0.08 {
                        Circle()
                            .trim(from: uFrac, to: uFrac + pushVectorLen)
                            .stroke(
                                isOverBurning ? LiquidGlassTheme.warmGold : LiquidGlassTheme.emeraldGreen,
                                style: StrokeStyle(lineWidth: outerStroke * 0.82, lineCap: .butt, dash: [3.2, 1.5])
                            )
                            .rotationEffect(.degrees(startOuterDeg))
                            .shadow(color: pColor.opacity(0.8), radius: 3)
                    }

                    Circle()
                        .trim(from: max(gateHalfGap, tFrac - 0.001), to: min(1.0 - gateHalfGap, tFrac + 0.001))
                        .stroke(Color.white, style: StrokeStyle(lineWidth: outerStroke + 3.8, lineCap: .round))
                        .rotationEffect(.degrees(startOuterDeg))
                        .shadow(color: needleHaloColor, radius: 4)
                    Circle()
                        .trim(from: max(gateHalfGap, tFrac - 0.001), to: min(1.0 - gateHalfGap, tFrac + 0.001))
                        .stroke(
                            needleHaloColor,
                            style: StrokeStyle(lineWidth: outerStroke + 1.4, lineCap: .round)
                        )
                        .rotationEffect(.degrees(startOuterDeg))

                } else if hybridStyle == "tank_countdown" {
                    // EXAMPLE 3: 12:00 Clockwise Dual-Track Bezel (`% LEFT` readout in center!)
                    Circle()
                        .inset(by: -2.6)
                        .trim(from: gateHalfGap, to: tFrac)
                        .stroke(
                            Color.white.opacity(0.68),
                            style: StrokeStyle(lineWidth: 1.9, lineCap: .butt)
                        )
                        .rotationEffect(.degrees(startOuterDeg))

                    if !isPastClock {
                        Circle()
                            .trim(from: gateHalfGap, to: uFrac)
                            .stroke(
                                LiquidGlassTheme.emeraldGreen,
                                style: StrokeStyle(lineWidth: outerStroke, lineCap: .butt)
                            )
                            .rotationEffect(.degrees(startOuterDeg))
                            .shadow(color: LiquidGlassTheme.emeraldGreen.opacity(0.50), radius: 3)

                        if tFrac > uFrac + 0.01 {
                            Circle()
                                .trim(from: uFrac, to: tFrac)
                                .stroke(
                                    LiquidGlassTheme.electricCyan.opacity(0.50),
                                    style: StrokeStyle(lineWidth: outerStroke * 0.62, lineCap: .butt, dash: [2.4, 2.0])
                                )
                                .rotationEffect(.degrees(startOuterDeg))
                        }
                    } else {
                        Circle()
                            .trim(from: gateHalfGap, to: tFrac)
                            .stroke(
                                LiquidGlassTheme.warmGold,
                                style: StrokeStyle(lineWidth: outerStroke, lineCap: .butt)
                            )
                            .rotationEffect(.degrees(startOuterDeg))

                        if uFrac > tFrac + 0.006 {
                            Circle()
                                .trim(from: tFrac, to: uFrac)
                                .stroke(
                                    LiquidGlassTheme.coralRed,
                                    style: StrokeStyle(lineWidth: outerStroke, lineCap: .butt)
                                )
                                .rotationEffect(.degrees(startOuterDeg))
                                .shadow(color: LiquidGlassTheme.coralRed.opacity(0.75), radius: 3.5)
                        }
                    }

                    Circle()
                        .trim(from: max(gateHalfGap, tFrac - 0.010), to: min(1.0 - gateHalfGap, tFrac + 0.010))
                        .stroke(Color.white, style: StrokeStyle(lineWidth: outerStroke + 4.8, lineCap: .butt))
                        .rotationEffect(.degrees(startOuterDeg))
                        .shadow(color: needleHaloColor, radius: 3)

                } else {
                    // EXAMPLE 4: 12:00 Clockwise Daytona Coupled (Clock Needle + Burn Bead + Projected Empty Stop-Bar)
                    Circle()
                        .trim(from: gateHalfGap, to: uFrac)
                        .stroke(
                            isPastClock ? LiquidGlassTheme.coralRed : LiquidGlassTheme.electricCyan,
                            style: StrokeStyle(lineWidth: outerStroke, lineCap: .butt)
                        )
                        .rotationEffect(.degrees(startOuterDeg))
                        .shadow(color: (isPastClock ? LiquidGlassTheme.coralRed : LiquidGlassTheme.electricCyan).opacity(0.45), radius: 3.5)

                    let lowT = min(uFrac, tFrac)
                    let highT = max(uFrac, tFrac)
                    if highT > lowT + 0.012 {
                        Circle()
                            .trim(from: lowT, to: highT)
                            .stroke(
                                isPastClock ? LiquidGlassTheme.coralRed.opacity(0.85) : LiquidGlassTheme.emeraldGreen.opacity(0.82),
                                style: StrokeStyle(lineWidth: outerStroke * 0.48, lineCap: .butt, dash: [2.2, 2.2])
                            )
                            .rotationEffect(.degrees(startOuterDeg))
                    }

                    if willExhaust && projectedEmptyClockFrac > uFrac + 0.03 {
                        Circle()
                            .trim(from: uFrac, to: projectedEmptyClockFrac)
                            .stroke(
                                LiquidGlassTheme.warmGold.opacity(0.55),
                                style: StrokeStyle(lineWidth: outerStroke * 0.36, lineCap: .butt, dash: [1.6, 2.4])
                            )
                            .rotationEffect(.degrees(startOuterDeg))

                        Circle()
                            .trim(from: max(gateHalfGap, projectedEmptyClockFrac - 0.009), to: min(1.0 - gateHalfGap, projectedEmptyClockFrac + 0.009))
                            .stroke(LiquidGlassTheme.warmGold, style: StrokeStyle(lineWidth: outerStroke + 3.4, lineCap: .butt))
                            .rotationEffect(.degrees(startOuterDeg))
                            .shadow(color: LiquidGlassTheme.warmGold.opacity(0.9), radius: 3)
                    }

                    Circle()
                        .trim(from: max(gateHalfGap, uFrac - 0.001), to: min(1.0 - gateHalfGap, uFrac + 0.001))
                        .stroke(Color.white, style: StrokeStyle(lineWidth: outerStroke + 2.2, lineCap: .round))
                        .rotationEffect(.degrees(startOuterDeg))

                    Circle()
                        .trim(from: max(gateHalfGap, tFrac - 0.011), to: min(1.0 - gateHalfGap, tFrac + 0.011))
                        .stroke(Color.white, style: StrokeStyle(lineWidth: outerStroke + 4.2, lineCap: .butt))
                        .rotationEffect(.degrees(startOuterDeg))
                        .shadow(color: needleHaloColor, radius: 3.5)
                }

                // A2. TOPMOST `12:00` CYCLE START/END CROWN GATE + CLOCKWISE `▸` INDICATOR
                ForEach([0.25, 0.50, 0.75], id: \.self) { q in
                    let qVal = CGFloat(q)
                    Circle()
                        .trim(from: qVal - 0.0035, to: qVal + 0.0035)
                        .stroke(Color.white.opacity(0.38), lineWidth: outerStroke + 1.8)
                        .rotationEffect(.degrees(startOuterDeg))
                }

                VStack(spacing: 0) {
                    ZStack {
                        Capsule()
                            .fill(LiquidGlassTheme.warmGold)
                            .frame(width: isLarge ? 2.6 : 2.2, height: outerStroke + (isLarge ? 6.0 : 5.0))
                            .shadow(color: LiquidGlassTheme.warmGold.opacity(0.95), radius: 3)
                        Image(systemName: "arrowtriangle.right.fill")
                            .font(.system(size: isLarge ? 5.2 : 4.3, weight: .black))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                            .offset(x: isLarge ? 5.4 : 4.5, y: isLarge ? -3.8 : -3.1)
                    }
                    Spacer()
                }
                .frame(width: size, height: size + (isLarge ? 6.0 : 4.8))

                // B. INNER 270° OPEN-BOTTOM AUTOMOTIVE RPM TACHOMETER (7:30 -> 4:30)
                Circle()
                    .inset(by: innerInset)
                    .trim(from: 0.0, to: redlineTrimStart)
                    .stroke(Color.white.opacity(0.09), style: StrokeStyle(lineWidth: innerStroke, lineCap: .round))
                    .rotationEffect(.degrees(startInnerDeg))

                Circle()
                    .inset(by: innerInset)
                    .trim(from: redlineTrimStart, to: innerSpan)
                    .stroke(
                        LiquidGlassTheme.coralRed.opacity(0.30),
                        style: StrokeStyle(
                            lineWidth: innerStroke,
                            lineCap: .butt,
                            dash: hybridStyle == "tank_countdown" ? [2.2, 1.4] : []
                        )
                    )
                    .rotationEffect(.degrees(startInnerDeg))

                ForEach([0.0, 0.33, 0.66, 1.0], id: \.self) { rTick in
                    let tPos = CGFloat(rTick) * innerSpan
                    Circle()
                        .inset(by: innerInset)
                        .trim(from: max(0.0, tPos - 0.005), to: min(innerSpan, tPos + 0.005))
                        .stroke(
                            rTick >= 0.66 ? LiquidGlassTheme.coralRed.opacity(0.75) : Color.white.opacity(0.32),
                            lineWidth: innerStroke + 1.8
                        )
                        .rotationEffect(.degrees(startInnerDeg))
                }

                if peakRpmTrim > liveRpmTrim + 0.008 {
                    Circle()
                        .inset(by: innerInset)
                        .trim(from: liveRpmTrim, to: peakRpmTrim)
                        .stroke(peakColor.opacity(0.34), style: StrokeStyle(lineWidth: innerStroke * 0.85, lineCap: .butt))
                        .rotationEffect(.degrees(startInnerDeg))
                }

                if hybridStyle == "pace_vector" {
                    Circle()
                        .inset(by: innerInset)
                        .trim(from: 0.0, to: liveRpmTrim)
                        .stroke(
                            pColor,
                            style: StrokeStyle(lineWidth: innerStroke, lineCap: .butt, dash: [3.0, 1.5])
                        )
                        .rotationEffect(.degrees(startInnerDeg))
                        .shadow(color: pColor.opacity(0.65), radius: 2.5)
                } else {
                    Circle()
                        .inset(by: innerInset)
                        .trim(from: 0.0, to: liveRpmTrim)
                        .stroke(pColor, style: StrokeStyle(lineWidth: innerStroke, lineCap: .round))
                        .rotationEffect(.degrees(startInnerDeg))
                        .shadow(color: pColor.opacity(0.60), radius: 2.5)
                }

                Circle()
                    .inset(by: innerInset)
                    .trim(from: max(0.0, peakRpmTrim - 0.011), to: min(innerSpan, peakRpmTrim + 0.011))
                    .stroke(Color.white.opacity(0.96), style: StrokeStyle(lineWidth: innerStroke + 2.5, lineCap: .butt))
                    .rotationEffect(.degrees(startInnerDeg))
                    .shadow(color: peakColor.opacity(0.9), radius: 2.5)

                // C. CENTER DIGITAL READOUT + 270° OPEN-THROAT RPM CALLOUT
                VStack(spacing: 0.0) {
                    Text(hybridStyle == "tank_countdown" ? "\(Int(remPct.rounded()))%" : "\(Int(usedPct.rounded()))%")
                        .font(LiquidGlassTheme.font(size: size * 0.172))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Text(String(format: "%.1fx", paceRatio))
                        .font(LiquidGlassTheme.font(size: size * 0.105))
                        .foregroundColor(pColor)
                }
                .offset(y: -1.5)

                Text("RPM")
                    .font(LiquidGlassTheme.font(size: isLarge ? 6.4 : 5.1))
                    .foregroundColor(isOverBurning ? LiquidGlassTheme.coralRed.opacity(0.9) : LiquidGlassTheme.secondaryText)
                    .offset(y: size * 0.245)
            }
            .frame(width: size, height: size)

            Text(title)
                .font(LiquidGlassTheme.font(size: isLarge ? 9.5 : 9.0))
                .foregroundColor(LiquidGlassTheme.primaryText)
                .lineLimit(1)

            if let eta = etaText {
                Text(eta)
                    .font(LiquidGlassTheme.font(size: isLarge ? 8.0 : 7.5))
                    .foregroundColor(willExhaust ? LiquidGlassTheme.coralRed : LiquidGlassTheme.secondaryText)
                    .lineLimit(1)
            } else {
                Text(subtitle)
                    .font(LiquidGlassTheme.font(size: isLarge ? 8.0 : 7.5))
                    .foregroundColor(LiquidGlassTheme.secondaryText)
                    .lineLimit(1)
            }
        }
    }
}

/// Sleek Horizontal Liquid Glass Progress Bar (with optional Multi-Stop Threshold Gradient & Studio VU Peak-Hold Limit Line)
struct LiquidProgressBar: View {
    let progress: Double // 0.0 .. 1.0
    let accentColor: Color
    var startColor: Color? = nil
    var height: CGFloat = 7
    var peakProgress: Double? = nil

    var body: some View {
        GeometryReader { geo in
            let liveFrac = CGFloat(min(1.0, max(0.0, progress)))
            let liveW = max(height, geo.size.width * liveFrac)
            let leadCol = startColor ?? accentColor.opacity(0.75)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.09))
                    .frame(height: height)

                if let pk = peakProgress {
                    let peakFrac = CGFloat(min(1.0, max(Double(liveFrac), pk)))
                    let peakW = max(liveW, geo.size.width * peakFrac)
                    if peakW > liveW + 1.5 {
                        Capsule()
                            .fill(accentColor.opacity(0.26))
                            .frame(width: peakW, height: height)
                    }
                }

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [leadCol, accentColor],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: liveW, height: height)
                    .shadow(color: accentColor.opacity(0.55), radius: 4, x: 0, y: 0)

                if let pk = peakProgress {
                    let peakFrac = CGFloat(min(1.0, max(Double(liveFrac), pk)))
                    let peakX = min(geo.size.width - 2.0, max(liveW - 1.5, geo.size.width * peakFrac - 1.0))
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Color.white.opacity(0.92))
                        .frame(width: 2.2, height: height + 3.0)
                        .shadow(color: accentColor.opacity(0.85), radius: 2)
                        .offset(x: max(0, peakX))
                }
            }
        }
        .frame(height: height)
    }
}
