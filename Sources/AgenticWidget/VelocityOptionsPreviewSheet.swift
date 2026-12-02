import SwiftUI

struct VelocityOptionsPreviewSheet: View {
    let livePayload: TelemetryPayload

    var body: some View {
        ZStack {
            // Atmospheric Obsidian & Warm/Cyan Bench Glow Backdrop
            LiquidGlassTheme.obsidianBase
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.warmGold.opacity(0.16), .clear],
                        center: .topLeading,
                        startRadius: 20,
                        endRadius: 520
                    )
                )
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.electricCyan.opacity(0.14), .clear],
                        center: .bottomTrailing,
                        startRadius: 20,
                        endRadius: 560
                    )
                )

            VStack(alignment: .leading, spacing: 22) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("VELOCITY & BURN-PACE VISUALIZATION OPTIONS")
                            .font(LiquidGlassTheme.font(size: 16))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                        Text("LIVE TELEMETRY (TOP ROW: SAFE 0.2X PACE) VS. SIMULATED SPRINT CHURN WARNING (BOTTOM ROW: 1.8X PACE — KILLS QUOTA IN 1H 22M)")
                            .font(LiquidGlassTheme.font(size: 9))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                    }
                    Spacer()
                    Text("SWITCHABLE LIVE IN SETTINGS TAB")
                        .font(LiquidGlassTheme.font(size: 9))
                        .foregroundColor(LiquidGlassTheme.electricCyan)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                }

                // 3 Columns comparing Option A, Option B, Option C
                HStack(alignment: .top, spacing: 18) {
                    optionColumn(
                        badge: "OPTION A (DEFAULT)",
                        title: "INNER VELOCITY RING",
                        desc: "Outer ring = % Quota Left. Inner concentric ring = Live Burn Velocity vs. 9 o'clock 1.0x safe tick. Turns Coral Red when pace > 1.0x.",
                        paceStyle: "dual_ring"
                    )

                    optionColumn(
                        badge: "OPTION B",
                        title: "GHOST SURVIVOR ARC",
                        desc: "Single ring split into two zones: bright arc = % guaranteed left at reset; dimmed/red tail = quota projected to burn before reset.",
                        paceStyle: "ghost_arc"
                    )

                    optionColumn(
                        badge: "OPTION C",
                        title: "RUNWAY HEALTH BAR",
                        desc: "Clean single quota ring + glowing horizontal Runway Health Bar underneath that shrinks and turns Coral Red when churning too fast.",
                        paceStyle: "runway_bar"
                    )
                }
            }
            .padding(28)
        }
        .frame(width: 980, height: 540)
    }

    @ViewBuilder
    private func optionColumn(badge: String, title: String, desc: String, paceStyle: String) -> some View {
        let g5 = livePayload.geminiUsage.fiveHourGauge

        LiquidGlassCard(cornerRadius: 18, tintColor: LiquidGlassTheme.electricCyan, tintOpacity: 0.12, paddingAmount: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(badge)
                        .font(LiquidGlassTheme.font(size: 8.5))
                        .foregroundColor(LiquidGlassTheme.warmGold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(LiquidGlassTheme.warmGold.opacity(0.14)))
                    Spacer()
                }

                Text(title)
                    .font(LiquidGlassTheme.font(size: 13))
                    .foregroundColor(LiquidGlassTheme.primaryText)

                Text(desc)
                    .font(LiquidGlassTheme.font(size: 8.5))
                    .foregroundColor(LiquidGlassTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(height: 38, alignment: .topLeading)

                Divider().background(Color.white.opacity(0.12))

                // Row 1: Current Live Safe Pace (with VU Peak-Hold Retracting Toward Leading Edge)
                VStack(alignment: .leading, spacing: 6) {
                    Text("1. COOLING DOWN (VU LIMIT RETRACTING 0.85X → 0.28X)")
                        .font(LiquidGlassTheme.font(size: 8))
                        .foregroundColor(LiquidGlassTheme.emeraldGreen)

                    HStack(spacing: 16) {
                        CircularQuotaGauge(
                            title: "5H LIMIT",
                            subtitle: "RESETS \(TelemetryViewModel.formatDuration(g5.fullWindowResetSeconds))",
                            remainingPct: g5.remainingPct,
                            usedTurns: g5.usedTurns,
                            budgetTurns: g5.budgetTurns,
                            accentColor: LiquidGlassTheme.electricCyan,
                            paceStyle: paceStyle,
                            paceRatio: max(0.28, g5.paceRatio ?? 0.28),
                            peakPaceRatio: max(0.85, g5.peakPaceRatio ?? 0.85),
                            projectedRemAtResetPct: g5.projectedRemAtResetPct ?? 66.0,
                            willExhaust: false,
                            etaText: "SAFE (12h RUN)",
                            size: 76
                        )

                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(Int(g5.remainingPct.rounded()))% LEFT")
                                .font(LiquidGlassTheme.font(size: 11))
                                .foregroundColor(LiquidGlassTheme.primaryText)
                            Text("VU PEAK: 0.85x → 0.28x")
                                .font(LiquidGlassTheme.font(size: 8.5))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                            Text(String(format: "BURN: %.1f%%/HR (0.3x)", g5.burnPctPerHour ?? 6.7))
                                .font(LiquidGlassTheme.font(size: 8))
                                .foregroundColor(LiquidGlassTheme.secondaryText)
                            Text("RESET IN \(TelemetryViewModel.formatDuration(g5.fullWindowResetSeconds))")
                                .font(LiquidGlassTheme.font(size: 8))
                                .foregroundColor(LiquidGlassTheme.electricCyan)
                        }
                    }
                }

                Divider().background(Color.white.opacity(0.12))

                // Row 2: Simulated Heavy Churn ("Kill in 1h 22m" Warning State — VU Limit Pushed by Leading Edge)
                VStack(alignment: .leading, spacing: 6) {
                    Text("2. HARD BURN PUSHING VU LIMIT LINE (1.85X)")
                        .font(LiquidGlassTheme.font(size: 8))
                        .foregroundColor(LiquidGlassTheme.coralRed)

                    HStack(spacing: 16) {
                        CircularQuotaGauge(
                            title: "5H LIMIT",
                            subtitle: "RESETS 2h 46m",
                            remainingPct: 54.0,
                            usedTurns: 580,
                            budgetTurns: 1200,
                            accentColor: LiquidGlassTheme.electricCyan,
                            paceStyle: paceStyle,
                            paceRatio: 1.85,
                            peakPaceRatio: 1.85,
                            projectedRemAtResetPct: 0.0,
                            willExhaust: true,
                            etaText: "KILL IN 1h 22m!",
                            size: 76
                        )

                        VStack(alignment: .leading, spacing: 4) {
                            Text("54% LEFT")
                                .font(LiquidGlassTheme.font(size: 11))
                                .foregroundColor(LiquidGlassTheme.primaryText)
                            Text("KILL IN 1h 22m!")
                                .font(LiquidGlassTheme.font(size: 9))
                                .foregroundColor(LiquidGlassTheme.coralRed)
                            Text("VU PEAK LOCKED AT 1.85x")
                                .font(LiquidGlassTheme.font(size: 8))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                            Text("RESET IN 2h 46m")
                                .font(LiquidGlassTheme.font(size: 8))
                                .foregroundColor(LiquidGlassTheme.secondaryText)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

@MainActor
struct HUDModesPreviewSheet: View {
    let livePayload: TelemetryPayload

    private func makeVM(mode: HUDLayoutMode, showAgy: Bool, showChat: Bool) -> TelemetryViewModel {
        let vm = TelemetryViewModel()
        vm.payload = livePayload
        vm.hudLayoutMode = mode
        vm.isAntigravityExpanded = showAgy
        vm.isGeminiChatExpanded = showChat
        return vm
    }

    var body: some View {
        ZStack {
            LiquidGlassTheme.obsidianBase
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.warmGold.opacity(0.15), .clear],
                        center: .topLeading,
                        startRadius: 20,
                        endRadius: 560
                    )
                )
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.electricCyan.opacity(0.14), .clear],
                        center: .bottomTrailing,
                        startRadius: 20,
                        endRadius: 580
                    )
                )

            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("GEMINI HUD — PILL-FREE CARDS + STUDIO VU PEAK-HOLD INNER RING")
                            .font(LiquidGlassTheme.font(size: 15))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                        Text("NO HEADER PILLS · SECTIONS TOGGLED IN SETTINGS · VU LIMIT LINE PUSHES WITH LEADING EDGE & SLOWLY RETRACTS")
                            .font(LiquidGlassTheme.font(size: 8.5))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                    }
                    Spacer()
                    Text("ZERO-TOKEN ECO-ENGINE")
                        .font(LiquidGlassTheme.font(size: 8.5))
                        .foregroundColor(LiquidGlassTheme.emeraldGreen)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.white.opacity(0.08)))
                }

                HStack(alignment: .top, spacing: 22) {
                    // Column 1: Vertical Tower (Both Shown)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("1. VERTICAL (AGY + LEDGER + CHAT)")
                            .font(LiquidGlassTheme.font(size: 9))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                        FloatingHUDView(viewModel: makeVM(mode: .vertical, showAgy: true, showChat: true), isSnapshotRender: true)
                    }

                    // Column 2: Vertical Tower (Toggled Variations + VU Meter Demo)
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("2A. LEDGER + GEMINI CHAT ONLY")
                                .font(LiquidGlassTheme.font(size: 9))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                            FloatingHUDView(viewModel: makeVM(mode: .vertical, showAgy: false, showChat: true), isSnapshotRender: true)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("2B. STUDIO VU PEAK-HOLD LIMIT LINE")
                                .font(LiquidGlassTheme.font(size: 9))
                                .foregroundColor(LiquidGlassTheme.electricCyan)
                            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.warmGold, tintOpacity: 0.14, paddingAmount: 10) {
                                HStack(spacing: 14) {
                                    CircularQuotaGauge(
                                        title: "PUSHING UP",
                                        subtitle: "1.6x LIVE = PEAK",
                                        remainingPct: 62.0,
                                        usedTurns: 310,
                                        budgetTurns: 800,
                                        accentColor: LiquidGlassTheme.electricCyan,
                                        paceStyle: "dual_ring",
                                        paceRatio: 1.60,
                                        peakPaceRatio: 1.60,
                                        projectedRemAtResetPct: 0.0,
                                        willExhaust: true,
                                        etaText: "PUSHING EDGE",
                                        size: 68
                                    )
                                    CircularQuotaGauge(
                                        title: "RETRACTING",
                                        subtitle: "1.6x → 0.4x LIVE",
                                        remainingPct: 62.0,
                                        usedTurns: 310,
                                        budgetTurns: 800,
                                        accentColor: LiquidGlassTheme.electricCyan,
                                        paceStyle: "dual_ring",
                                        paceRatio: 0.42,
                                        peakPaceRatio: 1.35,
                                        projectedRemAtResetPct: 51.0,
                                        willExhaust: false,
                                        etaText: "DRAWING DOWN",
                                        size: 68
                                    )
                                }
                            }
                            .frame(width: 214)
                        }
                    }

                    // Column 3: Wide Horizontal Mode + Compact Pill Mode
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("3. WIDE HORIZONTAL HUD (PILL-FREE)")
                                .font(LiquidGlassTheme.font(size: 9))
                                .foregroundColor(LiquidGlassTheme.electricCyan)
                            FloatingHUDView(viewModel: makeVM(mode: .horizontal, showAgy: true, showChat: true), isSnapshotRender: true)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("4. COMPACT PILL MODE (AGY + CHAT + LEDGER)")
                                .font(LiquidGlassTheme.font(size: 9))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                            FloatingHUDView(viewModel: makeVM(mode: .compact, showAgy: true, showChat: true), isSnapshotRender: true)
                        }
                    }
                }
            }
            .padding(26)
        }
        .frame(width: 920, height: 560)
    }
}

/// Renders a single Vertical HUD Tower showcasing one of the 4 Outer-Ring Time-Left Marker designs
/// using the exact screenshot values:
/// - 5H LIMIT: 65% Quota Left vs. 59m Reset (20% Time Left -> +45% AHEAD OF CLOCK)
/// - WEEKLY:   45% Quota Left vs. 3d 19h Reset (54% Time Left -> -9% BEHIND CLOCK)
struct VerticalTimeIdeaHUD: View {
    let timeMarkerStyle: String
    let livePayload: TelemetryPayload

    var body: some View {
        let cl = livePayload.cloudLedger
        let web = livePayload.geminiUsage.geminiWebGauge
        let used5h = web.fiveHourUsedPct ?? max(0.0, 100.0 - web.fiveHourRemainingPct)
        let rem5h = web.fiveHourRemainingPct
        let used7d = web.weeklyUsedPct ?? max(0.0, 100.0 - web.weeklyRemainingPct)
        let rem7d = web.weeklyRemainingPct

        VStack(spacing: 8) {
            // Top Bar
            HStack {
                HStack(spacing: 5) {
                    Circle()
                        .fill(LiquidGlassTheme.emeraldGreen)
                        .frame(width: 7, height: 7)
                        .shadow(color: LiquidGlassTheme.emeraldGreen, radius: 4)
                    Text("GEMINI HUD")
                        .font(LiquidGlassTheme.font(size: 9))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                }
                Spacer()
                HStack(spacing: 5) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(LiquidGlassTheme.electricCyan)
                        .padding(4)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                    Image(systemName: "rectangle.split.2x1")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(LiquidGlassTheme.warmGold)
                        .padding(4)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                    Image(systemName: "xmark")
                        .font(.system(size: 8.0, weight: .bold))
                        .foregroundColor(LiquidGlassTheme.secondaryText)
                        .padding(4)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                }
            }

            // 1. 5H LIMIT Card (65% Quota Left vs. 59m = 19.7% Time Left -> +45% AHEAD OF CLOCK)
            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.electricCyan, tintOpacity: 0.14, paddingAmount: 8) {
                HStack(spacing: 10) {
                    CircularQuotaGauge(
                        title: "5H LIMIT",
                        subtitle: "RESETS 59m",
                        remainingPct: 65.0,
                        usedTurns: 280,
                        budgetTurns: 800,
                        accentColor: LiquidGlassTheme.electricCyan,
                        paceStyle: "dual_ring",
                        paceRatio: 0.05,
                        peakPaceRatio: 0.22,
                        projectedRemAtResetPct: 65.0,
                        willExhaust: false,
                        timeRemainingPct: 19.7, // 59m / 300m = 19.7% of 5h left
                        timeMarkerStyle: timeMarkerStyle,
                        size: 60
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text("65% LEFT")
                            .font(LiquidGlassTheme.font(size: 10.5))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Text("+45% AHEAD OF CLOCK")
                            .font(LiquidGlassTheme.font(size: 7.4))
                            .foregroundColor(LiquidGlassTheme.emeraldGreen)
                            .lineLimit(1)
                        Text("BURN: 0.0%/HR")
                            .font(LiquidGlassTheme.font(size: 7.3))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Text("RESET: 59m (20% T)")
                            .font(LiquidGlassTheme.font(size: 7.3))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                    }
                    Spacer(minLength: 0)
                }
            }

            // 2. WEEKLY Card (45% Quota Left vs. 3d 19h = 54.2% Time Left -> -9% BEHIND CLOCK)
            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.electricBlue, tintOpacity: 0.14, paddingAmount: 8) {
                HStack(spacing: 10) {
                    CircularQuotaGauge(
                        title: "WEEKLY",
                        subtitle: "RESETS 3d 19h",
                        remainingPct: 45.0,
                        usedTurns: 8250,
                        budgetTurns: 15000,
                        accentColor: LiquidGlassTheme.warmGold,
                        paceStyle: "dual_ring",
                        paceRatio: 0.80,
                        peakPaceRatio: 0.85,
                        projectedRemAtResetPct: 10.0,
                        willExhaust: false,
                        timeRemainingPct: 54.2, // 91h / 168h = 54.2% of 7d left
                        timeMarkerStyle: timeMarkerStyle,
                        size: 60
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text("45% LEFT")
                            .font(LiquidGlassTheme.font(size: 10.5))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Text("-9% BEHIND CLOCK")
                            .font(LiquidGlassTheme.font(size: 7.4))
                            .foregroundColor(LiquidGlassTheme.coralRed)
                            .lineLimit(1)
                        Text("BURN: 9.2%/DAY")
                            .font(LiquidGlassTheme.font(size: 7.3))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Text("RESET: 3d 19h (54% T)")
                            .font(LiquidGlassTheme.font(size: 7.3))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                    }
                    Spacer(minLength: 0)
                }
            }

            // 3. Cloud / AI Studio Credits Card
            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.warmGold, tintOpacity: 0.15, paddingAmount: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("CLOUD / AI STUDIO")
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Spacer()
                        Text("LIVE")
                            .font(LiquidGlassTheme.font(size: 6.8))
                            .foregroundColor(LiquidGlassTheme.emeraldGreen)
                    }
                    Text(String(format: "$%.2f", cl.totalLiveRemainingUsd))
                        .font(LiquidGlassTheme.font(size: 15.5))
                        .foregroundColor(LiquidGlassTheme.warmGold)
                    HStack {
                        Text(String(format: "GDP: $%.2f", cl.gdpMonthlyRemainingUsd))
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Spacer()
                        Text(String(format: "TRIAL: $%.0f", cl.freeTrialRemainingUsd))
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                    }
                }
            }

            // 4. Gemini Chat Card
            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.electricBlue, tintOpacity: 0.16, paddingAmount: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("GEMINI CHAT")
                            .font(LiquidGlassTheme.font(size: 7.6))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                        Spacer()
                        Text("\(Int(used5h.rounded()))%U · \(Int(rem5h.rounded()))%L")
                            .font(LiquidGlassTheme.font(size: 7.0))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                    }
                    LiquidProgressBar(progress: max(0.04, used5h / 100.0), accentColor: LiquidGlassTheme.usageBarColor(usedPct: used5h), height: 5.0)
                    HStack {
                        Text("WK: \(Int(used7d.rounded()))%U · \(Int(rem7d.rounded()))%L")
                            .font(LiquidGlassTheme.font(size: 6.8))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Spacer()
                        Text("RESETS 4h")
                            .font(LiquidGlassTheme.font(size: 6.8))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                    }
                }
            }
        }
        .padding(11)
        .frame(width: 214)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LiquidGlassTheme.obsidianBase.opacity(0.92))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.32),
                            LiquidGlassTheme.warmGold.opacity(0.24),
                            Color.white.opacity(0.08),
                            LiquidGlassTheme.electricCyan.opacity(0.22)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.2
                )
        )
    }
}

struct SingleVerticalTimeIdeaSheet: View {
    let ideaNumber: Int
    let badge: String
    let title: String
    let subtitle: String
    let timeMarkerStyle: String
    let livePayload: TelemetryPayload

    var body: some View {
        ZStack {
            LiquidGlassTheme.obsidianBase
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.warmGold.opacity(0.16), .clear],
                        center: .topLeading,
                        startRadius: 15,
                        endRadius: 340
                    )
                )
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.electricCyan.opacity(0.15), .clear],
                        center: .bottomTrailing,
                        startRadius: 15,
                        endRadius: 340
                    )
                )

            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(badge)
                        .font(LiquidGlassTheme.font(size: 8.5))
                        .foregroundColor(LiquidGlassTheme.warmGold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(LiquidGlassTheme.warmGold.opacity(0.15)))
                    Text(title)
                        .font(LiquidGlassTheme.font(size: 12.5))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Text(subtitle)
                        .font(LiquidGlassTheme.font(size: 7.8))
                        .foregroundColor(LiquidGlassTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(width: 230, alignment: .leading)

                VerticalTimeIdeaHUD(timeMarkerStyle: timeMarkerStyle, livePayload: livePayload)
            }
            .padding(20)
        }
        .frame(width: 274, height: 556)
    }
}

struct TimeMarkerIdeasPreviewSheet: View {
    let livePayload: TelemetryPayload

    var body: some View {
        ZStack {
            LiquidGlassTheme.obsidianBase
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.warmGold.opacity(0.16), .clear],
                        center: .topLeading,
                        startRadius: 20,
                        endRadius: 620
                    )
                )
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.electricCyan.opacity(0.14), .clear],
                        center: .bottomTrailing,
                        startRadius: 20,
                        endRadius: 620
                    )
                )

            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("4 OUTER-RING TIME-LEFT VS. QUOTA-LEFT CONCEPTS (VERTICAL LAYOUT)")
                            .font(LiquidGlassTheme.font(size: 15))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                        Text("TOP CARD (5H): 65% QUOTA LEFT VS 59m (20% TIME LEFT) = +45% AHEAD OF CLOCK (GREEN)  ·  BOTTOM CARD (WEEKLY): 45% QUOTA LEFT VS 3d 19h (54% TIME LEFT) = -9% BEHIND CLOCK (RED)")
                            .font(LiquidGlassTheme.font(size: 8.2))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                    }
                    Spacer()
                }

                HStack(alignment: .top, spacing: 16) {
                    ideaCol(
                        badge: "IDEA 1",
                        title: "CHRONO NEEDLE + GAP",
                        desc: "White needle on outer ring marks Time Left. Coral Red bridge shows deficit when behind clock; Emerald highlight shows surplus.",
                        style: "chrono_needle"
                    )
                    ideaCol(
                        badge: "IDEA 2",
                        title: "SPLIT-TONE OUTER RING",
                        desc: "Outer ring splits at the clock mark: Ice White = time needed, Emerald Green = bonus surplus (5H), Coral Red = clock deficit (Weekly).",
                        style: "split_tone"
                    )
                    ideaCol(
                        badge: "IDEA 3",
                        title: "ORBITAL CLOCK HALO",
                        desc: "Thin 3rd outer bezel ring tracks the clock outside your Quota Ring. Overhangs in Coral Red when the clock is ahead of your quota.",
                        style: "orbital_halo"
                    )
                    ideaCol(
                        badge: "IDEA 4",
                        title: "PACEMAKER BEAD + DASH",
                        desc: "Glowing Pacemaker Bead rides the outer track at Time Left with a dashed bridge (Green dashes = ahead, Red dashes = behind).",
                        style: "pacemaker_bead"
                    )
                }
            }
            .padding(24)
        }
        .frame(width: 970, height: 600)
    }

    @ViewBuilder
    private func ideaCol(badge: String, title: String, desc: String, style: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(badge)
                    .font(LiquidGlassTheme.font(size: 8.0))
                    .foregroundColor(LiquidGlassTheme.warmGold)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(Capsule().fill(LiquidGlassTheme.warmGold.opacity(0.15)))
                Text(title)
                    .font(LiquidGlassTheme.font(size: 11))
                    .foregroundColor(LiquidGlassTheme.primaryText)
                Text(desc)
                    .font(LiquidGlassTheme.font(size: 7.4))
                    .foregroundColor(LiquidGlassTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(height: 36, alignment: .topLeading)
            }
            .frame(width: 214, alignment: .leading)

            VerticalTimeIdeaHUD(timeMarkerStyle: style, livePayload: livePayload)
        }
    }
}

// MARK: - Automotive Clockwise Gauge Concepts (Examples 1–4)

/// Clockwise Automotive Binnacle Gauge supporting:
/// - `"gt_needle"` (Example 1: 270° GT Tachometer `7:30 -> 4:30` + Idea 1 Chrono Needle & Surplus/Overburn Zone)
/// - `"pace_bead"` (Example 2: 270° Pace-Car Cluster `7:30 -> 4:30` + Idea 4 Glowing Bead & Redline Exhaustion Trajectory)
/// - `"fuel_range"` (Example 3: 270° Clockwise Fuel-Reserve Gauge showing `% LEFT` anchored to `4:30` Reset + Idea 1/4 Hybrid)
/// - `"daytona_360"` (Example 4: 360° Daytona Chronograph `12:00 -> 12:00` Clockwise + Combined Idea 1 Needle & Idea 4 Bead)
struct AutomotiveClusterGauge: View {
    let title: String
    let subtitle: String
    let usedPct: Double          // 0..100 (sweeps clockwise!)
    let timeElapsedPct: Double   // 0..100 (sweeps clockwise toward Reset!)
    let paceRatio: Double        // Live RPM (0.0x .. 2.0x)
    let peakPaceRatio: Double    // VU Tell-Tale Peak RPM
    let willExhaust: Bool
    let clusterStyle: String     // "gt_needle" | "pace_bead" | "fuel_range" | "daytona_360"
    var size: CGFloat = 62

    var body: some View {
        let is270 = (clusterStyle != "daytona_360")
        let arcSpan: CGFloat = is270 ? 0.75 : 1.0
        let startDeg: Double = is270 ? 135.0 : -90.0

        let remPct = max(0.0, 100.0 - usedPct)
        let uFrac = CGFloat(min(1.0, max(0.02, usedPct / 100.0)))
        let tFrac = CGFloat(min(0.985, max(0.02, timeElapsedPct / 100.0)))

        // Under-burned (Good / Can Boost!) when `usedPct <= timeElapsedPct`
        // Over-burned (Hot / Ahead of Clock!) when `usedPct > timeElapsedPct` or `willExhaust`
        let isOverBurning = (usedPct > timeElapsedPct + 1.0) || willExhaust

        let uTrim = uFrac * arcSpan
        let tTrim = tFrac * arcSpan

        // Map Inner Tachometer RPM (`paceRatio` 0.0..1.0 -> 0.0..0.68 of span; 1.0..2.0 -> 0.68..1.0 Redline Zone!)
        let redlineStartFrac: CGFloat = 0.68
        let liveRpmFrac: CGFloat = paceRatio <= 1.0
            ? CGFloat(max(0.04, paceRatio)) * redlineStartFrac
            : min(1.0, redlineStartFrac + CGFloat(min(1.0, paceRatio - 1.0)) * (1.0 - redlineStartFrac))
        let effPeak = max(paceRatio, peakPaceRatio)
        let peakRpmFrac: CGFloat = effPeak <= 1.0
            ? CGFloat(max(0.04, effPeak)) * redlineStartFrac
            : min(0.99, redlineStartFrac + CGFloat(min(1.0, effPeak - 1.0)) * (1.0 - redlineStartFrac))

        let liveRpmTrim = liveRpmFrac * arcSpan
        let peakRpmTrim = peakRpmFrac * arcSpan
        let redlineTrimStart = redlineStartFrac * arcSpan

        let pColor = LiquidGlassTheme.paceColor(paceRatio: paceRatio, willExhaust: willExhaust)
        let peakColor = LiquidGlassTheme.paceColor(paceRatio: effPeak, willExhaust: effPeak > 1.0 || willExhaust)
        let outerStroke: CGFloat = 5.8
        let innerStroke: CGFloat = 3.5
        let innerInset: CGFloat = outerStroke + 3.4

        VStack(spacing: 3) {
            ZStack {
                // 1. Outer Binnacle Track (270° or 360° Clockwise)
                Circle()
                    .trim(from: 0.0, to: arcSpan)
                    .stroke(
                        Color.white.opacity(0.10),
                        style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                    )
                    .rotationEffect(.degrees(startDeg))

                // Subtle Automotive Scale Ticks (25%, 50%, 75%, 100% Checkered Reset)
                ForEach([0.25, 0.50, 0.75, 1.0], id: \.self) { mark in
                    let mT = CGFloat(mark) * arcSpan
                    Circle()
                        .trim(from: max(0.0, mT - 0.004), to: min(arcSpan, mT + 0.004))
                        .stroke(
                            mark == 1.0 ? LiquidGlassTheme.warmGold.opacity(0.75) : Color.white.opacity(0.26),
                            lineWidth: outerStroke + 2.0
                        )
                        .rotationEffect(.degrees(startDeg))
                }

                // 2. Outer Ring Fill & Clock vs. Burn Comparison (4 Automotive Styles)
                if clusterStyle == "gt_needle" {
                    // EXAMPLE 1: 270° GT Tachometer + Idea 1 Chrono Needle
                    if !isOverBurning {
                        // Base clockwise burn (0 .. uTrim) in Electric Cyan
                        Circle()
                            .trim(from: 0.0, to: uTrim)
                            .stroke(
                                LiquidGlassTheme.electricCyan,
                                style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                            )
                            .rotationEffect(.degrees(startDeg))
                            .shadow(color: LiquidGlassTheme.electricCyan.opacity(0.45), radius: 3)

                        // Unused "FREE BOOST" capacity between Burn (uTrim) and Clock (tTrim) in Emerald Green!
                        if tTrim > uTrim + 0.01 {
                            Circle()
                                .trim(from: uTrim, to: tTrim)
                                .stroke(
                                    LiquidGlassTheme.emeraldGreen.opacity(0.65),
                                    style: StrokeStyle(lineWidth: outerStroke * 0.78, lineCap: .butt)
                                )
                                .rotationEffect(.degrees(startDeg))
                        }
                    } else {
                        // Sustainable portion up to Clock (0 .. tTrim) in Warm Gold
                        Circle()
                            .trim(from: 0.0, to: tTrim)
                            .stroke(
                                LiquidGlassTheme.warmGold,
                                style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                            )
                            .rotationEffect(.degrees(startDeg))

                        // Over-burned portion past the Clock (tTrim .. uTrim) in Coral Red!
                        if uTrim > tTrim + 0.005 {
                            Circle()
                                .trim(from: tTrim, to: uTrim)
                                .stroke(
                                    LiquidGlassTheme.coralRed,
                                    style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                                )
                                .rotationEffect(.degrees(startDeg))
                                .shadow(color: LiquidGlassTheme.coralRed.opacity(0.7), radius: 4)
                        }
                    }

                    // Idea 1 Crisp White Chrono Needle at `tTrim` (% Time Elapsed)
                    Circle()
                        .trim(from: max(0.0, tTrim - 0.013), to: min(arcSpan, tTrim + 0.013))
                        .stroke(
                            Color.white,
                            style: StrokeStyle(lineWidth: outerStroke + 4.0, lineCap: .butt)
                        )
                        .rotationEffect(.degrees(startDeg))
                        .shadow(color: isOverBurning ? LiquidGlassTheme.coralRed : LiquidGlassTheme.emeraldGreen, radius: 3.5)

                } else if clusterStyle == "pace_bead" {
                    // EXAMPLE 2: 270° Pace-Car Cluster + Idea 4 Glowing Bead & Redline Trajectory
                    Circle()
                        .trim(from: 0.0, to: uTrim)
                        .stroke(
                            isOverBurning ? LiquidGlassTheme.coralRed : LiquidGlassTheme.electricCyan,
                            style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                        )
                        .rotationEffect(.degrees(startDeg))
                        .shadow(color: (isOverBurning ? LiquidGlassTheme.coralRed : LiquidGlassTheme.electricCyan).opacity(0.5), radius: 3.5)

                    if !isOverBurning && tTrim > uTrim + 0.012 {
                        // Emerald Green dashed "FREE TRACK TO BURN" leading clockwise to the Pace-Car Bead
                        Circle()
                            .trim(from: uTrim, to: tTrim)
                            .stroke(
                                LiquidGlassTheme.emeraldGreen.opacity(0.85),
                                style: StrokeStyle(lineWidth: outerStroke * 0.50, lineCap: .butt, dash: [2.2, 2.2])
                            )
                            .rotationEffect(.degrees(startDeg))
                    } else if isOverBurning {
                        // Coral Red dashed "PROJECTED HIT EMPTY" trajectory shooting clockwise into 100% Redline!
                        Circle()
                            .trim(from: uTrim, to: arcSpan)
                            .stroke(
                                LiquidGlassTheme.coralRed.opacity(0.65),
                                style: StrokeStyle(lineWidth: outerStroke * 0.45, lineCap: .butt, dash: [2.0, 2.2])
                            )
                            .rotationEffect(.degrees(startDeg))
                    }

                    // Idea 4 Glowing Pace-Car Bead at `tTrim`
                    Circle()
                        .trim(from: max(0.0, tTrim - 0.001), to: min(arcSpan, tTrim + 0.001))
                        .stroke(Color.white, style: StrokeStyle(lineWidth: outerStroke + 3.8, lineCap: .round))
                        .rotationEffect(.degrees(startDeg))
                        .shadow(color: isOverBurning ? LiquidGlassTheme.coralRed : LiquidGlassTheme.emeraldGreen, radius: 4)

                    Circle()
                        .trim(from: max(0.0, tTrim - 0.001), to: min(arcSpan, tTrim + 0.001))
                        .stroke(
                            isOverBurning ? LiquidGlassTheme.coralRed : LiquidGlassTheme.emeraldGreen,
                            style: StrokeStyle(lineWidth: outerStroke + 1.4, lineCap: .round)
                        )
                        .rotationEffect(.degrees(startDeg))

                } else if clusterStyle == "fuel_range" {
                    // EXAMPLE 3: 270° Clockwise Fuel-Reserve Dial (`% LEFT` anchored to 4:30 Reset, burns clockwise from 7:30!)
                    // Remaining fuel sits from `uTrim` (current burn head) clockwise to `arcSpan` (4:30 Reset finish!)
                    if !isOverBurning {
                        // Surplus fuel sitting BEFORE the clock needle (`uTrim .. tTrim`) glows Emerald Green!
                        if tTrim > uTrim + 0.008 {
                            Circle()
                                .trim(from: uTrim, to: tTrim)
                                .stroke(
                                    LiquidGlassTheme.emeraldGreen,
                                    style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                                )
                                .rotationEffect(.degrees(startDeg))
                                .shadow(color: LiquidGlassTheme.emeraldGreen.opacity(0.55), radius: 3.5)
                        }
                        // Fuel matching remaining time (`tTrim .. arcSpan`) in Electric Cyan
                        Circle()
                            .trim(from: tTrim, to: arcSpan)
                            .stroke(
                                LiquidGlassTheme.electricCyan,
                                style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                            )
                            .rotationEffect(.degrees(startDeg))
                    } else {
                        // Range shortfall gap where fuel burned clockwise PAST the clock (`tTrim .. uTrim`) in Coral Red!
                        if uTrim > tTrim + 0.008 {
                            Circle()
                                .trim(from: tTrim, to: uTrim)
                                .stroke(
                                    LiquidGlassTheme.coralRed.opacity(0.85),
                                    style: StrokeStyle(lineWidth: outerStroke * 0.72, lineCap: .butt, dash: [2.2, 2.0])
                                )
                                .rotationEffect(.degrees(startDeg))
                        }
                        // Remaining fuel (`uTrim .. arcSpan`) in Warm Gold / Coral
                        Circle()
                            .trim(from: uTrim, to: arcSpan)
                            .stroke(
                                LiquidGlassTheme.warmGold,
                                style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                            )
                            .rotationEffect(.degrees(startDeg))
                    }

                    // Hybrid Idea 1 + 4 Clock Needle & Bead at `tTrim`
                    Circle()
                        .trim(from: max(0.0, tTrim - 0.012), to: min(arcSpan, tTrim + 0.012))
                        .stroke(Color.white, style: StrokeStyle(lineWidth: outerStroke + 3.6, lineCap: .butt))
                        .rotationEffect(.degrees(startDeg))
                        .shadow(color: isOverBurning ? LiquidGlassTheme.coralRed : LiquidGlassTheme.emeraldGreen, radius: 3)

                } else {
                    // EXAMPLE 4: 360° Daytona Chronograph (12:00 Clockwise + Combined Idea 1 Needle & Idea 4 Bead)
                    Circle()
                        .trim(from: 0.0, to: uTrim)
                        .stroke(
                            isOverBurning ? LiquidGlassTheme.coralRed : LiquidGlassTheme.electricCyan,
                            style: StrokeStyle(lineWidth: outerStroke, lineCap: .round)
                        )
                        .rotationEffect(.degrees(startDeg))
                        .shadow(color: (isOverBurning ? LiquidGlassTheme.coralRed : LiquidGlassTheme.electricCyan).opacity(0.45), radius: 3.5)

                    // Dashed delta bridge between Burn Tip (`uTrim`) and Clock (`tTrim`)
                    let lowT = min(uTrim, tTrim)
                    let highT = max(uTrim, tTrim)
                    if highT > lowT + 0.012 {
                        Circle()
                            .trim(from: lowT, to: highT)
                            .stroke(
                                isOverBurning ? LiquidGlassTheme.coralRed.opacity(0.85) : LiquidGlassTheme.emeraldGreen.opacity(0.80),
                                style: StrokeStyle(lineWidth: outerStroke * 0.48, lineCap: .butt, dash: [2.2, 2.2])
                            )
                            .rotationEffect(.degrees(startDeg))
                    }

                    // Idea 4 Bead on Burn Tip + Idea 1 White Chrono Needle on Clock!
                    Circle()
                        .trim(from: max(0.0, uTrim - 0.001), to: min(arcSpan, uTrim + 0.001))
                        .stroke(Color.white, style: StrokeStyle(lineWidth: outerStroke + 2.4, lineCap: .round))
                        .rotationEffect(.degrees(startDeg))

                    Circle()
                        .trim(from: max(0.0, tTrim - 0.013), to: min(arcSpan, tTrim + 0.013))
                        .stroke(Color.white, style: StrokeStyle(lineWidth: outerStroke + 4.0, lineCap: .butt))
                        .rotationEffect(.degrees(startDeg))
                        .shadow(color: isOverBurning ? LiquidGlassTheme.coralRed : LiquidGlassTheme.emeraldGreen, radius: 3.5)
                }

                // 3. Inner Clockwise RPM Tachometer + Redline Zone + Tell-Tale VU Peak Needle
                Circle()
                    .inset(by: innerInset)
                    .trim(from: 0.0, to: redlineTrimStart)
                    .stroke(Color.white.opacity(0.07), style: StrokeStyle(lineWidth: innerStroke, lineCap: .round))
                    .rotationEffect(.degrees(startDeg))

                // Automotive Redline Band on Inner Tach (1.0x .. 2.0x)
                Circle()
                    .inset(by: innerInset)
                    .trim(from: redlineTrimStart, to: arcSpan)
                    .stroke(LiquidGlassTheme.coralRed.opacity(0.24), style: StrokeStyle(lineWidth: innerStroke, lineCap: .butt))
                    .rotationEffect(.degrees(startDeg))

                // VU Retraction Trail
                if peakRpmTrim > liveRpmTrim + 0.008 {
                    Circle()
                        .inset(by: innerInset)
                        .trim(from: liveRpmTrim, to: peakRpmTrim)
                        .stroke(peakColor.opacity(0.32), style: StrokeStyle(lineWidth: innerStroke * 0.85, lineCap: .butt))
                        .rotationEffect(.degrees(startDeg))
                }

                // Live Clockwise RPM Arc
                Circle()
                    .inset(by: innerInset)
                    .trim(from: 0.0, to: liveRpmTrim)
                    .stroke(pColor, style: StrokeStyle(lineWidth: innerStroke, lineCap: .round))
                    .rotationEffect(.degrees(startDeg))
                    .shadow(color: pColor.opacity(0.55), radius: 2.5)

                // Studio VU / Porsche Tell-Tale Peak RPM Needle
                Circle()
                    .inset(by: innerInset)
                    .trim(from: max(0.0, peakRpmTrim - 0.011), to: min(arcSpan, peakRpmTrim + 0.011))
                    .stroke(Color.white.opacity(0.95), style: StrokeStyle(lineWidth: innerStroke + 2.4, lineCap: .butt))
                    .rotationEffect(.degrees(startDeg))
                    .shadow(color: peakColor.opacity(0.85), radius: 2.5)

                // 4. Center Digital Binnacle Readout
                VStack(spacing: 0.5) {
                    if clusterStyle == "fuel_range" {
                        Text("\(Int(remPct.rounded()))%")
                            .font(LiquidGlassTheme.font(size: size * 0.18))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                    } else {
                        Text("\(Int(usedPct.rounded()))%")
                            .font(LiquidGlassTheme.font(size: size * 0.18))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                    }
                    Text(String(format: "%.1fx", paceRatio))
                        .font(LiquidGlassTheme.font(size: size * 0.105))
                        .foregroundColor(pColor)
                }

                // 270° Open-Bottom `E / F` or `0 / RST` Micro Binnacle Labels
                if is270 {
                    VStack {
                        Spacer()
                        HStack {
                            Text(clusterStyle == "fuel_range" ? "0h" : "0")
                                .font(LiquidGlassTheme.font(size: 5.8))
                                .foregroundColor(LiquidGlassTheme.mutedText)
                            Spacer()
                            Text("RST")
                                .font(LiquidGlassTheme.font(size: 5.8))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                        }
                        .padding(.horizontal, 10)
                    }
                    .frame(width: size, height: size)
                }
            }
            .frame(width: size, height: size)

            Text(title)
                .font(LiquidGlassTheme.font(size: 9.0))
                .foregroundColor(LiquidGlassTheme.primaryText)
                .lineLimit(1)

            Text(subtitle)
                .font(LiquidGlassTheme.font(size: 7.5))
                .foregroundColor(LiquidGlassTheme.secondaryText)
                .lineLimit(1)
        }
    }
}

/// Vertical HUD Tower for the 4 Clockwise Automotive Cluster Examples
/// - Top Card (5H): 35% Burned (65% Left) vs. 80% Clock Elapsed (59m left) -> "BOOST: +45% FREE!" (Spin up tasks!)
/// - Bottom Card (WEEKLY / HOT): 58% Burned (42% Left) vs. 46% Clock Elapsed (3d 19h left) at 1.6x RPM -> "HOT: USE FLASH!" (Will run out early!)
struct VerticalAutomotiveIdeaHUD: View {
    let clusterStyle: String
    let livePayload: TelemetryPayload

    var body: some View {
        let cl = livePayload.cloudLedger
        let web = livePayload.geminiUsage.geminiWebGauge
        let used5h = web.fiveHourUsedPct ?? max(0.0, 100.0 - web.fiveHourRemainingPct)
        let rem5h = web.fiveHourRemainingPct
        let used7d = web.weeklyUsedPct ?? max(0.0, 100.0 - web.weeklyRemainingPct)
        let rem7d = web.weeklyRemainingPct
        let isFuelMode = (clusterStyle == "fuel_range")

        VStack(spacing: 8) {
            // Top Bar
            HStack {
                HStack(spacing: 5) {
                    Circle()
                        .fill(LiquidGlassTheme.emeraldGreen)
                        .frame(width: 7, height: 7)
                        .shadow(color: LiquidGlassTheme.emeraldGreen, radius: 4)
                    Text("GEMINI GT HUD")
                        .font(LiquidGlassTheme.font(size: 9))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                }
                Spacer()
                HStack(spacing: 5) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(LiquidGlassTheme.electricCyan)
                        .padding(4)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                    Image(systemName: "rectangle.split.2x1")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(LiquidGlassTheme.warmGold)
                        .padding(4)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                    Image(systemName: "xmark")
                        .font(.system(size: 8.0, weight: .bold))
                        .foregroundColor(LiquidGlassTheme.secondaryText)
                        .padding(4)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                }
            }

            // CARD 1: Under-Utilizing ("SEND IT / SPIN UP TASKS!" — 35% Burned vs. 80% Clock Elapsed, 59m to Reset)
            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.emeraldGreen, tintOpacity: 0.14, paddingAmount: 8) {
                HStack(spacing: 10) {
                    AutomotiveClusterGauge(
                        title: "5H LIMIT",
                        subtitle: "RST IN 59m",
                        usedPct: 35.0,
                        timeElapsedPct: 80.3, // 80.3% of 5h elapsed (59m left!)
                        paceRatio: 0.25,
                        peakPaceRatio: 0.62,
                        willExhaust: false,
                        clusterStyle: clusterStyle,
                        size: 62
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text(isFuelMode ? "65% IN TANK" : "35% BURNED")
                            .font(LiquidGlassTheme.font(size: 10.0))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Text("SEND IT! +45% FREE")
                            .font(LiquidGlassTheme.font(size: 7.4))
                            .foregroundColor(LiquidGlassTheme.emeraldGreen)
                            .lineLimit(1)
                        Text("65% LEFT · 80% CLK")
                            .font(LiquidGlassTheme.font(size: 7.1))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Text("RESET IN 59m")
                            .font(LiquidGlassTheme.font(size: 7.2))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                    }
                    Spacer(minLength: 0)
                }
            }

            // CARD 2: Over-Burning ("COOL DOWN / SWITCH TO FLASH!" — 58% Burned vs. 46% Clock Elapsed, 1.6x Redline RPM)
            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.coralRed, tintOpacity: 0.17, paddingAmount: 8) {
                HStack(spacing: 10) {
                    AutomotiveClusterGauge(
                        title: "WEEKLY",
                        subtitle: "RST 3d 19h",
                        usedPct: 58.0,
                        timeElapsedPct: 45.8, // 45.8% of 7d elapsed, already burned 58% at 1.6x!
                        paceRatio: 1.60,
                        peakPaceRatio: 1.82,
                        willExhaust: true,
                        clusterStyle: clusterStyle,
                        size: 62
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text(isFuelMode ? "42% IN TANK" : "58% BURNED")
                            .font(LiquidGlassTheme.font(size: 10.0))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Text("HOT! USE FLASH")
                            .font(LiquidGlassTheme.font(size: 7.5))
                            .foregroundColor(LiquidGlassTheme.coralRed)
                            .lineLimit(1)
                        Text("EMPTY 1d 14h EARLY")
                            .font(LiquidGlassTheme.font(size: 7.0))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                            .lineLimit(1)
                        Text("RESET: 3d 19h")
                            .font(LiquidGlassTheme.font(size: 7.2))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                    }
                    Spacer(minLength: 0)
                }
            }

            // CARD 3: Cloud / AI Studio Credits Card
            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.warmGold, tintOpacity: 0.15, paddingAmount: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("CLOUD / AI STUDIO")
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Spacer()
                        Text("LIVE")
                            .font(LiquidGlassTheme.font(size: 6.8))
                            .foregroundColor(LiquidGlassTheme.emeraldGreen)
                    }
                    Text(String(format: "$%.2f", cl.totalLiveRemainingUsd))
                        .font(LiquidGlassTheme.font(size: 15.5))
                        .foregroundColor(LiquidGlassTheme.warmGold)
                    HStack {
                        Text(String(format: "GDP: $%.2f", cl.gdpMonthlyRemainingUsd))
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Spacer()
                        Text(String(format: "TRIAL: $%.0f", cl.freeTrialRemainingUsd))
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                    }
                }
            }

            // CARD 4: Gemini Chat Card
            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.electricBlue, tintOpacity: 0.16, paddingAmount: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("GEMINI CHAT")
                            .font(LiquidGlassTheme.font(size: 7.6))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                        Spacer()
                        Text("\(Int(used5h.rounded()))%U · \(Int(rem5h.rounded()))%L")
                            .font(LiquidGlassTheme.font(size: 7.0))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                    }
                    LiquidProgressBar(progress: max(0.04, used5h / 100.0), accentColor: LiquidGlassTheme.usageBarColor(usedPct: used5h), height: 5.0)
                    HStack {
                        Text("WK: \(Int(used7d.rounded()))%U · \(Int(rem7d.rounded()))%L")
                            .font(LiquidGlassTheme.font(size: 6.8))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Spacer()
                        Text("RESETS 2h")
                            .font(LiquidGlassTheme.font(size: 6.8))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                    }
                }
            }
        }
        .padding(11)
        .frame(width: 214)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LiquidGlassTheme.obsidianBase.opacity(0.92))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.32),
                            LiquidGlassTheme.warmGold.opacity(0.24),
                            Color.white.opacity(0.08),
                            LiquidGlassTheme.electricCyan.opacity(0.22)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.2
                )
        )
    }
}

struct SingleAutomotiveIdeaSheet: View {
    let badge: String
    let title: String
    let subtitle: String
    let clusterStyle: String
    let livePayload: TelemetryPayload

    var body: some View {
        ZStack {
            LiquidGlassTheme.obsidianBase
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.warmGold.opacity(0.16), .clear],
                        center: .topLeading,
                        startRadius: 15,
                        endRadius: 340
                    )
                )
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.electricCyan.opacity(0.15), .clear],
                        center: .bottomTrailing,
                        startRadius: 15,
                        endRadius: 340
                    )
                )

            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(badge)
                        .font(LiquidGlassTheme.font(size: 8.5))
                        .foregroundColor(LiquidGlassTheme.warmGold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(LiquidGlassTheme.warmGold.opacity(0.15)))
                    Text(title)
                        .font(LiquidGlassTheme.font(size: 12.0))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Text(subtitle)
                        .font(LiquidGlassTheme.font(size: 7.6))
                        .foregroundColor(LiquidGlassTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(width: 232, alignment: .leading)

                VerticalAutomotiveIdeaHUD(clusterStyle: clusterStyle, livePayload: livePayload)
            }
            .padding(20)
        }
        .frame(width: 274, height: 564)
    }
}

struct AutomotiveIdeasOverviewSheet: View {
    let livePayload: TelemetryPayload

    var body: some View {
        ZStack {
            LiquidGlassTheme.obsidianBase
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.warmGold.opacity(0.16), .clear],
                        center: .topLeading,
                        startRadius: 20,
                        endRadius: 640
                    )
                )
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.electricCyan.opacity(0.14), .clear],
                        center: .bottomTrailing,
                        startRadius: 20,
                        endRadius: 640
                    )
                )

            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("4 CLOCKWISE AUTOMOTIVE GAUGE CONCEPTS (COMBINING IDEAS 1 & 4)")
                            .font(LiquidGlassTheme.font(size: 15))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                        Text("TOP CARD (5H): CLOCK AT 80% (59m TO RST), BURN ONLY 35% = GREEN 'SEND IT! +45% FREE'  ·  BOTTOM CARD: BURN (58%) PASSED CLOCK (46%) AT 1.6x REDLINE = RED 'HOT! USE FLASH'")
                            .font(LiquidGlassTheme.font(size: 8.0))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                    }
                    Spacer()
                }

                HStack(alignment: .top, spacing: 16) {
                    autoCol(
                        badge: "EXAMPLE 1 (IDEA 1)",
                        title: "270° GT TACH + NEEDLE",
                        desc: "270° car cluster (7:30 -> 4:30 RST). Both Burn & White Clock Needle race clockwise: Green gap ahead = free boost; Red overtake = cool down.",
                        style: "gt_needle"
                    )
                    autoCol(
                        badge: "EXAMPLE 2 (IDEA 4)",
                        title: "270° PACE-CAR BEAD",
                        desc: "270° car cluster + Glowing Pace-Car Bead. Green dashes pull you to use remaining quota; Red dashes shoot to 100% Redline when over-burning.",
                        style: "pace_bead"
                    )
                    autoCol(
                        badge: "EXAMPLE 3 (FUEL)",
                        title: "270° FUEL-RANGE DIAL",
                        desc: "Shows '% IN TANK' anchored to 4:30 RST while burning clockwise from 7:30. Green = bonus fuel before clock needle; Red dashes = range shortfall.",
                        style: "fuel_range"
                    )
                    autoCol(
                        badge: "EXAMPLE 4 (1+4)",
                        title: "360° DAYTONA CHRONO",
                        desc: "Full 360° clockwise stopwatch from 12:00. Combines Idea 1 White Clock Needle + Idea 4 Bead & Dashed Delta + inner clockwise RPM redline.",
                        style: "daytona_360"
                    )
                }
            }
            .padding(24)
        }
        .frame(width: 970, height: 608)
    }

    @ViewBuilder
    private func autoCol(badge: String, title: String, desc: String, style: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(badge)
                    .font(LiquidGlassTheme.font(size: 7.8))
                    .foregroundColor(LiquidGlassTheme.warmGold)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(Capsule().fill(LiquidGlassTheme.warmGold.opacity(0.15)))
                Text(title)
                    .font(LiquidGlassTheme.font(size: 10.5))
                    .foregroundColor(LiquidGlassTheme.primaryText)
                Text(desc)
                    .font(LiquidGlassTheme.font(size: 7.2))
                    .foregroundColor(LiquidGlassTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(height: 40, alignment: .topLeading)
            }
            .frame(width: 214, alignment: .leading)

            VerticalAutomotiveIdeaHUD(clusterStyle: style, livePayload: livePayload)
        }
    }
}

// MARK: - 360° Clockwise Outer Time/Burn Ring + 270° Inner RPM Tachometer Preview Sheets
// (`Hybrid360Outer270TachGauge` is promoted to `LiquidGlassTheme.swift` for live HUD & Popover use)

struct VerticalHybrid360x270HUD: View {
    let hybridStyle: String
    let livePayload: TelemetryPayload

    var body: some View {
        let cl = livePayload.cloudLedger
        let web = livePayload.geminiUsage.geminiWebGauge
        let used5h = web.fiveHourUsedPct ?? max(0.0, 100.0 - web.fiveHourRemainingPct)
        let rem5h = web.fiveHourRemainingPct
        let used7d = web.weeklyUsedPct ?? max(0.0, 100.0 - web.weeklyRemainingPct)
        let rem7d = web.weeklyRemainingPct
        let isTankMode = (hybridStyle == "tank_countdown")

        VStack(spacing: 8) {
            // Top Bar
            HStack {
                HStack(spacing: 5) {
                    Circle()
                        .fill(LiquidGlassTheme.emeraldGreen)
                        .frame(width: 7, height: 7)
                        .shadow(color: LiquidGlassTheme.emeraldGreen, radius: 4)
                    Text("GEMINI TELEMETRY")
                        .font(LiquidGlassTheme.font(size: 8.2))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                        .lineLimit(1)
                }
                Spacer()
                HStack(spacing: 5) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(LiquidGlassTheme.electricCyan)
                        .padding(4)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                    Image(systemName: "rectangle.split.2x1")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(LiquidGlassTheme.warmGold)
                        .padding(4)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                    Image(systemName: "xmark")
                        .font(.system(size: 8.0, weight: .bold))
                        .foregroundColor(LiquidGlassTheme.secondaryText)
                        .padding(4)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                }
            }

            // CARD 1: Low 270° RPM (0.2x) + Outer 360° Clock at 80% (59m left), Burn only 35% -> SEND IT!
            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.emeraldGreen, tintOpacity: 0.14, paddingAmount: 8) {
                HStack(spacing: 10) {
                    Hybrid360Outer270TachGauge(
                        title: "5H LIMIT",
                        subtitle: "RST IN 59m",
                        usedPct: 35.0,
                        timeElapsedPct: 80.3,
                        paceRatio: 0.25,
                        peakPaceRatio: 0.65,
                        willExhaust: false,
                        hybridStyle: hybridStyle,
                        size: 64
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text(isTankMode ? "65% LEFT" : "35% BURNED")
                            .font(LiquidGlassTheme.font(size: 10.0))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Text("SEND IT! +45% FREE")
                            .font(LiquidGlassTheme.font(size: 7.4))
                            .foregroundColor(LiquidGlassTheme.emeraldGreen)
                            .lineLimit(1)
                        Text("0.2x RPM · +0.8%/HR")
                            .font(LiquidGlassTheme.font(size: 7.0))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Text("80% CLK · RST 59m")
                            .font(LiquidGlassTheme.font(size: 7.1))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                    }
                    Spacer(minLength: 0)
                }
            }

            // CARD 2: Hot 270° Redline RPM (1.6x) pushing Outer 360° Burn (58%) past Clock (46%) -> COOL DOWN / USE FLASH!
            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.coralRed, tintOpacity: 0.17, paddingAmount: 8) {
                HStack(spacing: 10) {
                    Hybrid360Outer270TachGauge(
                        title: "WEEKLY",
                        subtitle: "RST 3d 19h",
                        usedPct: 58.0,
                        timeElapsedPct: 45.8,
                        paceRatio: 1.60,
                        peakPaceRatio: 1.85,
                        willExhaust: true,
                        hybridStyle: hybridStyle,
                        size: 64
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text(isTankMode ? "42% LEFT" : "58% BURNED")
                            .font(LiquidGlassTheme.font(size: 10.0))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Text("HOT! USE FLASH")
                            .font(LiquidGlassTheme.font(size: 7.5))
                            .foregroundColor(LiquidGlassTheme.coralRed)
                            .lineLimit(1)
                        Text("1.6x RPM · +22%/DAY")
                            .font(LiquidGlassTheme.font(size: 7.0))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                            .lineLimit(1)
                        Text("EMPTY @ 84% CLK")
                            .font(LiquidGlassTheme.font(size: 7.1))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                    }
                    Spacer(minLength: 0)
                }
            }

            // CARD 3: Cloud / AI Studio Credits Card
            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.warmGold, tintOpacity: 0.15, paddingAmount: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("CLOUD / AI STUDIO")
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Spacer()
                        Text("LIVE")
                            .font(LiquidGlassTheme.font(size: 6.8))
                            .foregroundColor(LiquidGlassTheme.emeraldGreen)
                    }
                    Text(String(format: "$%.2f", cl.totalLiveRemainingUsd))
                        .font(LiquidGlassTheme.font(size: 15.5))
                        .foregroundColor(LiquidGlassTheme.warmGold)
                    HStack {
                        Text(String(format: "GDP: $%.2f", cl.gdpMonthlyRemainingUsd))
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Spacer()
                        Text(String(format: "TRIAL: $%.0f", cl.freeTrialRemainingUsd))
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                    }
                }
            }

            // CARD 4: Gemini Chat Card
            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.electricBlue, tintOpacity: 0.16, paddingAmount: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("GEMINI CHAT")
                            .font(LiquidGlassTheme.font(size: 7.6))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                        Spacer()
                        Text("\(Int(used5h.rounded()))%U · \(Int(rem5h.rounded()))%L")
                            .font(LiquidGlassTheme.font(size: 7.0))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                    }
                    LiquidProgressBar(progress: max(0.04, used5h / 100.0), accentColor: LiquidGlassTheme.usageBarColor(usedPct: used5h), height: 5.0)
                    HStack {
                        Text("WK: \(Int(used7d.rounded()))%U · \(Int(rem7d.rounded()))%L")
                            .font(LiquidGlassTheme.font(size: 6.8))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Spacer()
                        Text("RESETS 2h")
                            .font(LiquidGlassTheme.font(size: 6.8))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                    }
                }
            }
        }
        .padding(11)
        .frame(width: 216)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LiquidGlassTheme.obsidianBase.opacity(0.92))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.32),
                            LiquidGlassTheme.electricCyan.opacity(0.24),
                            Color.white.opacity(0.08),
                            LiquidGlassTheme.warmGold.opacity(0.22)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.2
                )
        )
    }
}

struct SingleHybrid360x270Sheet: View {
    let badge: String
    let title: String
    let subtitle: String
    let hybridStyle: String
    let livePayload: TelemetryPayload

    var body: some View {
        ZStack {
            LiquidGlassTheme.obsidianBase
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.electricCyan.opacity(0.16), .clear],
                        center: .topLeading,
                        startRadius: 15,
                        endRadius: 340
                    )
                )
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.warmGold.opacity(0.15), .clear],
                        center: .bottomTrailing,
                        startRadius: 15,
                        endRadius: 340
                    )
                )

            VStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(badge)
                        .font(LiquidGlassTheme.font(size: 8.2))
                        .foregroundColor(LiquidGlassTheme.electricCyan)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(LiquidGlassTheme.electricCyan.opacity(0.15)))
                    Text(title)
                        .font(LiquidGlassTheme.font(size: 11.5))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Text(subtitle)
                        .font(LiquidGlassTheme.font(size: 7.5))
                        .foregroundColor(LiquidGlassTheme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(width: 234, alignment: .leading)

                VerticalHybrid360x270HUD(hybridStyle: hybridStyle, livePayload: livePayload)
            }
            .padding(20)
        }
        .frame(width: 276, height: 572)
    }
}

struct Hybrid360x270OverviewSheet: View {
    let livePayload: TelemetryPayload

    var body: some View {
        ZStack {
            LiquidGlassTheme.obsidianBase
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.electricCyan.opacity(0.16), .clear],
                        center: .topLeading,
                        startRadius: 20,
                        endRadius: 650
                    )
                )
                .overlay(
                    RadialGradient(
                        colors: [LiquidGlassTheme.warmGold.opacity(0.14), .clear],
                        center: .bottomTrailing,
                        startRadius: 20,
                        endRadius: 650
                    )
                )

            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("12:00 CLOCKWISE 360° CYCLE RING  ×  270° INNER RPM TACH (4 EXAMPLES)")
                        .font(LiquidGlassTheme.font(size: 15))
                        .foregroundColor(LiquidGlassTheme.warmGold)
                    Text("GOLD 12:00 GATE = CYCLE START & RESET FINISH (ROTATES CLOCKWISE ▸)  ·  INNER 270° (7:30 -> 4:30) = LIVE AI 'RPM' + REDLINE + VU PEAK")
                        .font(LiquidGlassTheme.font(size: 8.0))
                        .foregroundColor(LiquidGlassTheme.secondaryText)
                }

                HStack(alignment: .top, spacing: 16) {
                    hybridCol(
                        badge: "EXAMPLE 1 · 12:00 ▸ ZONE",
                        title: "NEEDLE + BOOST BAND",
                        desc: "Cycle departs 12:00 Gate clockwise: solid Green free-boost up to White Clock Needle (or Red overburn past it) + 270° GT tach.",
                        style: "chrono_zone"
                    )
                    hybridCol(
                        badge: "EXAMPLE 2 · 12:00 ▸ VECTOR",
                        title: "SHIFT TACH + PUSH ARC",
                        desc: "Cycle departs 12:00 Gate clockwise: 270° Shift-Light RPM drives a clockwise Push Vector ahead of burn toward the Clock Bead.",
                        style: "pace_vector"
                    )
                    hybridCol(
                        badge: "EXAMPLE 3 · 12:00 ▸ % LEFT",
                        title: "DUAL RIM + TICK TACH",
                        desc: "Both outer Timer Rim & Quota Ring sweep clockwise from 12:00 Gate while center keeps '% LEFT' + 270° hashed-redline tach.",
                        style: "tank_countdown"
                    )
                    hybridCol(
                        badge: "EXAMPLE 4 · 12:00 ▸ 1+4",
                        title: "NEEDLE + BEAD + EMPTY",
                        desc: "Cycle departs 12:00 Gate clockwise: Clock Needle + Burn Bead + Amber 'EMPTY @ 84%' stop-bar before 12:00 Reset.",
                        style: "daytona_coupled"
                    )
                }
            }
            .padding(24)
        }
        .frame(width: 978, height: 616)
    }

    @ViewBuilder
    private func hybridCol(badge: String, title: String, desc: String, style: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(badge)
                    .font(LiquidGlassTheme.font(size: 7.6))
                    .foregroundColor(LiquidGlassTheme.electricCyan)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(Capsule().fill(LiquidGlassTheme.electricCyan.opacity(0.15)))
                Text(title)
                    .font(LiquidGlassTheme.font(size: 10.3))
                    .foregroundColor(LiquidGlassTheme.primaryText)
                Text(desc)
                    .font(LiquidGlassTheme.font(size: 7.1))
                    .foregroundColor(LiquidGlassTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(height: 42, alignment: .topLeading)
            }
            .frame(width: 216, alignment: .leading)

            VerticalHybrid360x270HUD(hybridStyle: style, livePayload: livePayload)
        }
    }
}
