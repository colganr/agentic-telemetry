import SwiftUI
import AppKit

struct PopoverDashboardView: View {
    @ObservedObject var viewModel: TelemetryViewModel

    var body: some View {
        ZStack {
            VisualEffectBlur(material: .popover, blendingMode: .behindWindow)
                .ignoresSafeArea()

            LiquidGlassTheme.obsidianBase.opacity(0.84)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                headerBar
                tabSelector

                if let p = viewModel.payload {
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 12) {
                            switch viewModel.selectedTab {
                            case .overview:
                                overviewTab(p)
                            case .credits:
                                creditsTab(p)
                            case .activity:
                                activityTab(p)
                            case .settings:
                                settingsTab(p)
                            }
                        }
                        .padding(.bottom, 6)
                    }
                } else {
                    Spacer()
                    ProgressView("Loading Gemini & Cloud Telemetry...")
                        .font(LiquidGlassTheme.font(size: 11))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Spacer()
                }

                footerBar
            }
            .padding(14)
        }
        .frame(width: 440, height: 590)
    }

    // MARK: - Top Header Bar
    private var headerBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(LiquidGlassTheme.emeraldGreen)
                        .frame(width: 8, height: 8)
                        .shadow(color: LiquidGlassTheme.emeraldGreen, radius: 4)
                    Text("AGENTIC TELEMETRY HUD")
                        .font(LiquidGlassTheme.font(size: 12))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                }
                Text(viewModel.payload?.subscription.uppercased() ?? "GOOGLE AI ULTRA 5X")
                    .font(LiquidGlassTheme.font(size: 8.5))
                    .foregroundColor(LiquidGlassTheme.warmGold)
            }

            Spacer()

            // Toggle Desktop HUD Pill
            Button(action: {
                viewModel.showFloatingHUD.toggle()
            }) {
                HStack(spacing: 4) {
                    Image(systemName: viewModel.showFloatingHUD ? "macwindow.badge.plus" : "macwindow")
                        .font(.system(size: 10, weight: .bold))
                    Text(viewModel.showFloatingHUD ? "HUD ON" : "HUD OFF")
                        .font(LiquidGlassTheme.font(size: 8.5))
                }
                .foregroundColor(viewModel.showFloatingHUD ? LiquidGlassTheme.electricCyan : LiquidGlassTheme.secondaryText)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .overlay(Capsule().stroke(LiquidGlassTheme.electricCyan.opacity(viewModel.showFloatingHUD ? 0.45 : 0.1), lineWidth: 1))
                )
            }
            .buttonStyle(.plain)

            // Sync Live Cloud Button
            Button(action: {
                viewModel.refreshTelemetry(forceCloud: true)
            }) {
                HStack(spacing: 4) {
                    Image(systemName: viewModel.isRefreshing ? "hourglass" : "arrow.triangle.2.circlepath")
                        .font(.system(size: 10, weight: .bold))
                    Text(viewModel.isCloudSyncing ? "SYNCING" : "SYNC")
                        .font(LiquidGlassTheme.font(size: 8.5))
                }
                .foregroundColor(LiquidGlassTheme.warmGold)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .overlay(Capsule().stroke(LiquidGlassTheme.warmGold.opacity(0.4), lineWidth: 1))
                )
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Segmented Liquid Glass Tabs
    private var tabSelector: some View {
        HStack(spacing: 6) {
            ForEach(TelemetryViewModel.DashboardTab.allCases, id: \.self) { tab in
                let isSelected = viewModel.selectedTab == tab
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        viewModel.selectedTab = tab
                    }
                }) {
                    Text(tab.rawValue)
                        .font(LiquidGlassTheme.font(size: 9.5))
                        .foregroundColor(isSelected ? LiquidGlassTheme.primaryText : LiquidGlassTheme.secondaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .fill(isSelected ? LiquidGlassTheme.electricBlue.opacity(0.32) : Color.white.opacity(0.04))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(isSelected ? LiquidGlassTheme.electricCyan.opacity(0.55) : Color.white.opacity(0.08), lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Tab 1: 5-Hour & Weekly Windows + Gemini Web + Arbitrage
    @ViewBuilder
    private func overviewTab(_ p: TelemetryPayload) -> some View {
        let g5 = p.geminiUsage.fiveHourGauge
        let g7 = p.geminiUsage.weeklyGauge
        let web = p.geminiUsage.geminiWebGauge
        let cl = p.cloudLedger

        // Primary 5-Hour & Weekly Gauges Card
        LiquidGlassCard(tintColor: LiquidGlassTheme.electricCyan, tintOpacity: 0.12) {
            VStack(spacing: 12) {
                HStack {
                    Text("GEMINI MODELS (OFFICIAL QUOTA)")
                        .font(LiquidGlassTheme.font(size: 10))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Spacer()
                    Button(action: {
                        viewModel.cycleGaugeClusterMode()
                    }) {
                        Text(viewModel.gaugeClusterMode.badge)
                            .font(LiquidGlassTheme.font(size: 7.2))
                            .foregroundColor(viewModel.gaugeClusterMode == .classic ? LiquidGlassTheme.secondaryText : LiquidGlassTheme.warmGold)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(Capsule().fill(Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                    .help("Click to cycle Classic vs. 360°/270° Tach Styles 1–4")
                }

                HStack(spacing: 18) {
                    if viewModel.gaugeClusterMode == .classic {
                        CircularQuotaGauge(
                            title: "5-HOUR LIMIT",
                            subtitle: "RESETS IN \(TelemetryViewModel.formatDuration(g5.fullWindowResetSeconds))",
                            remainingPct: g5.remainingPct,
                            usedTurns: g5.usedTurns,
                            budgetTurns: g5.budgetTurns,
                            accentColor: LiquidGlassTheme.gaugeColor(remainingPct: g5.remainingPct),
                            paceStyle: viewModel.paceVisualStyle.rawValue,
                            paceRatio: g5.paceRatio ?? 0.0,
                            peakPaceRatio: g5.peakPaceRatio ?? g5.paceRatio ?? 0.0,
                            projectedRemAtResetPct: g5.projectedRemAtResetPct ?? g5.remainingPct,
                            willExhaust: g5.willExhaustBeforeReset ?? false,
                            etaText: TelemetryViewModel.formatETA(etaSeconds: g5.etaExhaustionSeconds, willExhaust: g5.willExhaustBeforeReset, resetSeconds: g5.fullWindowResetSeconds),
                            size: 86
                        )

                        CircularQuotaGauge(
                            title: "WEEKLY LIMIT",
                            subtitle: "RESETS IN \(TelemetryViewModel.formatDuration(g7.resetSeconds ?? 0))",
                            remainingPct: g7.remainingPct,
                            usedTurns: g7.usedTurns,
                            budgetTurns: g7.budgetTurns,
                            accentColor: LiquidGlassTheme.gaugeColor(remainingPct: g7.remainingPct),
                            paceStyle: viewModel.paceVisualStyle.rawValue,
                            paceRatio: g7.paceRatio ?? 0.0,
                            peakPaceRatio: g7.peakPaceRatio ?? g7.paceRatio ?? 0.0,
                            projectedRemAtResetPct: g7.projectedRemAtResetPct ?? g7.remainingPct,
                            willExhaust: g7.willExhaustBeforeReset ?? false,
                            etaText: TelemetryViewModel.formatETA(etaSeconds: g7.etaExhaustionSeconds, willExhaust: g7.willExhaustBeforeReset, resetSeconds: g7.resetSeconds ?? 0),
                            size: 86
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
                            title: "5-HOUR LIMIT",
                            subtitle: "RESETS IN \(TelemetryViewModel.formatDuration(g5.fullWindowResetSeconds))",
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
                            size: 86
                        )

                        Hybrid360Outer270TachGauge(
                            title: "WEEKLY LIMIT",
                            subtitle: "RESETS IN \(TelemetryViewModel.formatDuration(g7.resetSeconds ?? 0))",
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
                            size: 86
                        )
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        statMetricRow(label: "5H BURN", value: String(format: "%.1f%%/hr (%.1fx)", g5.burnPctPerHour ?? 0.0, g5.paceRatio ?? 0.0), valueColor: LiquidGlassTheme.paceColor(paceRatio: g5.paceRatio ?? 0.0, willExhaust: g5.willExhaustBeforeReset ?? false))
                        statMetricRow(label: "VU PEAK HOLD", value: String(format: "%.2fx peak", max(g5.paceRatio ?? 0.0, g5.peakPaceRatio ?? 0.0)), valueColor: LiquidGlassTheme.warmGold)
                        statMetricRow(label: "5H AT RESET", value: String(format: "%.0f%% left", g5.projectedRemAtResetPct ?? g5.remainingPct))
                        statMetricRow(label: "5H RESETS", value: TelemetryViewModel.formatDuration(g5.fullWindowResetSeconds), valueColor: LiquidGlassTheme.electricCyan)
                        statMetricRow(label: "WK RESETS", value: TelemetryViewModel.formatDuration(g7.resetSeconds ?? 0), valueColor: LiquidGlassTheme.warmGold)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }

        // Gemini Chat (gemini.google.com/usage Headless) Usage Limits Card (Shown Only When Tracking Is Enabled in Settings)
        if viewModel.isGeminiChatExpanded {
            let chatUsed5h = web.fiveHourUsedPct ?? max(0.0, 100.0 - web.fiveHourRemainingPct)
            let chatUsed7d = web.weeklyUsedPct ?? max(0.0, 100.0 - web.weeklyRemainingPct)
            let p5Cols = LiquidGlassTheme.usageBarColors(usedPct: chatUsed5h, healthyColor: LiquidGlassTheme.electricBlue)
            let p7Cols = LiquidGlassTheme.usageBarColors(usedPct: chatUsed7d, healthyColor: LiquidGlassTheme.electricCyan)
            let isSigningIn = (web.signinChromePid ?? 0) > 0
            let needsWebSignIn = (web.webSignedIn == false) && !isSigningIn
            LiquidGlassCard(tintColor: max(chatUsed5h, chatUsed7d) >= 75.0 ? p5Cols.trail : LiquidGlassTheme.electricBlue, tintOpacity: 0.14) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Text("GEMINI CHAT USAGE LIMITS")
                            .font(LiquidGlassTheme.font(size: 10))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Spacer()
                        Text((viewModel.isSyncingGeminiChat ? "Syncing headless web…" : (web.updatedLabel ?? "Updated just now")).uppercased())
                            .font(LiquidGlassTheme.font(size: 7.2))
                            .foregroundColor(needsWebSignIn || isSigningIn || web.isStale == true ? LiquidGlassTheme.warmGold : LiquidGlassTheme.emeraldGreen)
                            .lineLimit(1)
                        if isSigningIn {
                            Button(action: { viewModel.syncGeminiChatNow() }) {
                                Text("SAVE & SYNC")
                                    .font(LiquidGlassTheme.font(size: 7.5))
                                    .foregroundColor(Color.black)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(LiquidGlassTheme.emeraldGreen))
                            }
                            .buttonStyle(.plain)
                        } else if needsWebSignIn {
                            Button(action: { viewModel.openGeminiWebSignIn() }) {
                                Text("SIGN IN")
                                    .font(LiquidGlassTheme.font(size: 7.5))
                                    .foregroundColor(Color.black)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(LiquidGlassTheme.warmGold))
                            }
                            .buttonStyle(.plain)
                        }
                        Button(action: { viewModel.syncGeminiChatNow() }) {
                            Text(viewModel.isSyncingGeminiChat ? "SYNCING…" : "SYNC CHAT")
                                .font(LiquidGlassTheme.font(size: 7.5))
                                .foregroundColor(LiquidGlassTheme.electricCyan)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Color.white.opacity(0.08)))
                        }
                        .buttonStyle(.plain)
                    }

                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("CURRENT (5H · \(web.fiveHourUsed)T)")
                                    .font(LiquidGlassTheme.font(size: 8.2))
                                    .foregroundColor(LiquidGlassTheme.secondaryText)
                                Spacer()
                                Text("\(Int(chatUsed5h.rounded()))% USED (\(Int(web.fiveHourRemainingPct.rounded()))% L)")
                                    .font(LiquidGlassTheme.font(size: 8.5))
                                    .foregroundColor(chatUsed5h >= 75.0 ? p5Cols.trail : LiquidGlassTheme.primaryText)
                            }
                            LiquidProgressBar(progress: max(0.04, chatUsed5h / 100.0), accentColor: p5Cols.trail, startColor: p5Cols.lead)
                            Text((web.fiveHourResetLabel ?? "Resets in 5h").uppercased())
                                .font(LiquidGlassTheme.font(size: 7.5))
                                .foregroundColor(LiquidGlassTheme.electricCyan)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("WEEKLY (\(web.weeklyUsed)T)")
                                    .font(LiquidGlassTheme.font(size: 8.2))
                                    .foregroundColor(LiquidGlassTheme.secondaryText)
                                Spacer()
                                Text("\(Int(chatUsed7d.rounded()))% USED (\(Int(web.weeklyRemainingPct.rounded()))% L)")
                                    .font(LiquidGlassTheme.font(size: 8.5))
                                    .foregroundColor(chatUsed7d >= 75.0 ? p7Cols.trail : LiquidGlassTheme.primaryText)
                            }
                            LiquidProgressBar(progress: max(0.04, chatUsed7d / 100.0), accentColor: p7Cols.trail, startColor: p7Cols.lead)
                            Text((web.weeklyResetLabel ?? "Resets in 7d").uppercased())
                                .font(LiquidGlassTheme.font(size: 7.5))
                                .foregroundColor(LiquidGlassTheme.secondaryText)
                        }
                    }
                }
            }
        }

        // Claude Official Quota 5-Hour & Weekly Dials Card
        if let cu = p.claudeUsage {
            let c5 = cu.fiveHourGauge
            let c7 = cu.weeklyGauge
            LiquidGlassCard(tintColor: LiquidGlassTheme.claudeTerracotta, tintOpacity: 0.14) {
                VStack(spacing: 12) {
                    HStack {
                        Text(cu.authExpired == true ? "CLAUDE MODELS (EST · CLI OAUTH EXPIRED)" : "CLAUDE MODELS (OFFICIAL QUOTA)")
                            .font(LiquidGlassTheme.font(size: 10))
                            .foregroundColor(cu.authExpired == true ? LiquidGlassTheme.warmGold : LiquidGlassTheme.primaryText)
                        Spacer()
                        if cu.authExpired == true {
                            Button(action: { viewModel.openClaudeCliSignIn() }) {
                                Text("SIGN IN CLI ↗")
                                    .font(LiquidGlassTheme.font(size: 7.5))
                                    .foregroundColor(LiquidGlassTheme.obsidianBase)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(LiquidGlassTheme.warmGold))
                            }
                            .buttonStyle(.plain)
                        } else {
                            Text((cu.subscriptionType ?? "CLAUDE").uppercased())
                                .font(LiquidGlassTheme.font(size: 7.5))
                                .foregroundColor(LiquidGlassTheme.claudeTerracotta)
                        }
                    }

                    HStack(spacing: 18) {
                        if viewModel.gaugeClusterMode == .classic {
                            CircularQuotaGauge(
                                title: "CLAUDE 5H",
                                subtitle: "RESETS IN \(TelemetryViewModel.formatDuration(c5.fullWindowResetSeconds))",
                                remainingPct: c5.remainingPct,
                                usedTurns: c5.usedTurns,
                                budgetTurns: c5.budgetTurns,
                                accentColor: LiquidGlassTheme.gaugeColor(remainingPct: c5.remainingPct),
                                paceStyle: viewModel.paceVisualStyle.rawValue,
                                paceRatio: c5.paceRatio ?? 0.0,
                                peakPaceRatio: c5.peakPaceRatio ?? c5.paceRatio ?? 0.0,
                                projectedRemAtResetPct: c5.projectedRemAtResetPct ?? c5.remainingPct,
                                willExhaust: c5.willExhaustBeforeReset ?? false,
                                etaText: TelemetryViewModel.formatETA(etaSeconds: c5.etaExhaustionSeconds, willExhaust: c5.willExhaustBeforeReset, resetSeconds: c5.fullWindowResetSeconds),
                                size: 86
                            )

                            CircularQuotaGauge(
                                title: "CLAUDE WEEKLY",
                                subtitle: "RESETS IN \(TelemetryViewModel.formatDuration(c7.resetSeconds ?? 0))",
                                remainingPct: c7.remainingPct,
                                usedTurns: c7.usedTurns,
                                budgetTurns: c7.budgetTurns,
                                accentColor: LiquidGlassTheme.gaugeColor(remainingPct: c7.remainingPct),
                                paceStyle: viewModel.paceVisualStyle.rawValue,
                                paceRatio: c7.paceRatio ?? 0.0,
                                peakPaceRatio: c7.peakPaceRatio ?? c7.paceRatio ?? 0.0,
                                projectedRemAtResetPct: c7.projectedRemAtResetPct ?? c7.remainingPct,
                                willExhaust: c7.willExhaustBeforeReset ?? false,
                                etaText: TelemetryViewModel.formatETA(etaSeconds: c7.etaExhaustionSeconds, willExhaust: c7.willExhaustBeforeReset, resetSeconds: c7.resetSeconds ?? 0),
                                size: 86
                            )
                        } else {
                            let cEl5 = TelemetryViewModel.computeTimeElapsedPct(
                                resetSeconds: c5.fullWindowResetSeconds,
                                windowDurationSeconds: 18_000,
                                usedPct: c5.usedPct
                            )
                            let cEl7 = TelemetryViewModel.computeTimeElapsedPct(
                                resetSeconds: c7.resetSeconds ?? 0,
                                windowDurationSeconds: 604_800,
                                usedPct: c7.usedPct
                            )
                            Hybrid360Outer270TachGauge(
                                title: "CLAUDE 5H",
                                subtitle: "RESETS IN \(TelemetryViewModel.formatDuration(c5.fullWindowResetSeconds))",
                                usedPct: c5.usedPct,
                                timeElapsedPct: cEl5,
                                paceRatio: c5.paceRatio ?? 0.0,
                                peakPaceRatio: c5.peakPaceRatio ?? c5.paceRatio ?? 0.0,
                                willExhaust: c5.willExhaustBeforeReset ?? false,
                                hybridStyle: viewModel.gaugeClusterMode.rawValue,
                                etaText: TelemetryViewModel.formatTachCallout(
                                    usedPct: c5.usedPct,
                                    timeElapsedPct: cEl5,
                                    paceRatio: c5.paceRatio ?? 0.0,
                                    willExhaust: c5.willExhaustBeforeReset ?? false,
                                    resetSeconds: c5.fullWindowResetSeconds
                                ).text,
                                size: 86
                            )

                            Hybrid360Outer270TachGauge(
                                title: "CLAUDE WEEKLY",
                                subtitle: "RESETS IN \(TelemetryViewModel.formatDuration(c7.resetSeconds ?? 0))",
                                usedPct: c7.usedPct,
                                timeElapsedPct: cEl7,
                                paceRatio: c7.paceRatio ?? 0.0,
                                peakPaceRatio: c7.peakPaceRatio ?? c7.paceRatio ?? 0.0,
                                willExhaust: c7.willExhaustBeforeReset ?? false,
                                hybridStyle: viewModel.gaugeClusterMode.rawValue,
                                etaText: TelemetryViewModel.formatTachCallout(
                                    usedPct: c7.usedPct,
                                    timeElapsedPct: cEl7,
                                    paceRatio: c7.paceRatio ?? 0.0,
                                    willExhaust: c7.willExhaustBeforeReset ?? false,
                                    resetSeconds: c7.resetSeconds ?? 0
                                ).text,
                                size: 86
                            )
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            statMetricRow(label: "5H BURN", value: String(format: "%.1f%%/hr (%.1fx)", c5.burnPctPerHour ?? 0.0, c5.paceRatio ?? 0.0), valueColor: LiquidGlassTheme.paceColor(paceRatio: c5.paceRatio ?? 0.0, willExhaust: c5.willExhaustBeforeReset ?? false))
                            statMetricRow(label: "VU PEAK HOLD", value: String(format: "%.2fx peak", max(c5.paceRatio ?? 0.0, c5.peakPaceRatio ?? 0.0)), valueColor: LiquidGlassTheme.warmGold)
                            statMetricRow(label: "5H AT RESET", value: String(format: "%.0f%% left", c5.projectedRemAtResetPct ?? c5.remainingPct))
                            statMetricRow(label: "5H RESETS", value: TelemetryViewModel.formatDuration(c5.fullWindowResetSeconds), valueColor: LiquidGlassTheme.claudeTerracotta)
                            statMetricRow(label: "WK RESETS", value: TelemetryViewModel.formatDuration(c7.resetSeconds ?? 0), valueColor: LiquidGlassTheme.warmGold)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }

        // Separated AI Studio (GDP + Prepay) & Cloud Credit Ledgers Summary Card
        let prepayRem = cl.prepayRemainingUsd ?? 0.0
        let prepayDep = max(1.0, cl.prepayDepositedUsd ?? 25.0)
        LiquidGlassCard(tintColor: LiquidGlassTheme.warmGold, tintOpacity: 0.14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("CREDIT LEDGERS · AI STUDIO $\(String(format: "%.2f", cl.aiStudioAvailableUsd))")
                        .font(LiquidGlassTheme.font(size: 9.5))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Spacer()
                    Text("LIVE")
                        .font(LiquidGlassTheme.font(size: 8))
                        .foregroundColor(LiquidGlassTheme.emeraldGreen)
                }

                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("AI GDP GRANT")
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                        Text(String(format: "$%.2f", cl.gdpMonthlyRemainingUsd))
                            .font(LiquidGlassTheme.font(size: 13.5))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                        let gdpFrac = cl.gdpMonthlyInitialUsd > 0 ? (cl.gdpMonthlyRemainingUsd / cl.gdpMonthlyInitialUsd) : 0
                        LiquidProgressBar(
                            progress: max(0.04, gdpFrac),
                            accentColor: LiquidGlassTheme.remainingBarColor(remainingFraction: gdpFrac, healthyColor: LiquidGlassTheme.warmGold),
                            height: 5
                        )
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Divider().frame(height: 36).background(Color.white.opacity(0.14))

                    VStack(alignment: .leading, spacing: 3) {
                        let prepayFrac = prepayDep > 0 ? min(1.0, prepayRem / prepayDep) : 0
                        Text("AI PREPAY")
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.emeraldGreen)
                        Text(String(format: "$%.2f", prepayRem))
                            .font(LiquidGlassTheme.font(size: 13.5))
                            .foregroundColor(LiquidGlassTheme.emeraldGreen)
                        LiquidProgressBar(
                            progress: max(0.04, prepayFrac),
                            accentColor: LiquidGlassTheme.remainingBarColor(remainingFraction: prepayFrac, healthyColor: LiquidGlassTheme.emeraldGreen),
                            height: 5
                        )
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Divider().frame(height: 36).background(Color.white.opacity(0.14))

                    VStack(alignment: .leading, spacing: 3) {
                        let ftFrac = cl.freeTrialInitialUsd > 0 ? (cl.freeTrialRemainingUsd / cl.freeTrialInitialUsd) : 0
                        Text("GOOGLE CLOUD")
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                        Text(String(format: "$%.2f", cl.freeTrialRemainingUsd))
                            .font(LiquidGlassTheme.font(size: 13.5))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                        LiquidProgressBar(
                            progress: max(0.04, ftFrac),
                            accentColor: LiquidGlassTheme.remainingBarColor(remainingFraction: ftFrac, healthyColor: LiquidGlassTheme.electricCyan),
                            height: 5
                        )
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }

        // Active Models in 5h & 7d
        LiquidGlassCard(tintColor: LiquidGlassTheme.electricBlue, tintOpacity: 0.10) {
            VStack(alignment: .leading, spacing: 6) {
                Text("MODEL BREAKDOWN (5H / 7D)")
                    .font(LiquidGlassTheme.font(size: 9.5))
                    .foregroundColor(LiquidGlassTheme.primaryText)

                ForEach(p.geminiUsage.models7d.prefix(4)) { m7 in
                    let turns5h = p.geminiUsage.models5h.first(where: { $0.model == m7.model })?.turns ?? 0
                    HStack {
                        Text(m7.model)
                            .font(LiquidGlassTheme.font(size: 8.5))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                            .lineLimit(1)
                        Spacer()
                        Text("5H: \(turns5h)t")
                            .font(LiquidGlassTheme.font(size: 8.5))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                        Text("·")
                            .foregroundColor(LiquidGlassTheme.mutedText)
                        Text("7D: \(m7.turns)t (\(TelemetryViewModel.formatTokens(m7.totalTokens)))")
                            .font(LiquidGlassTheme.font(size: 8.5))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                    }
                }
            }
        }

        // Arbitrage Alert (if active)
        if let alert = p.arbitrageAlert {
            LiquidGlassCard(tintColor: LiquidGlassTheme.coralRed, tintOpacity: 0.18) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "bolt.trianglebadge.exclamationmark.fill")
                        .foregroundColor(LiquidGlassTheme.warmGold)
                        .font(.system(size: 13))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("CAP ARBITRAGE OPPORTUNITY")
                            .font(LiquidGlassTheme.font(size: 9))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                        Text(alert)
                            .font(LiquidGlassTheme.font(size: 8))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    // MARK: - Tab 2: Detailed Cloud & AI Studio Credit Ledger
    @ViewBuilder
    private func creditsTab(_ p: TelemetryPayload) -> some View {
        let cl = p.cloudLedger
        let prepayRem = cl.prepayRemainingUsd ?? 0.0
        let prepayDep = cl.prepayDepositedUsd ?? 25.0
        let prepayUsed = cl.prepayUsedWithTaxUsd ?? 0.0
        let prepayPct = prepayDep > 0 ? min(1.0, prepayRem / prepayDep) : 0.0

        LiquidGlassCard(tintColor: LiquidGlassTheme.warmGold, tintOpacity: 0.16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("AI STUDIO TOTAL RUNWAY")
                            .font(LiquidGlassTheme.font(size: 8.5))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Text(String(format: "$%.2f", cl.aiStudioAvailableUsd))
                            .font(LiquidGlassTheme.font(size: 20))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                        Text(String(format: "GDP $%.2f + PREPAY $%.2f", cl.gdpMonthlyRemainingUsd, prepayRem))
                            .font(LiquidGlassTheme.font(size: 7.5))
                            .foregroundColor(LiquidGlassTheme.emeraldGreen)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Divider().frame(height: 44).background(Color.white.opacity(0.14))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("GOOGLE CLOUD LEDGER")
                            .font(LiquidGlassTheme.font(size: 8.5))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Text(String(format: "$%.2f", cl.freeTrialRemainingUsd))
                            .font(LiquidGlassTheme.font(size: 20))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                        Text(String(format: "OF $%.0f FREE TRIAL (%dD)", cl.freeTrialInitialUsd, cl.daysToFreeTrialExpiry))
                            .font(LiquidGlassTheme.font(size: 7.5))
                            .foregroundColor(LiquidGlassTheme.mutedText)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Divider().background(Color.white.opacity(0.12))

                HStack {
                    Text("SETTLED BQ SPEND: $\(String(format: "%.2f", cl.settledBqUsedUsd))")
                        .font(LiquidGlassTheme.font(size: 8))
                        .foregroundColor(LiquidGlassTheme.secondaryText)
                    Spacer()
                    Text(cl.gcpProject.isEmpty ? "LOCAL LEDGER" : cl.gcpProject)
                        .font(LiquidGlassTheme.font(size: 7.5))
                        .foregroundColor(LiquidGlassTheme.mutedText)
                }
            }
        }

        // Prepay - AI Studio Cash Wallet Card (with 1-Click Top-Up & Exact Console Sync)
        LiquidGlassCard(tintColor: LiquidGlassTheme.emeraldGreen, tintOpacity: 0.14) {
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text("PREPAY - AI STUDIO CASH WALLET")
                        .font(LiquidGlassTheme.font(size: 9))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Spacer()
                    Text(String(format: "$%.2f / $%.2f", prepayRem, prepayDep))
                        .font(LiquidGlassTheme.font(size: 10))
                        .foregroundColor(LiquidGlassTheme.emeraldGreen)
                }

                LiquidProgressBar(
                    progress: max(0.04, prepayPct),
                    accentColor: LiquidGlassTheme.remainingBarColor(remainingFraction: prepayPct, healthyColor: LiquidGlassTheme.emeraldGreen)
                )

                HStack {
                    Text(String(format: "USED (INCL. %.0f%% TAX): -$%.2f", cl.prepayTaxRatePct ?? 1.0, prepayUsed))
                        .font(LiquidGlassTheme.font(size: 7.5))
                        .foregroundColor(LiquidGlassTheme.secondaryText)
                    Spacer()
                    Text("STAGE 2 AFTER $40 GDP")
                        .font(LiquidGlassTheme.font(size: 7.5))
                        .foregroundColor(LiquidGlassTheme.warmGold)
                }

                Divider().background(Color.white.opacity(0.10))

                HStack(spacing: 6) {
                    Button(action: { viewModel.addPrepayFunds(amount: 10.0) }) {
                        Text("+$10")
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.obsidianBase)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(LiquidGlassTheme.emeraldGreen))
                    }
                    .buttonStyle(.plain)

                    Button(action: { viewModel.addPrepayFunds(amount: 20.0) }) {
                        Text("+$20")
                            .font(LiquidGlassTheme.font(size: 7.8))
                            .foregroundColor(LiquidGlassTheme.obsidianBase)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(LiquidGlassTheme.emeraldGreen))
                    }
                    .buttonStyle(.plain)

                    TextField("USD", text: $viewModel.editPrepayAmount)
                        .textFieldStyle(.plain)
                        .font(LiquidGlassTheme.font(size: 8.5))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .frame(width: 62)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.white.opacity(0.08))
                                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.white.opacity(0.18), lineWidth: 1))
                        )

                    Button(action: {
                        if let v = Double(viewModel.editPrepayAmount.replacingOccurrences(of: "$", with: "").trimmingCharacters(in: .whitespaces)), v > 0 {
                            viewModel.addPrepayFunds(amount: v)
                        }
                    }) {
                        Text("+ TOP UP")
                            .font(LiquidGlassTheme.font(size: 7.5))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Color.white.opacity(0.12)))
                    }
                    .buttonStyle(.plain)

                    Button(action: {
                        if let v = Double(viewModel.editPrepayAmount.replacingOccurrences(of: "$", with: "").trimmingCharacters(in: .whitespaces)), v >= 0 {
                            viewModel.syncExactPrepayBalance(balance: v)
                        }
                    }) {
                        Text("SYNC BAL")
                            .font(LiquidGlassTheme.font(size: 7.5))
                            .foregroundColor(LiquidGlassTheme.obsidianBase)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(LiquidGlassTheme.warmGold))
                    }
                    .buttonStyle(.plain)
                    .help("Set exact Prepay - AI Studio ending balance from Google Cloud Console")
                }
            }
        }

        // Individual Credit Grants
        ForEach(cl.grants) { g in
            let pct = g.initialUsd > 0 ? (g.remainingUsd / g.initialUsd) : 0.0
            LiquidGlassCard(tintColor: LiquidGlassTheme.electricCyan, tintOpacity: 0.10) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(g.creditName.uppercased())
                            .font(LiquidGlassTheme.font(size: 9))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                            .lineLimit(1)
                        Spacer()
                        Text(String(format: "$%.2f / $%.2f", g.remainingUsd, g.initialUsd))
                            .font(LiquidGlassTheme.font(size: 10))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                    }

                    LiquidProgressBar(
                        progress: max(0.04, pct),
                        accentColor: LiquidGlassTheme.remainingBarColor(remainingFraction: pct, healthyColor: LiquidGlassTheme.electricCyan)
                    )

                    HStack {
                        Text("ISSUED: \(g.issuedDate)")
                            .font(LiquidGlassTheme.font(size: 7.5))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Spacer()
                        if let settled = g.settledRemainingUsd {
                            Text(String(format: "SETTLED BQ: $%.2f", settled))
                                .font(LiquidGlassTheme.font(size: 7.5))
                                .foregroundColor(LiquidGlassTheme.secondaryText)
                        }
                        Spacer()
                        Text("EXPIRES: \(g.expiresDate)")
                            .font(LiquidGlassTheme.font(size: 7.5))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                    }
                }
            }
        }

        // Unsettled Real-Time Spend by Model
        if !cl.unsettledByModel.isEmpty {
            LiquidGlassCard(tintColor: LiquidGlassTheme.electricBlue, tintOpacity: 0.10) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("UNSETTLED LIVE CLOUD MONITORING SPEND")
                        .font(LiquidGlassTheme.font(size: 9))
                        .foregroundColor(LiquidGlassTheme.primaryText)

                    ForEach(cl.unsettledByModel) { um in
                        HStack {
                            Text(um.model)
                                .font(LiquidGlassTheme.font(size: 8.5))
                                .foregroundColor(LiquidGlassTheme.electricCyan)
                            Spacer()
                            Text("\(um.calls) req")
                                .font(LiquidGlassTheme.font(size: 8))
                                .foregroundColor(LiquidGlassTheme.secondaryText)
                            Text(String(format: "$%.4f", um.usd))
                                .font(LiquidGlassTheme.font(size: 9))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                        }
                    }
                }
            }
        }

        // Claude Code / Anthropic Integration Status Card
        LiquidGlassCard(tintColor: LiquidGlassTheme.emeraldGreen, tintOpacity: 0.08) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("CLAUDE CODE / ANTHROPIC SLOT")
                        .font(LiquidGlassTheme.font(size: 8.5))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Spacer()
                    Text(p.claudePreview.installed ? "DETECTED (\(p.claudePreview.localSessionsDetected) SESSIONS)" : "READY")
                        .font(LiquidGlassTheme.font(size: 8))
                        .foregroundColor(LiquidGlassTheme.electricCyan)
                }
            }
        }
    }

    // MARK: - Tab 3: Live Cloud Monitoring Feed & 7-Day Daily Trend
    @ViewBuilder
    private func activityTab(_ p: TelemetryPayload) -> some View {
        let cl = p.cloudLedger

        // 7-Day Daily Trend
        LiquidGlassCard(tintColor: LiquidGlassTheme.electricCyan, tintOpacity: 0.10) {
            VStack(alignment: .leading, spacing: 6) {
                Text("7-DAY IDE CAP VELOCITY & API SPEND")
                    .font(LiquidGlassTheme.font(size: 9.5))
                    .foregroundColor(LiquidGlassTheme.primaryText)

                ForEach(p.geminiUsage.byDay.suffix(7).reversed()) { day in
                    HStack {
                        Text(day.date)
                            .font(LiquidGlassTheme.font(size: 8.5))
                            .foregroundColor(LiquidGlassTheme.primaryText)
                        Spacer()
                        Text("\(day.turns) turns")
                            .font(LiquidGlassTheme.font(size: 8.5))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                        Text("· \(day.mediaReads) img")
                            .font(LiquidGlassTheme.font(size: 8))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                        Text(String(format: "· $%.2f API", day.apiSpendUsd))
                            .font(LiquidGlassTheme.font(size: 8.5))
                            .foregroundColor(LiquidGlassTheme.warmGold)
                    }
                }
            }
        }

        // Real-Time GCP Cloud Monitoring Calls (<60s latency)
        LiquidGlassCard(tintColor: LiquidGlassTheme.warmGold, tintOpacity: 0.10) {
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text("LIVE GCP CLOUD MONITORING TELEMETRY")
                        .font(LiquidGlassTheme.font(size: 9.5))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Spacer()
                    Text("<60S LATENCY")
                        .font(LiquidGlassTheme.font(size: 7.5))
                        .foregroundColor(LiquidGlassTheme.emeraldGreen)
                }

                ForEach(cl.liveMonitoringCalls.prefix(10)) { call in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(call.model)
                                .font(LiquidGlassTheme.font(size: 8.5))
                                .foregroundColor(LiquidGlassTheme.electricCyan)
                            Spacer()
                            Text(call.settled ? "SETTLED" : "UNSETTLED")
                                .font(LiquidGlassTheme.font(size: 7))
                                .foregroundColor(call.settled ? LiquidGlassTheme.secondaryText : LiquidGlassTheme.warmGold)
                            Text(String(format: "$%.4f", call.costUsd))
                                .font(LiquidGlassTheme.font(size: 8.5))
                                .foregroundColor(LiquidGlassTheme.warmGold)
                        }
                        HStack {
                            Text(call.detail)
                                .font(LiquidGlassTheme.font(size: 7.5))
                                .foregroundColor(LiquidGlassTheme.secondaryText)
                                .lineLimit(1)
                            Spacer()
                            Text(String(call.local.dropFirst(11).prefix(8)))
                                .font(LiquidGlassTheme.font(size: 7.5))
                                .foregroundColor(LiquidGlassTheme.mutedText)
                        }
                        Divider().background(Color.white.opacity(0.06))
                    }
                }
            }
        }
    }

    // MARK: - Tab 4: Polling Interval, Velocity Visualization & Orientation Settings
    @ViewBuilder
    private func settingsTab(_ p: TelemetryPayload) -> some View {
        // 0. System Startup (Launch at Login)
        LiquidGlassCard(tintColor: viewModel.launchAtLogin ? LiquidGlassTheme.emeraldGreen : LiquidGlassTheme.electricCyan, tintOpacity: 0.14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("SYSTEM STARTUP")
                        .font(LiquidGlassTheme.font(size: 9.5))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Spacer()
                    Text(viewModel.launchAtLogin ? "AUTO-START ACTIVE" : "MANUAL LAUNCH")
                        .font(LiquidGlassTheme.font(size: 7.5))
                        .foregroundColor(viewModel.launchAtLogin ? LiquidGlassTheme.emeraldGreen : LiquidGlassTheme.mutedText)
                }

                Text("Automatically launches Agentic Telemetry into your Menu Bar & Desktop HUD when your Mac starts up.")
                    .font(LiquidGlassTheme.font(size: 7.4))
                    .foregroundColor(LiquidGlassTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Button(action: {
                    viewModel.toggleLaunchAtLogin()
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: viewModel.launchAtLogin ? "power.circle.fill" : "power.circle")
                            .font(.system(size: 10, weight: .bold))
                        Text("START WHEN MAC STARTS: \(viewModel.launchAtLogin ? "ON" : "OFF")")
                            .font(LiquidGlassTheme.font(size: 8.2))
                    }
                    .foregroundColor(viewModel.launchAtLogin ? LiquidGlassTheme.obsidianBase : LiquidGlassTheme.primaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(
                        Capsule()
                            .fill(viewModel.launchAtLogin ? LiquidGlassTheme.emeraldGreen : Color.white.opacity(0.08))
                    )
                }
                .buttonStyle(.plain)
            }
        }

        // 1. Background Polling Interval Picker
        LiquidGlassCard(tintColor: LiquidGlassTheme.electricCyan, tintOpacity: 0.14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("POLLING INTERVAL (0 TOKENS)")
                        .font(LiquidGlassTheme.font(size: 9.5))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Spacer()
                    Text(viewModel.pollIntervalSeconds == 0 ? "MANUAL ONLY" : "EVERY \(viewModel.pollIntervalSeconds)S")
                        .font(LiquidGlassTheme.font(size: 8))
                        .foregroundColor(LiquidGlassTheme.emeraldGreen)
                }

                Text("Controls how often official server quota & local transcripts refresh in the background.")
                    .font(LiquidGlassTheme.font(size: 7.5))
                    .foregroundColor(LiquidGlassTheme.secondaryText)

                HStack(spacing: 6) {
                    ForEach(PollIntervalOption.allCases, id: \.rawValue) { opt in
                        let active = viewModel.pollIntervalSeconds == opt.rawValue
                        Button(action: {
                            viewModel.setPollInterval(opt.rawValue)
                        }) {
                            Text(opt.label)
                                .font(LiquidGlassTheme.font(size: 8))
                                .foregroundColor(active ? LiquidGlassTheme.obsidianBase : LiquidGlassTheme.primaryText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(active ? LiquidGlassTheme.electricCyan : Color.white.opacity(0.08))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }

        // 2A. Gauge Dial Architecture: Classic vs. 12:00 ▸ 360°/270° Automotive Tach Styles (1–4)
        LiquidGlassCard(tintColor: LiquidGlassTheme.warmGold, tintOpacity: 0.16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("GAUGE DIAL STYLE (CLASSIC VS. 360°/270° TACH)")
                        .font(LiquidGlassTheme.font(size: 9.2))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Spacer()
                    Text(viewModel.gaugeClusterMode.badge)
                        .font(LiquidGlassTheme.font(size: 7.4))
                        .foregroundColor(LiquidGlassTheme.warmGold)
                }

                Text(viewModel.gaugeClusterMode.caption)
                    .font(LiquidGlassTheme.font(size: 7.4))
                    .foregroundColor(LiquidGlassTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 6) {
                    ForEach(GaugeClusterMode.allCases, id: \.rawValue) { gMode in
                        let active = viewModel.gaugeClusterMode == gMode
                        Button(action: {
                            viewModel.setGaugeClusterMode(gMode)
                        }) {
                            Text(gMode.label)
                                .font(LiquidGlassTheme.font(size: 8.0))
                                .foregroundColor(active ? LiquidGlassTheme.obsidianBase : LiquidGlassTheme.primaryText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(active ? LiquidGlassTheme.warmGold : Color.white.opacity(0.08))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }

        // 2B. Velocity / Burn-Pace Ring Style (Classic Mode) + VU Peak-Hold Drop Speed Picker
        LiquidGlassCard(tintColor: LiquidGlassTheme.warmGold, tintOpacity: 0.12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("CLASSIC MODE VELOCITY OVERLAY")
                        .font(LiquidGlassTheme.font(size: 9.5))
                        .foregroundColor(LiquidGlassTheme.primaryText)
                    Spacer()
                    if viewModel.gaugeClusterMode != .classic {
                        Text("APPLIES TO CLASSIC")
                            .font(LiquidGlassTheme.font(size: 7.2))
                            .foregroundColor(LiquidGlassTheme.mutedText)
                    }
                }

                Text(viewModel.paceVisualStyle.caption)
                    .font(LiquidGlassTheme.font(size: 7.5))
                    .foregroundColor(LiquidGlassTheme.secondaryText)

                HStack(spacing: 6) {
                    ForEach(PaceVisualStyle.allCases, id: \.rawValue) { style in
                        let active = viewModel.paceVisualStyle == style
                        Button(action: {
                            viewModel.setPaceStyle(style)
                        }) {
                            Text(style.label)
                                .font(LiquidGlassTheme.font(size: 8))
                                .foregroundColor(active ? LiquidGlassTheme.obsidianBase : LiquidGlassTheme.primaryText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(active ? LiquidGlassTheme.warmGold : Color.white.opacity(0.08))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider().background(Color.white.opacity(0.1))

                HStack {
                    Text("VU PEAK-HOLD DROP SPEED")
                        .font(LiquidGlassTheme.font(size: 8.5))
                        .foregroundColor(LiquidGlassTheme.secondaryText)
                    Spacer()
                    let curOpt = VUPeakDecayOption(rawValue: viewModel.vuPeakDecayMinutes) ?? .hour1
                    Text(curOpt.badge)
                        .font(LiquidGlassTheme.font(size: 7.5))
                        .foregroundColor(LiquidGlassTheme.warmGold)
                }

                Text("How slowly the VU limit line retracts back down toward the live inner burn ring after a burst.")
                    .font(LiquidGlassTheme.font(size: 7.2))
                    .foregroundColor(LiquidGlassTheme.mutedText)

                HStack(spacing: 6) {
                    ForEach(VUPeakDecayOption.allCases, id: \.rawValue) { opt in
                        let active = viewModel.vuPeakDecayMinutes == opt.rawValue
                        Button(action: {
                            viewModel.setVUPeakDecay(opt.rawValue)
                        }) {
                            Text(opt.label)
                                .font(LiquidGlassTheme.font(size: 8))
                                .foregroundColor(active ? LiquidGlassTheme.obsidianBase : LiquidGlassTheme.primaryText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(active ? LiquidGlassTheme.electricCyan : Color.white.opacity(0.08))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }

        // 3. Desktop Floating HUD Orientation
        LiquidGlassCard(tintColor: LiquidGlassTheme.electricBlue, tintOpacity: 0.12) {
            VStack(alignment: .leading, spacing: 8) {
                Text("DESKTOP FLOATING HUD ORIENTATION")
                    .font(LiquidGlassTheme.font(size: 9.5))
                    .foregroundColor(LiquidGlassTheme.primaryText)

                HStack(spacing: 8) {
                    ForEach(HUDLayoutMode.allCases, id: \.self) { mode in
                        let active = viewModel.hudLayoutMode == mode && viewModel.showFloatingHUD
                        Button(action: {
                            viewModel.setLayoutMode(mode)
                        }) {
                            Text(mode.label)
                                .font(LiquidGlassTheme.font(size: 8))
                                .foregroundColor(active ? LiquidGlassTheme.obsidianBase : LiquidGlassTheme.primaryText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule()
                                        .fill(active ? LiquidGlassTheme.electricCyan : Color.white.opacity(0.08))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Divider().background(Color.white.opacity(0.1))

                Text("HUD VISIBLE SECTIONS (SHOW / HIDE)")
                    .font(LiquidGlassTheme.font(size: 8.5))
                    .foregroundColor(LiquidGlassTheme.secondaryText)

                HStack(spacing: 8) {
                    Button(action: { viewModel.toggleAntigravityExpanded() }) {
                        HStack(spacing: 5) {
                            Image(systemName: viewModel.isAntigravityExpanded ? "eye.fill" : "eye.slash")
                                .font(.system(size: 8.5, weight: .bold))
                            Text("GEMINI: \(viewModel.isAntigravityExpanded ? "ON" : "OFF")")
                                .font(LiquidGlassTheme.font(size: 8))
                        }
                        .foregroundColor(viewModel.isAntigravityExpanded ? LiquidGlassTheme.obsidianBase : LiquidGlassTheme.primaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(viewModel.isAntigravityExpanded ? LiquidGlassTheme.electricCyan : Color.white.opacity(0.08))
                        )
                    }
                    .buttonStyle(.plain)

                    Button(action: { viewModel.toggleClaudeExpanded() }) {
                        HStack(spacing: 5) {
                            Image(systemName: viewModel.isClaudeExpanded ? "eye.fill" : "eye.slash")
                                .font(.system(size: 8.5, weight: .bold))
                            Text("CLAUDE: \(viewModel.isClaudeExpanded ? "ON" : "OFF")")
                                .font(LiquidGlassTheme.font(size: 8))
                        }
                        .foregroundColor(viewModel.isClaudeExpanded ? LiquidGlassTheme.obsidianBase : LiquidGlassTheme.primaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(viewModel.isClaudeExpanded ? LiquidGlassTheme.claudeTerracotta : Color.white.opacity(0.08))
                        )
                    }
                    .buttonStyle(.plain)
                }

                Divider().background(Color.white.opacity(0.1))

                HStack {
                    Text("GEMINI CHAT TRACKING (HEADLESS WEB)")
                        .font(LiquidGlassTheme.font(size: 8.5))
                        .foregroundColor(LiquidGlassTheme.secondaryText)
                    Spacer()
                    let isWebAuthed = p.geminiUsage.geminiWebGauge.webSignedIn == true
                    Text(viewModel.isGeminiChatExpanded ? (isWebAuthed ? "HEADLESS ACTIVE" : "SIGN IN NEEDED") : "DISABLED")
                        .font(LiquidGlassTheme.font(size: 7.4))
                        .foregroundColor(viewModel.isGeminiChatExpanded ? (isWebAuthed ? LiquidGlassTheme.emeraldGreen : LiquidGlassTheme.warmGold) : LiquidGlassTheme.mutedText)
                }

                Text("Sign into gemini.google.com/usage once, then polls 100% headlessly in the background (zero visible windows, zero Accessibility permissions).")
                    .font(LiquidGlassTheme.font(size: 7.2))
                    .foregroundColor(LiquidGlassTheme.mutedText)
                    .fixedSize(horizontal: false, vertical: true)

                Button(action: { viewModel.toggleGeminiChatExpanded() }) {
                    HStack(spacing: 5) {
                        Image(systemName: viewModel.isGeminiChatExpanded ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 8.5, weight: .bold))
                        Text("TRACK GEMINI CHAT USAGE: \(viewModel.isGeminiChatExpanded ? "ON" : "OFF")")
                            .font(LiquidGlassTheme.font(size: 8))
                    }
                    .foregroundColor(viewModel.isGeminiChatExpanded ? LiquidGlassTheme.obsidianBase : LiquidGlassTheme.primaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(viewModel.isGeminiChatExpanded ? LiquidGlassTheme.electricBlue : Color.white.opacity(0.08))
                    )
                }
                .buttonStyle(.plain)

                HStack(spacing: 8) {
                    Button(action: { viewModel.openGeminiWebSignIn() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "person.badge.key.fill")
                                .font(.system(size: 8.0, weight: .bold))
                            Text("SIGN IN TO GEMINI WEB")
                                .font(LiquidGlassTheme.font(size: 7.6))
                        }
                        .foregroundColor(LiquidGlassTheme.obsidianBase)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(LiquidGlassTheme.warmGold))
                    }
                    .buttonStyle(.plain)

                    Button(action: { viewModel.syncGeminiChatNow() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 8.0, weight: .bold))
                            Text(viewModel.isSyncingGeminiChat ? "SYNCING…" : "SAVE & SYNC")
                                .font(LiquidGlassTheme.font(size: 7.6))
                        }
                        .foregroundColor(LiquidGlassTheme.electricCyan)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Color.white.opacity(0.10)))
                    }
                    .buttonStyle(.plain)
                }

                Divider().background(Color.white.opacity(0.1))

                HStack {
                    Text("ANDROID COMPANION & CLOUD SYNC")
                        .font(LiquidGlassTheme.font(size: 8.5))
                        .foregroundColor(LiquidGlassTheme.secondaryText)
                    Spacer()
                    Text(viewModel.cloudSyncEnabled ? "FIRESTORE LIVE" : "PAUSED")
                        .font(LiquidGlassTheme.font(size: 7.4))
                        .foregroundColor(viewModel.cloudSyncEnabled ? LiquidGlassTheme.emeraldGreen : LiquidGlassTheme.mutedText)
                }

                Text("Syncs Mac snapshots via private Firebase Auth UID + optional direct Gemini Models token so Android updates even when Mac sleeps.")
                    .font(LiquidGlassTheme.font(size: 7.2))
                    .foregroundColor(LiquidGlassTheme.mutedText)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Button(action: { viewModel.toggleCloudSyncEnabled() }) {
                        HStack(spacing: 4) {
                            Image(systemName: viewModel.cloudSyncEnabled ? "icloud.fill" : "icloud.slash")
                                .font(.system(size: 8.0, weight: .bold))
                            Text("CLOUD SYNC: \(viewModel.cloudSyncEnabled ? "ON" : "OFF")")
                                .font(LiquidGlassTheme.font(size: 7.5))
                        }
                        .foregroundColor(viewModel.cloudSyncEnabled ? LiquidGlassTheme.obsidianBase : LiquidGlassTheme.primaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(viewModel.cloudSyncEnabled ? LiquidGlassTheme.emeraldGreen : Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)

                    Button(action: { viewModel.androidPairIncludeOfflineAgy.toggle() }) {
                        HStack(spacing: 4) {
                            Image(systemName: viewModel.androidPairIncludeOfflineAgy ? "bolt.fill" : "bolt.slash")
                                .font(.system(size: 8.0, weight: .bold))
                            Text("MAC-OFF GEMINI: \(viewModel.androidPairIncludeOfflineAgy ? "ON" : "OFF")")
                                .font(LiquidGlassTheme.font(size: 7.5))
                        }
                        .foregroundColor(viewModel.androidPairIncludeOfflineAgy ? LiquidGlassTheme.obsidianBase : LiquidGlassTheme.primaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(viewModel.androidPairIncludeOfflineAgy ? LiquidGlassTheme.electricCyan : Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 8) {
                    Button(action: { viewModel.generateAndroidPairingInfo(rotate: false) }) {
                        HStack(spacing: 5) {
                            Image(systemName: "qrcode")
                                .font(.system(size: 8.5, weight: .bold))
                            Text(viewModel.isGeneratingPairingQR ? "GENERATING…" : (viewModel.androidPairingURI == nil ? "PAIR ANDROID PHONE" : "REFRESH PAIR QR"))
                                .font(LiquidGlassTheme.font(size: 7.8))
                        }
                        .foregroundColor(LiquidGlassTheme.obsidianBase)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(LiquidGlassTheme.warmGold))
                    }
                    .buttonStyle(.plain)

                    Button(action: { viewModel.toggleApkLanServer() }) {
                        HStack(spacing: 4) {
                            Image(systemName: viewModel.apkShareURL != nil ? "stop.circle.fill" : "iphone.and.arrow.forward")
                                .font(.system(size: 8.0, weight: .bold))
                            Text(viewModel.apkShareURL != nil ? "STOP APK SERVER" : (viewModel.isStartingApkServer ? "STARTING…" : "GET APK QR"))
                                .font(LiquidGlassTheme.font(size: 7.4))
                        }
                        .foregroundColor(viewModel.apkShareURL != nil ? LiquidGlassTheme.obsidianBase : LiquidGlassTheme.electricCyan)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(viewModel.apkShareURL != nil ? LiquidGlassTheme.coralRed : Color.white.opacity(0.10)))
                    }
                    .buttonStyle(.plain)

                    Button(action: { viewModel.revealApkInFinder() }) {
                        Image(systemName: "folder.fill")
                            .font(.system(size: 8.5, weight: .bold))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Color.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                    .help("Reveal Agentic-Telemetry.apk in Finder")
                }

                if let apkUrl = viewModel.apkShareURL {
                    VStack(spacing: 6) {
                        Text("SCAN WITH PHONE CAMERA TO DOWNLOAD APK (SAME WI-FI · 10M TIMEOUT)")
                            .font(LiquidGlassTheme.font(size: 7.0))
                            .foregroundColor(LiquidGlassTheme.electricCyan)
                            .multilineTextAlignment(.center)

                        if let qrApk = viewModel.qrNSImage(from: apkUrl) {
                            Image(nsImage: qrApk)
                                .interpolation(.none)
                                .resizable()
                                .frame(width: 132, height: 132)
                                .padding(8)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                        }

                        Text(apkUrl)
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundColor(LiquidGlassTheme.secondaryText)
                            .textSelection(.enabled)
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.05)))
                }

                if let err = viewModel.androidPairError {
                    Text(err)
                        .font(LiquidGlassTheme.font(size: 7.2))
                        .foregroundColor(LiquidGlassTheme.coralRed)
                }

                if let uri = viewModel.androidPairingURI {
                    VStack(spacing: 8) {
                        if let qrImg = viewModel.qrNSImage(from: uri) {
                            Image(nsImage: qrImg)
                                .interpolation(.none)
                                .resizable()
                                .frame(width: 140, height: 140)
                                .padding(8)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                        }

                        HStack(spacing: 8) {
                            Button(action: { viewModel.copyAndroidPairingURI() }) {
                                HStack(spacing: 4) {
                                    Image(systemName: viewModel.androidPairCopied ? "checkmark" : "doc.on.doc")
                                        .font(.system(size: 8.0, weight: .bold))
                                    Text(viewModel.androidPairCopied ? "COPIED LINK" : "COPY PAIR LINK")
                                        .font(LiquidGlassTheme.font(size: 7.5))
                                }
                                .foregroundColor(LiquidGlassTheme.obsidianBase)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(LiquidGlassTheme.electricCyan))
                            }
                            .buttonStyle(.plain)

                            Button(action: { viewModel.generateAndroidPairingInfo(rotate: true) }) {
                                Text("ROTATE KEY")
                                    .font(LiquidGlassTheme.font(size: 7.5))
                                    .foregroundColor(LiquidGlassTheme.sunsetOrange)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(Color.white.opacity(0.08)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(10)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.05)))
                }
            }
        }
    }

    // MARK: - Footer Bar
    private var footerBar: some View {
        HStack {
            Text("UPDATED: \(viewModel.payload?.generatedAt ?? "...")")
                .font(LiquidGlassTheme.font(size: 7.5))
                .foregroundColor(LiquidGlassTheme.mutedText)

            Spacer()

            Button(action: {
                NSApplication.shared.terminate(nil)
            }) {
                Text("QUIT")
                    .font(LiquidGlassTheme.font(size: 8))
                    .foregroundColor(LiquidGlassTheme.secondaryText)
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private func statMetricRow(label: String, value: String, valueColor: Color = LiquidGlassTheme.primaryText) -> some View {
        HStack {
            Text(label)
                .font(LiquidGlassTheme.font(size: 7.5))
                .foregroundColor(LiquidGlassTheme.secondaryText)
            Spacer()
            Text(value)
                .font(LiquidGlassTheme.font(size: 8.5))
                .foregroundColor(valueColor)
        }
    }
}
