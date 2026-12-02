import SwiftUI

struct FloatingHUDView: View {
    @ObservedObject var viewModel: TelemetryViewModel
    var isSnapshotRender: Bool = false

    var body: some View {
        ZStack {
            if !isSnapshotRender {
                VisualEffectBlur(material: .hudWindow, blendingMode: .behindWindow)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }

            if let p = viewModel.payload {
                switch viewModel.hudLayoutMode {
                case .compact:
                    compactPillContent(p)
                case .vertical:
                    verticalTowerContent(p)
                case .horizontal:
                    expandedHorizontalContent(p)
                }
            } else {
                HStack(spacing: 10) {
                    ProgressView()
                        .controlSize(.small)
                    Text("SYNCING TELEMETRY...")
                        .font(LiquidGlassTheme.font(size: 10))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                }
                .padding(16)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LiquidGlassTheme.obsidianBase.opacity(0.74))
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
        .shadow(color: Color.black.opacity(0.55), radius: 16, x: 0, y: 8)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.18)) {
                viewModel.isHoveringHUD = hovering
            }
        }
    }

    // MARK: - 1. Compact Horizontal Pill
    @ViewBuilder
    private func compactPillContent(_ p: TelemetryPayload) -> some View {
        let g5 = p.geminiUsage.fiveHourGauge
        let g7 = p.geminiUsage.weeklyGauge
        let web = p.geminiUsage.geminiWebGauge
        let cl = p.cloudLedger
        let p5Col = LiquidGlassTheme.paceColor(paceRatio: g5.paceRatio ?? 0.0, willExhaust: g5.willExhaustBeforeReset ?? false)
        let chatUsed5h = Int((web.fiveHourUsedPct ?? (100.0 - web.fiveHourRemainingPct)).rounded())

        HStack(spacing: 10) {
            if viewModel.isAntigravityExpanded {
                HStack(spacing: 5) {
                    Circle()
                        .fill(p5Col)
                        .frame(width: 7, height: 7)
                        .shadow(color: p5Col, radius: 4)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("GEM: \(Int(g5.remainingPct.rounded()))%")
                            .font(LiquidGlassTheme.font(size: 9.5))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Text(String(format: "WK %d%% · %.1fx", Int(g7.remainingPct.rounded()), g5.paceRatio ?? 0.0))
                            .font(LiquidGlassTheme.font(size: 7))
                            .foregroundColor(p5Col)
                    }
                }
                Divider().frame(height: 22).background(Color.white.opacity(0.15))
            }

            if viewModel.isGeminiChatExpanded {
                let chatMaxUsed = max(Double(chatUsed5h), web.weeklyUsedPct ?? 0.0)
                let chatDotCol = LiquidGlassTheme.usageBarColor(usedPct: chatMaxUsed, healthyColor: LiquidGlassTheme.electricBlue)
                HStack(spacing: 5) {
                    Circle()
                        .fill(chatDotCol)
                        .frame(width: 7, height: 7)
                        .shadow(color: chatDotCol, radius: 4)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("CHAT: \(chatUsed5h)%U")
                            .font(LiquidGlassTheme.font(size: 9.5))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Text("WK \(Int((web.weeklyUsedPct ?? 0).rounded()))%U · \(Int(web.fiveHourRemainingPct.rounded()))%L")
                            .font(LiquidGlassTheme.font(size: 7))
                            .foregroundColor(chatMaxUsed >= 50.0 ? chatDotCol : LiquidGlassTheme.electricCyan)
                    }
                }
                Divider().frame(height: 22).background(Color.white.opacity(0.15))
            }

            if viewModel.isClaudeExpanded, let cu = p.claudeUsage {
                let c5 = cu.fiveHourGauge
                let c7 = cu.weeklyGauge
                let c5Col = LiquidGlassTheme.paceColor(paceRatio: c5.paceRatio ?? 0.0, willExhaust: c5.willExhaustBeforeReset ?? false)
                HStack(spacing: 5) {
                    Circle()
                        .fill(c5Col)
                        .frame(width: 7, height: 7)
                        .shadow(color: c5Col, radius: 4)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("CLD: \(Int(c5.remainingPct.rounded()))%")
                            .font(LiquidGlassTheme.font(size: 9.5))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Text(String(format: "WK %d%% · %.1fx", Int(c7.remainingPct.rounded()), c5.paceRatio ?? 0.0))
                            .font(LiquidGlassTheme.font(size: 7))
                            .foregroundColor(c5Col)
                    }
                }
                Divider().frame(height: 22).background(Color.white.opacity(0.15))
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(String(format: "AI $%.2f", cl.aiStudioAvailableUsd))
                    .font(LiquidGlassTheme.font(size: 8.8))
                    .foregroundColor(LiquidGlassTheme.warmGold)
                Text(String(format: "CLD $%.0f", cl.freeTrialRemainingUsd))
                    .font(LiquidGlassTheme.font(size: 7.5))
                    .foregroundColor(LiquidGlassTheme.electricCyan)
            }

            Button(action: {
                viewModel.cycleLayoutMode()
            }) {
                Image(systemName: "rectangle.split.1x2")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(LiquidGlassTheme.electricCyan)
                    .padding(5)
                    .background(Circle().fill(Color.white.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .help("Switch Layout (Horizontal / Vertical / Pill)")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
    }

    // MARK: - 2. Vertical Tower Mode (Gemini Dials + AI Studio Ledger + Gemini Chat + Claude Dials Below)
    @ViewBuilder
    private func verticalTowerContent(_ p: TelemetryPayload) -> some View {
        let g5 = p.geminiUsage.fiveHourGauge
        let g7 = p.geminiUsage.weeklyGauge
        let web = p.geminiUsage.geminiWebGauge
        let cl = p.cloudLedger

        VStack(spacing: 8) {
            // Top Bar
            HStack {
                HStack(spacing: 5) {
                    Circle()
                        .fill(LiquidGlassTheme.emeraldGreen)
                        .frame(width: 7, height: 7)
                        .shadow(color: LiquidGlassTheme.emeraldGreen, radius: 4)
                    Text(viewModel.isClaudeExpanded ? "AGENT HUD" : "GEMINI HUD")
                        .font(LiquidGlassTheme.font(size: 9))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                }
                Spacer()
                hudControlButtons
            }

            // SECTION 1: Gemini / Antigravity Dials (Toggled in Settings)
            if viewModel.isAntigravityExpanded {
                verticalQuotaDialPairCards(
                    g5: g5,
                    g7: g7,
                    title5h: "5H LIMIT",
                    title7d: "WEEKLY",
                    safeTint5h: LiquidGlassTheme.electricCyan,
                    safeTint7d: LiquidGlassTheme.electricBlue,
                    resetLabelColor: LiquidGlassTheme.electricCyan
                )
            }

            // SECTION 2: Separated AI Studio & Cloud Credit Ledgers (Middle Anchor, Same Compact Box)
            LiquidGlassCard(cornerRadius: 14, tintColor: LiquidGlassTheme.warmGold, tintOpacity: 0.14, paddingAmount: 8) {
                VStack(alignment: .leading, spacing: 4.5) {
                    HStack {
                        Text("CREDIT LEDGER")
                            .font(LiquidGlassTheme.font(size: 7.4))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Spacer()
                        Text("LIVE")
                            .font(LiquidGlassTheme.font(size: 6.8))
                            .foregroundColor(LiquidGlassTheme.emeraldGreen)
                    }

                    HStack(alignment: .firstTextBaseline) {
                        Text("AI STUDIO")
                            .font(LiquidGlassTheme.font(size: 8.2))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(String(format: "$%.2f", cl.aiStudioAvailableUsd))
                            .font(LiquidGlassTheme.font(size: 13.5))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }

                    Rectangle()
                        .fill(Color.white.opacity(0.10))
                        .frame(height: 1)

                    HStack(alignment: .firstTextBaseline) {
                        Text("CLOUD")
                            .font(LiquidGlassTheme.font(size: 8.2))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(String(format: "$%.2f", cl.freeTrialRemainingUsd))
                            .font(LiquidGlassTheme.font(size: 13.5))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                }
            }

            // SECTION 3 (Below AI Studio Ledger): Gemini Chat Usage Box (Toggled in Settings)
            if viewModel.isGeminiChatExpanded {
                geminiChatVerticalCard(web)
            }

            // SECTION 4 (Below Gemini Chat Usage Box): Claude 5H & Weekly Dials (Toggled in Settings)
            if viewModel.isClaudeExpanded, let cu = p.claudeUsage {
                if cu.authExpired == true {
                    Button(action: { viewModel.openClaudeCliSignIn() }) {
                        HStack(spacing: 5) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                            Text("CLAUDE OAUTH EXPIRED · RE-AUTH ↗")
                                .font(LiquidGlassTheme.font(size: 7.2))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(LiquidGlassTheme.warmGold.opacity(0.14))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .stroke(LiquidGlassTheme.warmGold.opacity(0.45), lineWidth: 0.8)
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
                verticalQuotaDialPairCards(
                    g5: cu.fiveHourGauge,
                    g7: cu.weeklyGauge,
                    title5h: "CLAUDE 5H",
                    title7d: "CLAUDE WK",
                    safeTint5h: LiquidGlassTheme.claudeTerracotta,
                    safeTint7d: LiquidGlassTheme.claudeTerracotta,
                    resetLabelColor: LiquidGlassTheme.claudeTerracotta
                )
            }
        }
        .padding(11)
        .frame(width: 214)
    }

    // MARK: - Shared Vertical 5H + Weekly Dial Pair Builder (Identical Classic & 360°/270° Tach Styles)
    @ViewBuilder
    private func verticalQuotaDialPairCards(
        g5: FiveHourGauge,
        g7: WeeklyGauge,
        title5h: String,
        title7d: String,
        safeTint5h: Color,
        safeTint7d: Color,
        resetLabelColor: Color
    ) -> some View {
        let styleRaw = viewModel.paceVisualStyle.rawValue
        let clusterMode = viewModel.gaugeClusterMode
        let p5Col = LiquidGlassTheme.paceColor(paceRatio: g5.paceRatio ?? 0.0, willExhaust: g5.willExhaustBeforeReset ?? false)
        let p7Col = LiquidGlassTheme.paceColor(paceRatio: g7.paceRatio ?? 0.0, willExhaust: g7.willExhaustBeforeReset ?? false)
        let elapsed5h = TelemetryViewModel.computeTimeElapsedPct(
            resetSeconds: g5.fullWindowResetSeconds,
            windowDurationSeconds: 18_000,
            usedPct: g5.usedPct
        )
        let elapsed7d = TelemetryViewModel.computeTimeElapsedPct(
            resetSeconds: g7.resetSeconds ?? 0,
            windowDurationSeconds: 604_800,
            usedPct: g7.usedPct
        )

        // 5-Hour Limit Card (Classic vs. 12:00 ▸ 360°/270° Automotive Tach Styles 1–4)
        LiquidGlassCard(cornerRadius: 14, tintColor: (g5.willExhaustBeforeReset == true) ? LiquidGlassTheme.coralRed : safeTint5h, tintOpacity: 0.14, paddingAmount: 8) {
            if clusterMode == .classic {
                HStack(spacing: 10) {
                    CircularQuotaGauge(
                        title: title5h,
                        subtitle: "RESETS \(TelemetryViewModel.formatDuration(g5.fullWindowResetSeconds))",
                        remainingPct: g5.remainingPct,
                        usedTurns: g5.usedTurns,
                        budgetTurns: g5.budgetTurns,
                        accentColor: LiquidGlassTheme.gaugeColor(remainingPct: g5.remainingPct),
                        paceStyle: styleRaw,
                        paceRatio: g5.paceRatio ?? 0.0,
                        peakPaceRatio: g5.peakPaceRatio ?? g5.paceRatio ?? 0.0,
                        projectedRemAtResetPct: g5.projectedRemAtResetPct ?? g5.remainingPct,
                        willExhaust: g5.willExhaustBeforeReset ?? false,
                        size: 60
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(Int(g5.remainingPct.rounded()))% LEFT")
                            .font(LiquidGlassTheme.font(size: 10.5))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Text(TelemetryViewModel.formatETA(etaSeconds: g5.etaExhaustionSeconds, willExhaust: g5.willExhaustBeforeReset, resetSeconds: g5.fullWindowResetSeconds))
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(p5Col)
                            .lineLimit(1)
                        Text(String(format: "BURN: %.1f%%/HR", g5.burnPctPerHour ?? 0.0))
                            .font(LiquidGlassTheme.font(size: 7.3))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Text("RESET: \(TelemetryViewModel.formatDuration(g5.fullWindowResetSeconds))")
                            .font(LiquidGlassTheme.font(size: 7.3))
                            .foregroundColor(resetLabelColor)
                    }
                    Spacer(minLength: 0)
                }
            } else {
                let callout5 = TelemetryViewModel.formatTachCallout(
                    usedPct: g5.usedPct,
                    timeElapsedPct: elapsed5h,
                    paceRatio: g5.paceRatio ?? 0.0,
                    willExhaust: g5.willExhaustBeforeReset ?? false,
                    resetSeconds: g5.fullWindowResetSeconds
                )
                let rst5 = TelemetryViewModel.formatDuration(g5.fullWindowResetSeconds)
                HStack(spacing: 10) {
                    Hybrid360Outer270TachGauge(
                        title: title5h,
                        subtitle: "RST \(rst5)",
                        usedPct: g5.usedPct,
                        timeElapsedPct: elapsed5h,
                        paceRatio: g5.paceRatio ?? 0.0,
                        peakPaceRatio: g5.peakPaceRatio ?? g5.paceRatio ?? 0.0,
                        willExhaust: g5.willExhaustBeforeReset ?? false,
                        hybridStyle: clusterMode.rawValue,
                        size: 60
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text(clusterMode == .dualRimLeft ? "\(Int(g5.remainingPct.rounded()))% LEFT" : "\(Int(g5.usedPct.rounded()))% BURNED")
                            .font(LiquidGlassTheme.font(size: 10.0))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text(callout5.text)
                            .font(LiquidGlassTheme.font(size: 7.4))
                            .foregroundColor(callout5.color)
                            .lineLimit(1)
                        Text(String(format: "%.1fx RPM · %.1f%%/HR", g5.paceRatio ?? 0.0, g5.burnPctPerHour ?? 0.0))
                            .font(LiquidGlassTheme.font(size: 7.0))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                            .lineLimit(1)
                        if g5.willExhaustBeforeReset == true {
                            let emptyClk = min(100, Int((elapsed5h + (g5.remainingPct / max(0.25, g5.paceRatio ?? 1.0))).rounded()))
                            Text("EMPTY @ \(emptyClk)% · \(rst5)")
                                .font(LiquidGlassTheme.font(size: 7.0))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                                .lineLimit(1)
                        } else {
                            Text("\(Int(elapsed5h.rounded()))% CLK · RST \(rst5)")
                                .font(LiquidGlassTheme.font(size: 7.1))
                                .foregroundColor(resetLabelColor)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }

        // Weekly Limit Card (Classic vs. 12:00 ▸ 360°/270° Automotive Tach Styles 1–4)
        LiquidGlassCard(cornerRadius: 14, tintColor: (g7.willExhaustBeforeReset == true) ? LiquidGlassTheme.coralRed : safeTint7d, tintOpacity: 0.14, paddingAmount: 8) {
            if clusterMode == .classic {
                HStack(spacing: 10) {
                    CircularQuotaGauge(
                        title: title7d,
                        subtitle: "RESETS \(TelemetryViewModel.formatDuration(g7.resetSeconds ?? 0))",
                        remainingPct: g7.remainingPct,
                        usedTurns: g7.usedTurns,
                        budgetTurns: g7.budgetTurns,
                        accentColor: LiquidGlassTheme.gaugeColor(remainingPct: g7.remainingPct),
                        paceStyle: styleRaw,
                        paceRatio: g7.paceRatio ?? 0.0,
                        peakPaceRatio: g7.peakPaceRatio ?? g7.paceRatio ?? 0.0,
                        projectedRemAtResetPct: g7.projectedRemAtResetPct ?? g7.remainingPct,
                        willExhaust: g7.willExhaustBeforeReset ?? false,
                        size: 60
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(Int(g7.remainingPct.rounded()))% LEFT")
                            .font(LiquidGlassTheme.font(size: 10.5))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Text(TelemetryViewModel.formatETA(etaSeconds: g7.etaExhaustionSeconds, willExhaust: g7.willExhaustBeforeReset, resetSeconds: g7.resetSeconds ?? 0))
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(p7Col)
                            .lineLimit(1)
                        Text(String(format: "BURN: %.1f%%/DAY", g7.burnPctPerDay ?? 0.0))
                            .font(LiquidGlassTheme.font(size: 7.3))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Text("RESET: \(TelemetryViewModel.formatDuration(g7.resetSeconds ?? 0))")
                            .font(LiquidGlassTheme.font(size: 7.3))
                            .foregroundColor(resetLabelColor)
                    }
                    Spacer(minLength: 0)
                }
            } else {
                let callout7 = TelemetryViewModel.formatTachCallout(
                    usedPct: g7.usedPct,
                    timeElapsedPct: elapsed7d,
                    paceRatio: g7.paceRatio ?? 0.0,
                    willExhaust: g7.willExhaustBeforeReset ?? false,
                    resetSeconds: g7.resetSeconds ?? 0
                )
                let rst7 = TelemetryViewModel.formatDuration(g7.resetSeconds ?? 0)
                HStack(spacing: 10) {
                    Hybrid360Outer270TachGauge(
                        title: title7d,
                        subtitle: "RST \(rst7)",
                        usedPct: g7.usedPct,
                        timeElapsedPct: elapsed7d,
                        paceRatio: g7.paceRatio ?? 0.0,
                        peakPaceRatio: g7.peakPaceRatio ?? g7.paceRatio ?? 0.0,
                        willExhaust: g7.willExhaustBeforeReset ?? false,
                        hybridStyle: clusterMode.rawValue,
                        size: 60
                    )
                    VStack(alignment: .leading, spacing: 3) {
                        Text(clusterMode == .dualRimLeft ? "\(Int(g7.remainingPct.rounded()))% LEFT" : "\(Int(g7.usedPct.rounded()))% BURNED")
                            .font(LiquidGlassTheme.font(size: 10.0))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text(callout7.text)
                            .font(LiquidGlassTheme.font(size: 7.4))
                            .foregroundColor(callout7.color)
                            .lineLimit(1)
                        Text(String(format: "%.1fx RPM · %.1f%%/D", g7.paceRatio ?? 0.0, g7.burnPctPerDay ?? 0.0))
                            .font(LiquidGlassTheme.font(size: 7.0))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                            .lineLimit(1)
                        if g7.willExhaustBeforeReset == true {
                            let emptyClk7 = min(100, Int((elapsed7d + (g7.remainingPct / max(0.25, g7.paceRatio ?? 1.0))).rounded()))
                            Text("EMPTY @ \(emptyClk7)% · \(rst7)")
                                .font(LiquidGlassTheme.font(size: 7.0))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                                .lineLimit(1)
                        } else {
                            Text("\(Int(elapsed7d.rounded()))% CLK · RST \(rst7)")
                                .font(LiquidGlassTheme.font(size: 7.1))
                                .foregroundColor(resetLabelColor)
                                .lineLimit(1)
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }

    // MARK: - Gemini Chat Card for Vertical Tower Mode
    @ViewBuilder
    private func geminiChatVerticalCard(_ web: GeminiWebGauge) -> some View {
        let used5h = web.fiveHourUsedPct ?? max(0.0, 100.0 - web.fiveHourRemainingPct)
        let rem5h = web.fiveHourRemainingPct
        let used7d = web.weeklyUsedPct ?? max(0.0, 100.0 - web.weeklyRemainingPct)
        let rem7d = web.weeklyRemainingPct
        let chatPace = web.fiveHourPaceRatio ?? 0.0
        let chatPeakPace = max(chatPace, web.fiveHourPeakPaceRatio ?? chatPace)
        let chatPaceCol = LiquidGlassTheme.paceColor(paceRatio: chatPace, willExhaust: web.fiveHourWillExhaust ?? false)
        let isSigningIn = (web.signinChromePid ?? 0) > 0
        let needsWebSignIn = (web.webSignedIn == false) && !isSigningIn
        let bar5hCols = LiquidGlassTheme.usageBarColors(usedPct: used5h, healthyColor: LiquidGlassTheme.electricBlue)
        let bar7dCols = LiquidGlassTheme.usageBarColors(usedPct: used7d, healthyColor: LiquidGlassTheme.electricCyan)
        let cardTint = max(used5h, used7d) >= 75.0 ? bar5hCols.trail : LiquidGlassTheme.electricBlue

        LiquidGlassCard(cornerRadius: 14, tintColor: cardTint, tintOpacity: 0.16, paddingAmount: 8) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 4) {
                    Text("GEMINI CHAT")
                        .font(LiquidGlassTheme.font(size: 7.6))
                        .foregroundColor(LiquidGlassTheme.electricCyan)
                    Spacer(minLength: 2)
                    if viewModel.isSyncingGeminiChat {
                        Text("SYNCING…")
                            .font(LiquidGlassTheme.font(size: 6.5))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                    } else if isSigningIn {
                        Button(action: { viewModel.syncGeminiChatNow() }) {
                            Text("SAVE & SYNC ↻")
                                .font(LiquidGlassTheme.font(size: 6.4))
                                .foregroundColor(LiquidGlassTheme.obsidianBase)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(LiquidGlassTheme.emeraldGreen))
                        }
                        .buttonStyle(.plain)
                    } else if needsWebSignIn {
                        Button(action: { viewModel.openGeminiWebSignIn() }) {
                            Text("SIGN IN ▸")
                                .font(LiquidGlassTheme.font(size: 6.6))
                                .foregroundColor(LiquidGlassTheme.obsidianBase)
                                .padding(.horizontal, 5.5)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(LiquidGlassTheme.warmGold))
                        }
                        .buttonStyle(.plain)
                        .help("Sign into gemini.google.com/usage once for 100% headless background sync")
                    } else if web.isStale == true {
                        Button(action: { viewModel.syncGeminiChatNow() }) {
                            Text("SYNC ↻")
                                .font(LiquidGlassTheme.font(size: 6.6))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button(action: { viewModel.syncGeminiChatNow() }) {
                            Text(String(format: "%.1fx PACE", chatPace))
                                .font(LiquidGlassTheme.font(size: 6.8))
                                .foregroundColor(chatPaceCol)
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Current usage (5h window)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 4) {
                        Text("5H")
                            .font(LiquidGlassTheme.font(size: 7.0))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                            .lineLimit(1)
                        Spacer(minLength: 2)
                        Text("\(Int(used5h.rounded()))% USED · \(Int(rem5h.rounded()))% L")
                            .font(LiquidGlassTheme.font(size: 7.2))
                            .foregroundColor(used5h >= 75.0 ? bar5hCols.trail : LiquidGlassTheme.primaryText)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }

                    LiquidProgressBar(
                        progress: max(0.04, used5h / 100.0),
                        accentColor: bar5hCols.trail,
                        startColor: bar5hCols.lead,
                        height: 5.5,
                        peakProgress: min(1.0, max(used5h / 100.0, (used5h / 100.0) * max(1.0, chatPeakPace / max(0.25, chatPace))))
                    )

                    Text((web.fiveHourResetLabel ?? "Resets at 8:19 AM").uppercased())
                        .font(LiquidGlassTheme.font(size: 6.7))
                        .foregroundColor(LiquidGlassTheme.electricCyan)
                        .lineLimit(1)
                }

                Divider().background(Color.white.opacity(0.10))

                // Weekly limit (7d window)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 4) {
                        Text("WK")
                            .font(LiquidGlassTheme.font(size: 7.0))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                            .lineLimit(1)
                        Spacer(minLength: 2)
                        Text("\(Int(used7d.rounded()))% USED · \(Int(rem7d.rounded()))% L")
                            .font(LiquidGlassTheme.font(size: 7.2))
                            .foregroundColor(used7d >= 75.0 ? bar7dCols.trail : LiquidGlassTheme.primaryText)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }

                    LiquidProgressBar(
                        progress: max(0.04, used7d / 100.0),
                        accentColor: bar7dCols.trail,
                        startColor: bar7dCols.lead,
                        height: 5.0
                    )

                    HStack {
                        Text((web.weeklyResetLabel ?? "Resets Nov 10 at 1:19 PM").uppercased())
                            .font(LiquidGlassTheme.font(size: 6.5))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                            .lineLimit(1)
                        Spacer()
                        Text(TelemetryViewModel.formatDuration(web.weeklyResetSeconds ?? 0))
                            .font(LiquidGlassTheme.font(size: 6.8))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                    }
                }
            }
        }
    }

    // MARK: - 3. Wide Horizontal Mode (Antigravity + AI Studio Ledger + Gemini Chat Drawer, Toggled via Settings)
    @ViewBuilder
    private func expandedHorizontalContent(_ p: TelemetryPayload) -> some View {
        let g5 = p.geminiUsage.fiveHourGauge
        let g7 = p.geminiUsage.weeklyGauge
        let web = p.geminiUsage.geminiWebGauge
        let cl = p.cloudLedger
        let styleRaw = viewModel.paceVisualStyle.rawValue
        let chat5hUsed = web.fiveHourUsedPct ?? max(0.0, 100.0 - web.fiveHourRemainingPct)
        let chat7dUsed = web.weeklyUsedPct ?? max(0.0, 100.0 - web.weeklyRemainingPct)

        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(LiquidGlassTheme.emeraldGreen)
                        .frame(width: 7, height: 7)
                        .shadow(color: LiquidGlassTheme.emeraldGreen, radius: 4)
                    Text("GEMINI & CLOUD TELEMETRY")
                        .font(LiquidGlassTheme.font(size: 9.2))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                }

                Spacer()
                hudControlButtons
            }

            HStack(spacing: 12) {
                if viewModel.isAntigravityExpanded {
                    if viewModel.gaugeClusterMode == .classic {
                        CircularQuotaGauge(
                            title: "5H LIMIT",
                            subtitle: "RESETS \(TelemetryViewModel.formatDuration(g5.fullWindowResetSeconds))",
                            remainingPct: g5.remainingPct,
                            usedTurns: g5.usedTurns,
                            budgetTurns: g5.budgetTurns,
                            accentColor: LiquidGlassTheme.gaugeColor(remainingPct: g5.remainingPct),
                            paceStyle: styleRaw,
                            paceRatio: g5.paceRatio ?? 0.0,
                            peakPaceRatio: g5.peakPaceRatio ?? g5.paceRatio ?? 0.0,
                            projectedRemAtResetPct: g5.projectedRemAtResetPct ?? g5.remainingPct,
                            willExhaust: g5.willExhaustBeforeReset ?? false,
                            etaText: TelemetryViewModel.formatETA(etaSeconds: g5.etaExhaustionSeconds, willExhaust: g5.willExhaustBeforeReset, resetSeconds: g5.fullWindowResetSeconds),
                            size: 66
                        )

                        CircularQuotaGauge(
                            title: "WEEKLY LIMIT",
                            subtitle: "RESETS \(TelemetryViewModel.formatDuration(g7.resetSeconds ?? 0))",
                            remainingPct: g7.remainingPct,
                            usedTurns: g7.usedTurns,
                            budgetTurns: g7.budgetTurns,
                            accentColor: LiquidGlassTheme.gaugeColor(remainingPct: g7.remainingPct),
                            paceStyle: styleRaw,
                            paceRatio: g7.paceRatio ?? 0.0,
                            peakPaceRatio: g7.peakPaceRatio ?? g7.paceRatio ?? 0.0,
                            projectedRemAtResetPct: g7.projectedRemAtResetPct ?? g7.remainingPct,
                            willExhaust: g7.willExhaustBeforeReset ?? false,
                            etaText: TelemetryViewModel.formatETA(etaSeconds: g7.etaExhaustionSeconds, willExhaust: g7.willExhaustBeforeReset, resetSeconds: g7.resetSeconds ?? 0),
                            size: 66
                        )
                    } else {
                        let elapsed5h = TelemetryViewModel.computeTimeElapsedPct(
                            resetSeconds: g5.fullWindowResetSeconds,
                            windowDurationSeconds: 18_000,
                            usedPct: g5.usedPct
                        )
                        let elapsed7d = TelemetryViewModel.computeTimeElapsedPct(
                            resetSeconds: g7.resetSeconds ?? 0,
                            windowDurationSeconds: 604_800,
                            usedPct: g7.usedPct
                        )
                        Hybrid360Outer270TachGauge(
                            title: "5H LIMIT",
                            subtitle: "RST \(TelemetryViewModel.formatDuration(g5.fullWindowResetSeconds))",
                            usedPct: g5.usedPct,
                            timeElapsedPct: elapsed5h,
                            paceRatio: g5.paceRatio ?? 0.0,
                            peakPaceRatio: g5.peakPaceRatio ?? g5.paceRatio ?? 0.0,
                            willExhaust: g5.willExhaustBeforeReset ?? false,
                            hybridStyle: viewModel.gaugeClusterMode.rawValue,
                            etaText: TelemetryViewModel.formatTachCallout(
                                usedPct: g5.usedPct,
                                timeElapsedPct: elapsed5h,
                                paceRatio: g5.paceRatio ?? 0.0,
                                willExhaust: g5.willExhaustBeforeReset ?? false,
                                resetSeconds: g5.fullWindowResetSeconds
                            ).text,
                            size: 66
                        )

                        Hybrid360Outer270TachGauge(
                            title: "WEEKLY LIMIT",
                            subtitle: "RST \(TelemetryViewModel.formatDuration(g7.resetSeconds ?? 0))",
                            usedPct: g7.usedPct,
                            timeElapsedPct: elapsed7d,
                            paceRatio: g7.paceRatio ?? 0.0,
                            peakPaceRatio: g7.peakPaceRatio ?? g7.paceRatio ?? 0.0,
                            willExhaust: g7.willExhaustBeforeReset ?? false,
                            hybridStyle: viewModel.gaugeClusterMode.rawValue,
                            etaText: TelemetryViewModel.formatTachCallout(
                                usedPct: g7.usedPct,
                                timeElapsedPct: elapsed7d,
                                paceRatio: g7.paceRatio ?? 0.0,
                                willExhaust: g7.willExhaustBeforeReset ?? false,
                                resetSeconds: g7.resetSeconds ?? 0
                            ).text,
                            size: 66
                        )
                    }
                }

                // Separated AI Studio & Cloud Ledger Card
                LiquidGlassCard(cornerRadius: 12, tintColor: LiquidGlassTheme.warmGold, tintOpacity: 0.14, paddingAmount: 9) {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text("CREDIT LEDGER")
                                .font(LiquidGlassTheme.font(size: 7.4))
                                .foregroundColor(LiquidGlassTheme.secondaryText)
                            Spacer()
                            Text("LIVE")
                                .font(LiquidGlassTheme.font(size: 6.8))
                                .foregroundColor(LiquidGlassTheme.emeraldGreen)
                        }

                        HStack(alignment: .firstTextBaseline) {
                            Text("AI STUDIO")
                                .font(LiquidGlassTheme.font(size: 7.5))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text(String(format: "$%.2f", cl.aiStudioAvailableUsd))
                                .font(LiquidGlassTheme.font(size: 11.5))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }

                        Rectangle()
                            .fill(Color.white.opacity(0.10))
                            .frame(height: 1)

                        HStack(alignment: .firstTextBaseline) {
                            Text("CLOUD")
                                .font(LiquidGlassTheme.font(size: 7.5))
                                .foregroundColor(LiquidGlassTheme.electricCyan)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text(String(format: "$%.2f", cl.freeTrialRemainingUsd))
                                .font(LiquidGlassTheme.font(size: 11.5))
                                .foregroundColor(LiquidGlassTheme.electricCyan)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                    }
                    .frame(maxWidth: viewModel.isAntigravityExpanded ? 140 : .infinity, alignment: .leading)
                }
            }

            if viewModel.isGeminiChatExpanded {
                let h5Cols = LiquidGlassTheme.usageBarColors(usedPct: chat5hUsed, healthyColor: LiquidGlassTheme.electricBlue)
                let h7Cols = LiquidGlassTheme.usageBarColors(usedPct: chat7dUsed, healthyColor: LiquidGlassTheme.electricCyan)
                let hTint = max(chat5hUsed, chat7dUsed) >= 75.0 ? h5Cols.trail : LiquidGlassTheme.electricBlue
                LiquidGlassCard(cornerRadius: 12, tintColor: hTint, tintOpacity: 0.15, paddingAmount: 8) {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 4) {
                                Text("CHAT 5H")
                                    .font(LiquidGlassTheme.font(size: 7.2))
                                    .foregroundColor(LiquidGlassTheme.electricCyan)
                                if (web.signinChromePid ?? 0) > 0 {
                                    Button(action: { viewModel.syncGeminiChatNow() }) {
                                        Text("SAVE & SYNC ↻")
                                            .font(LiquidGlassTheme.font(size: 6.3))
                                            .foregroundColor(LiquidGlassTheme.emeraldGreen)
                                    }
                                    .buttonStyle(.plain)
                                } else if web.webSignedIn == false {
                                    Button(action: { viewModel.openGeminiWebSignIn() }) {
                                        Text("SIGN IN ▸")
                                            .font(LiquidGlassTheme.font(size: 6.3))
                                            .foregroundColor(LiquidGlassTheme.warmGold)
                                    }
                                    .buttonStyle(.plain)
                                }
                                Spacer(minLength: 2)
                                Text("\(Int(chat5hUsed.rounded()))% USED · \(Int(web.fiveHourRemainingPct.rounded()))% L")
                                    .font(LiquidGlassTheme.font(size: 7.4))
                                    .foregroundColor(chat5hUsed >= 75.0 ? h5Cols.trail : LiquidGlassTheme.primaryText)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            LiquidProgressBar(
                                progress: max(0.04, chat5hUsed / 100.0),
                                accentColor: h5Cols.trail,
                                startColor: h5Cols.lead,
                                height: 5.5
                            )
                            Text((web.fiveHourResetLabel ?? "Resets at 8:19 AM").uppercased())
                                .font(LiquidGlassTheme.font(size: 6.8))
                                .foregroundColor(LiquidGlassTheme.electricCyan)
                                .lineLimit(1)
                        }

                        Divider().frame(height: 36).background(Color.white.opacity(0.12))

                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 4) {
                                Text("CHAT WK")
                                    .font(LiquidGlassTheme.font(size: 7.2))
                                    .foregroundColor(LiquidGlassTheme.electricCyan)
                                Spacer(minLength: 2)
                                Text("\(Int(chat7dUsed.rounded()))% USED · \(Int(web.weeklyRemainingPct.rounded()))% L")
                                    .font(LiquidGlassTheme.font(size: 7.4))
                                    .foregroundColor(chat7dUsed >= 75.0 ? h7Cols.trail : LiquidGlassTheme.primaryText)
                                    .fixedSize(horizontal: true, vertical: false)
                            }
                            LiquidProgressBar(
                                progress: max(0.04, chat7dUsed / 100.0),
                                accentColor: h7Cols.trail,
                                startColor: h7Cols.lead,
                                height: 5.5
                            )
                            Text((web.weeklyResetLabel ?? "Resets Nov 10 at 1:19 PM").uppercased())
                                .font(LiquidGlassTheme.font(size: 6.8))
                                .foregroundColor(LiquidGlassTheme.secondaryText)
                                .lineLimit(1)
                        }
                    }
                }
            }

            if viewModel.isClaudeExpanded, let cu = p.claudeUsage {
                let c5 = cu.fiveHourGauge
                let c7 = cu.weeklyGauge
                LiquidGlassCard(cornerRadius: 12, tintColor: (c5.willExhaustBeforeReset == true || c7.willExhaustBeforeReset == true) ? LiquidGlassTheme.coralRed : LiquidGlassTheme.claudeTerracotta, tintOpacity: 0.14, paddingAmount: 8) {
                    HStack(spacing: 14) {
                        if viewModel.gaugeClusterMode == .classic {
                            CircularQuotaGauge(
                                title: "CLAUDE 5H",
                                subtitle: "RESETS \(TelemetryViewModel.formatDuration(c5.fullWindowResetSeconds))",
                                remainingPct: c5.remainingPct,
                                usedTurns: c5.usedTurns,
                                budgetTurns: c5.budgetTurns,
                                accentColor: LiquidGlassTheme.gaugeColor(remainingPct: c5.remainingPct),
                                paceStyle: styleRaw,
                                paceRatio: c5.paceRatio ?? 0.0,
                                peakPaceRatio: c5.peakPaceRatio ?? c5.paceRatio ?? 0.0,
                                projectedRemAtResetPct: c5.projectedRemAtResetPct ?? c5.remainingPct,
                                willExhaust: c5.willExhaustBeforeReset ?? false,
                                etaText: TelemetryViewModel.formatETA(etaSeconds: c5.etaExhaustionSeconds, willExhaust: c5.willExhaustBeforeReset, resetSeconds: c5.fullWindowResetSeconds),
                                size: 64
                            )
                            CircularQuotaGauge(
                                title: "CLAUDE WK",
                                subtitle: "RESETS \(TelemetryViewModel.formatDuration(c7.resetSeconds ?? 0))",
                                remainingPct: c7.remainingPct,
                                usedTurns: c7.usedTurns,
                                budgetTurns: c7.budgetTurns,
                                accentColor: LiquidGlassTheme.gaugeColor(remainingPct: c7.remainingPct),
                                paceStyle: styleRaw,
                                paceRatio: c7.paceRatio ?? 0.0,
                                peakPaceRatio: c7.peakPaceRatio ?? c7.paceRatio ?? 0.0,
                                projectedRemAtResetPct: c7.projectedRemAtResetPct ?? c7.remainingPct,
                                willExhaust: c7.willExhaustBeforeReset ?? false,
                                etaText: TelemetryViewModel.formatETA(etaSeconds: c7.etaExhaustionSeconds, willExhaust: c7.willExhaustBeforeReset, resetSeconds: c7.resetSeconds ?? 0),
                                size: 64
                            )
                        } else {
                            let cEl5 = TelemetryViewModel.computeTimeElapsedPct(resetSeconds: c5.fullWindowResetSeconds, windowDurationSeconds: 18_000, usedPct: c5.usedPct)
                            let cEl7 = TelemetryViewModel.computeTimeElapsedPct(resetSeconds: c7.resetSeconds ?? 0, windowDurationSeconds: 604_800, usedPct: c7.usedPct)
                            Hybrid360Outer270TachGauge(
                                title: "CLAUDE 5H",
                                subtitle: "RST \(TelemetryViewModel.formatDuration(c5.fullWindowResetSeconds))",
                                usedPct: c5.usedPct,
                                timeElapsedPct: cEl5,
                                paceRatio: c5.paceRatio ?? 0.0,
                                peakPaceRatio: c5.peakPaceRatio ?? c5.paceRatio ?? 0.0,
                                willExhaust: c5.willExhaustBeforeReset ?? false,
                                hybridStyle: viewModel.gaugeClusterMode.rawValue,
                                etaText: TelemetryViewModel.formatTachCallout(usedPct: c5.usedPct, timeElapsedPct: cEl5, paceRatio: c5.paceRatio ?? 0.0, willExhaust: c5.willExhaustBeforeReset ?? false, resetSeconds: c5.fullWindowResetSeconds).text,
                                size: 64
                            )
                            Hybrid360Outer270TachGauge(
                                title: "CLAUDE WK",
                                subtitle: "RST \(TelemetryViewModel.formatDuration(c7.resetSeconds ?? 0))",
                                usedPct: c7.usedPct,
                                timeElapsedPct: cEl7,
                                paceRatio: c7.paceRatio ?? 0.0,
                                peakPaceRatio: c7.peakPaceRatio ?? c7.paceRatio ?? 0.0,
                                willExhaust: c7.willExhaustBeforeReset ?? false,
                                hybridStyle: viewModel.gaugeClusterMode.rawValue,
                                etaText: TelemetryViewModel.formatTachCallout(usedPct: c7.usedPct, timeElapsedPct: cEl7, paceRatio: c7.paceRatio ?? 0.0, willExhaust: c7.willExhaustBeforeReset ?? false, resetSeconds: c7.resetSeconds ?? 0).text,
                                size: 64
                            )
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text("CLAUDE LIMITS")
                                .font(LiquidGlassTheme.font(size: 8.2))
                                .foregroundColor(LiquidGlassTheme.claudeTerracotta)
                            Text(String(format: "5H: %.0f%% L · %.1fx", c5.remainingPct, c5.paceRatio ?? 0.0))
                                .font(LiquidGlassTheme.font(size: 8.0))
                                .foregroundColor(LiquidGlassTheme.primaryText)
                            Text(String(format: "WK: %.0f%% L · %.1fx", c7.remainingPct, c7.paceRatio ?? 0.0))
                                .font(LiquidGlassTheme.font(size: 8.0))
                                .foregroundColor(LiquidGlassTheme.primaryText)
                            Text("RST: \(TelemetryViewModel.formatDuration(c5.fullWindowResetSeconds))")
                                .font(LiquidGlassTheme.font(size: 7.2))
                                .foregroundColor(LiquidGlassTheme.claudeTerracotta)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .padding(12)
        .frame(width: 382)
    }

    private var hudControlButtons: some View {
        HStack(spacing: 5) {
            Button(action: {
                viewModel.refreshTelemetry(forceCloud: true)
            }) {
                Image(systemName: viewModel.isRefreshing ? "hourglass" : "arrow.clockwise")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundColor(LiquidGlassTheme.electricCyan)
                    .padding(4)
                    .background(Circle().fill(Color.white.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .help("Sync Official Quota, Gemini Chat & Cloud Billing")

            Button(action: {
                viewModel.cycleLayoutMode()
            }) {
                Image(systemName: viewModel.hudLayoutMode == .vertical ? "rectangle.split.2x1" : "rectangle.split.1x2")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundColor(LiquidGlassTheme.warmGold)
                    .padding(4)
                    .background(Circle().fill(Color.white.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .help("Cycle Layout: Horizontal -> Vertical -> Compact Pill")

            Button(action: {
                viewModel.showFloatingHUD = false
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 8.5, weight: .bold))
                    .foregroundColor(LiquidGlassTheme.secondaryText)
                    .padding(4)
                    .background(Circle().fill(Color.white.opacity(0.08)))
            }
            .buttonStyle(.plain)
            .help("Hide Desktop HUD (Re-open from Menu Bar)")
        }
    }
}
