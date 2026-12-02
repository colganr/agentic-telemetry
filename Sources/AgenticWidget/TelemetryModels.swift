import Foundation

struct TelemetryPayload: Codable {
    let generatedAt: String
    let generatedAtEpoch: Int
    let subscription: String
    let config: WidgetConfig
    let geminiUsage: GeminiUsage
    let cloudLedger: CloudLedger
    let arbitrageAlert: String?
    let claudePreview: ClaudePreview
    let claudeUsage: ClaudeUsage?

    enum CodingKeys: String, CodingKey {
        case generatedAt = "generated_at"
        case generatedAtEpoch = "generated_at_epoch"
        case subscription
        case config
        case geminiUsage = "gemini_usage"
        case cloudLedger = "cloud_ledger"
        case arbitrageAlert = "arbitrage_alert"
        case claudePreview = "claude_preview"
        case claudeUsage = "claude_usage"
    }
}

struct ClaudeUsage: Codable {
    let quotaSource: String?
    let subscriptionType: String?
    let authExpired: Bool?
    let fiveHourGauge: FiveHourGauge
    let weeklyGauge: WeeklyGauge

    enum CodingKeys: String, CodingKey {
        case quotaSource = "quota_source"
        case subscriptionType = "subscription_type"
        case authExpired = "auth_expired"
        case fiveHourGauge = "five_hour_gauge"
        case weeklyGauge = "weekly_gauge"
    }
}

struct WidgetConfig: Codable {
    var subscriptionTier: String
    var fiveHourTurnBudget: Int
    var weeklyTurnBudget: Int
    var fiveHourWebPromptBudget: Int
    var weeklyWebPromptBudget: Int
    var geminiWeb5hManualPrompts: Int
    var geminiWeb7dManualPrompts: Int
    var refreshIntervalSeconds: Int
    var cloudSyncTtlSeconds: Int
    var cloudSyncEnabled: Bool?
    var showFloatingHudOnLaunch: Bool
    var hudLayoutMode: String?
    var paceVisualStyle: String?
    var gaugeClusterMode: String?
    var hudCompactMode: Bool?
    var hudShowAntigravity: Bool?
    var hudShowGeminiChat: Bool?
    var hudShowClaude: Bool?
    var vuPeakDecayMinutes: Int?

    enum CodingKeys: String, CodingKey {
        case subscriptionTier = "subscription_tier"
        case fiveHourTurnBudget = "five_hour_turn_budget"
        case weeklyTurnBudget = "weekly_turn_budget"
        case fiveHourWebPromptBudget = "five_hour_web_prompt_budget"
        case weeklyWebPromptBudget = "weekly_web_prompt_budget"
        case geminiWeb5hManualPrompts = "gemini_web_5h_manual_prompts"
        case geminiWeb7dManualPrompts = "gemini_web_7d_manual_prompts"
        case refreshIntervalSeconds = "refresh_interval_seconds"
        case cloudSyncTtlSeconds = "cloud_sync_ttl_seconds"
        case cloudSyncEnabled = "cloud_sync_enabled"
        case showFloatingHudOnLaunch = "show_floating_hud_on_launch"
        case hudLayoutMode = "hud_layout_mode"
        case paceVisualStyle = "pace_visual_style"
        case gaugeClusterMode = "gauge_cluster_mode"
        case hudCompactMode = "hud_compact_mode"
        case hudShowAntigravity = "hud_show_antigravity"
        case hudShowGeminiChat = "hud_show_gemini_chat"
        case hudShowClaude = "hud_show_claude"
        case vuPeakDecayMinutes = "vu_peak_decay_minutes"
    }
}

struct GeminiUsage: Codable {
    let quotaSource: String?
    let windows: [String: WindowMetrics]
    let fiveHourGauge: FiveHourGauge
    let weeklyGauge: WeeklyGauge
    let geminiWebGauge: GeminiWebGauge
    let models5h: [ModelBreakdown]
    let models7d: [ModelBreakdown]
    let byDay: [DailyTrend]
    let sparkline24h: [Int]

    enum CodingKeys: String, CodingKey {
        case quotaSource = "quota_source"
        case windows
        case fiveHourGauge = "five_hour_gauge"
        case weeklyGauge = "weekly_gauge"
        case geminiWebGauge = "gemini_web_gauge"
        case models5h = "models_5h"
        case models7d = "models_7d"
        case byDay = "by_day"
        case sparkline24h = "sparkline_24h"
    }
}

struct WindowMetrics: Codable {
    let turns: Int
    let userPrompts: Int
    let mediaReads: Int
    let imageTurnEquiv: Int
    let inputTokens: Int
    let cacheReadTokens: Int
    let outputTokens: Int
    let totalTokens: Int

    enum CodingKeys: String, CodingKey {
        case turns
        case userPrompts = "user_prompts"
        case mediaReads = "media_reads"
        case imageTurnEquiv = "image_turn_equiv"
        case inputTokens = "input_tokens"
        case cacheReadTokens = "cache_read_tokens"
        case outputTokens = "output_tokens"
        case totalTokens = "total_tokens"
    }
}

struct FiveHourGauge: Codable {
    let usedTurns: Int
    let budgetTurns: Int
    let remainingTurns: Int
    let usedPct: Double
    let remainingPct: Double
    let userPrompts: Int
    let mediaReads: Int
    let imageTurnEquiv: Int
    let totalTokens: Int
    let nextTurnRolloffSeconds: Int
    let fullWindowResetSeconds: Int
    let burnPctPerHour: Double?
    let sustainablePctPerHour: Double?
    let paceRatio: Double?
    let peakPaceRatio: Double?
    let etaExhaustionSeconds: Int?
    let projectedRemAtResetPct: Double?
    let willExhaustBeforeReset: Bool?

    enum CodingKeys: String, CodingKey {
        case usedTurns = "used_turns"
        case budgetTurns = "budget_turns"
        case remainingTurns = "remaining_turns"
        case usedPct = "used_pct"
        case remainingPct = "remaining_pct"
        case userPrompts = "user_prompts"
        case mediaReads = "media_reads"
        case imageTurnEquiv = "image_turn_equiv"
        case totalTokens = "total_tokens"
        case nextTurnRolloffSeconds = "next_turn_rolloff_seconds"
        case fullWindowResetSeconds = "full_window_reset_seconds"
        case burnPctPerHour = "burn_pct_per_hour"
        case sustainablePctPerHour = "sustainable_pct_per_hour"
        case paceRatio = "pace_ratio"
        case peakPaceRatio = "peak_pace_ratio"
        case etaExhaustionSeconds = "eta_exhaustion_seconds"
        case projectedRemAtResetPct = "projected_rem_at_reset_pct"
        case willExhaustBeforeReset = "will_exhaust_before_reset"
    }
}

struct WeeklyGauge: Codable {
    let usedTurns: Int
    let budgetTurns: Int
    let remainingTurns: Int
    let usedPct: Double
    let remainingPct: Double
    let userPrompts: Int
    let mediaReads: Int
    let imageTurnEquiv: Int
    let totalTokens: Int
    let resetSeconds: Int?
    let resetTimeIso: String?
    let burnPctPerHour: Double?
    let burnPctPerDay: Double?
    let sustainablePctPerDay: Double?
    let paceRatio: Double?
    let peakPaceRatio: Double?
    let etaExhaustionSeconds: Int?
    let projectedRemAtResetPct: Double?
    let willExhaustBeforeReset: Bool?

    enum CodingKeys: String, CodingKey {
        case usedTurns = "used_turns"
        case budgetTurns = "budget_turns"
        case remainingTurns = "remaining_turns"
        case usedPct = "used_pct"
        case remainingPct = "remaining_pct"
        case userPrompts = "user_prompts"
        case mediaReads = "media_reads"
        case imageTurnEquiv = "image_turn_equiv"
        case totalTokens = "total_tokens"
        case resetSeconds = "reset_seconds"
        case resetTimeIso = "reset_time_iso"
        case burnPctPerHour = "burn_pct_per_hour"
        case burnPctPerDay = "burn_pct_per_day"
        case sustainablePctPerDay = "sustainable_pct_per_day"
        case paceRatio = "pace_ratio"
        case peakPaceRatio = "peak_pace_ratio"
        case etaExhaustionSeconds = "eta_exhaustion_seconds"
        case projectedRemAtResetPct = "projected_rem_at_reset_pct"
        case willExhaustBeforeReset = "will_exhaust_before_reset"
    }
}

struct GeminiWebGauge: Codable {
    let source: String?
    let webSignedIn: Bool?
    let signinChromePid: Int?
    let axTrusted: Bool?
    let geminiAppRunning: Bool?
    let isStale: Bool?
    let syncBadge: String?
    let updatedLabel: String?
    let fiveHourUsed: Int
    let fiveHourBudget: Int
    let fiveHourRemaining: Int
    let fiveHourUsedPct: Double?
    let fiveHourRemainingPct: Double
    let fiveHourResetLabel: String?
    let fiveHourResetSeconds: Int?
    let fiveHourBurnPctPerHour: Double?
    let fiveHourPaceRatio: Double?
    let fiveHourPeakPaceRatio: Double?
    let fiveHourEtaSeconds: Int?
    let fiveHourProjectedRemPct: Double?
    let fiveHourWillExhaust: Bool?
    let weeklyUsed: Int
    let weeklyBudget: Int
    let weeklyRemaining: Int
    let weeklyUsedPct: Double?
    let weeklyRemainingPct: Double
    let weeklyResetLabel: String?
    let weeklyResetSeconds: Int?

    enum CodingKeys: String, CodingKey {
        case source
        case webSignedIn = "web_signed_in"
        case signinChromePid = "signin_chrome_pid"
        case axTrusted = "ax_trusted"
        case geminiAppRunning = "gemini_app_running"
        case isStale = "is_stale"
        case syncBadge = "sync_badge"
        case updatedLabel = "updated_label"
        case fiveHourUsed = "five_hour_used"
        case fiveHourBudget = "five_hour_budget"
        case fiveHourRemaining = "five_hour_remaining"
        case fiveHourUsedPct = "five_hour_used_pct"
        case fiveHourRemainingPct = "five_hour_remaining_pct"
        case fiveHourResetLabel = "five_hour_reset_label"
        case fiveHourResetSeconds = "five_hour_reset_seconds"
        case fiveHourBurnPctPerHour = "five_hour_burn_pct_per_hour"
        case fiveHourPaceRatio = "five_hour_pace_ratio"
        case fiveHourPeakPaceRatio = "five_hour_peak_pace_ratio"
        case fiveHourEtaSeconds = "five_hour_eta_seconds"
        case fiveHourProjectedRemPct = "five_hour_projected_rem_pct"
        case fiveHourWillExhaust = "five_hour_will_exhaust"
        case weeklyUsed = "weekly_used"
        case weeklyBudget = "weekly_budget"
        case weeklyRemaining = "weekly_remaining"
        case weeklyUsedPct = "weekly_used_pct"
        case weeklyRemainingPct = "weekly_remaining_pct"
        case weeklyResetLabel = "weekly_reset_label"
        case weeklyResetSeconds = "weekly_reset_seconds"
    }
}

struct ModelBreakdown: Codable, Identifiable {
    var id: String { model }
    let model: String
    let turns: Int
    let inputTokens: Int
    let outputTokens: Int
    let totalTokens: Int

    enum CodingKeys: String, CodingKey {
        case model
        case turns
        case inputTokens = "input_tokens"
        case outputTokens = "output_tokens"
        case totalTokens = "total_tokens"
    }
}

struct DailyTrend: Codable, Identifiable {
    var id: String { date }
    let date: String
    let turns: Int
    let userPrompts: Int
    let mediaReads: Int
    let imageTurnEquiv: Int
    let totalTokens: Int
    let apiSpendUsd: Double

    enum CodingKeys: String, CodingKey {
        case date
        case turns
        case userPrompts = "user_prompts"
        case mediaReads = "media_reads"
        case imageTurnEquiv = "image_turn_equiv"
        case totalTokens = "total_tokens"
        case apiSpendUsd = "api_spend_usd"
    }
}

struct CloudLedger: Codable {
    let syncStatus: String
    let gcpAccount: String
    let gcpProject: String
    let latestExportUtc: String
    let latestUsageEndUtc: String
    let totalLiveRemainingUsd: Double
    let totalSettledRemainingUsd: Double
    let totalInitialUsd: Double
    let settledBqUsedUsd: Double
    let unsettledLiveUsd: Double
    let gdpMonthlyRemainingUsd: Double
    let gdpMonthlyInitialUsd: Double
    let prepayRemainingUsd: Double?
    let prepayDepositedUsd: Double?
    let prepayUsedWithTaxUsd: Double?
    let prepayTaxRatePct: Double?
    let aiStudioTotalRemainingUsd: Double?
    let freeTrialRemainingUsd: Double
    let freeTrialInitialUsd: Double
    let daysToFreeTrialExpiry: Int
    let daysToNextGdpGrant: Int
    let targetDailyBurnGdpUsd: Double
    let targetDailyBurnAllUsd: Double
    let flowWebClipsThisMonth: Int
    let grants: [CreditGrant]
    let unsettledByModel: [UnsettledModelSpend]
    let recentTransactions: [LedgerTransaction]
    let liveMonitoringCalls: [LiveMonitoringCall]

    var aiStudioAvailableUsd: Double {
        aiStudioTotalRemainingUsd ?? (gdpMonthlyRemainingUsd + (prepayRemainingUsd ?? 0.0))
    }

    enum CodingKeys: String, CodingKey {
        case syncStatus = "sync_status"
        case gcpAccount = "gcp_account"
        case gcpProject = "gcp_project"
        case latestExportUtc = "latest_export_utc"
        case latestUsageEndUtc = "latest_usage_end_utc"
        case totalLiveRemainingUsd = "total_live_remaining_usd"
        case totalSettledRemainingUsd = "total_settled_remaining_usd"
        case totalInitialUsd = "total_initial_usd"
        case settledBqUsedUsd = "settled_bq_used_usd"
        case unsettledLiveUsd = "unsettled_live_usd"
        case gdpMonthlyRemainingUsd = "gdp_monthly_remaining_usd"
        case gdpMonthlyInitialUsd = "gdp_monthly_initial_usd"
        case prepayRemainingUsd = "prepay_remaining_usd"
        case prepayDepositedUsd = "prepay_deposited_usd"
        case prepayUsedWithTaxUsd = "prepay_used_with_tax_usd"
        case prepayTaxRatePct = "prepay_tax_rate_pct"
        case aiStudioTotalRemainingUsd = "ai_studio_total_remaining_usd"
        case freeTrialRemainingUsd = "free_trial_remaining_usd"
        case freeTrialInitialUsd = "free_trial_initial_usd"
        case daysToFreeTrialExpiry = "days_to_free_trial_expiry"
        case daysToNextGdpGrant = "days_to_next_gdp_grant"
        case targetDailyBurnGdpUsd = "target_daily_burn_gdp_usd"
        case targetDailyBurnAllUsd = "target_daily_burn_all_usd"
        case flowWebClipsThisMonth = "flow_web_clips_this_month"
        case grants
        case unsettledByModel = "unsettled_by_model"
        case recentTransactions = "recent_transactions"
        case liveMonitoringCalls = "live_monitoring_calls"
    }
}

struct CreditGrant: Codable, Identifiable {
    var id: String { creditId }
    let creditName: String
    let creditId: String
    let type: String?
    let issuedDate: String
    let expiresDate: String
    let initialUsd: Double
    let remainingUsd: Double
    let settledRemainingUsd: Double?

    enum CodingKeys: String, CodingKey {
        case creditName = "credit_name"
        case creditId = "credit_id"
        case type
        case issuedDate = "issued_date"
        case expiresDate = "expires_date"
        case initialUsd = "initial_usd"
        case remainingUsd = "remaining_usd"
        case settledRemainingUsd = "settled_remaining_usd"
    }
}

struct UnsettledModelSpend: Codable, Identifiable {
    var id: String { model }
    let model: String
    let calls: Int
    let usd: Double
    let vidTok: Int
    let imgTok: Int
    let txtTok: Int
    let inTok: Int

    enum CodingKeys: String, CodingKey {
        case model
        case calls
        case usd
        case vidTok = "vid_tok"
        case imgTok = "img_tok"
        case txtTok = "txt_tok"
        case inTok = "in_tok"
    }
}

struct LedgerTransaction: Codable, Identifiable {
    var id: String { "\(timestamp)-\(item)-\(costUsd)" }
    let timestamp: String
    let item: String
    let units: Double
    let costUsd: Double
    let note: String

    enum CodingKeys: String, CodingKey {
        case timestamp
        case item
        case units
        case costUsd = "cost_usd"
        case note
    }
}

struct LiveMonitoringCall: Codable, Identifiable {
    var id: String { "\(utc)-\(model)-\(costUsd)" }
    let utc: String
    let local: String
    let model: String
    let count: Int
    let latencyS: Double
    let costUsd: Double
    let detail: String
    let settled: Bool

    enum CodingKeys: String, CodingKey {
        case utc
        case local
        case model
        case count
        case latencyS = "latency_s"
        case costUsd = "cost_usd"
        case detail
        case settled
    }
}

struct ClaudePreview: Codable {
    let installed: Bool
    let status: String
    let localSessionsDetected: Int
    let agy3p5hRemainingPct: Double?
    let agy3pWeeklyRemainingPct: Double?
    let agy3p5hResetSeconds: Int?
    let agy3pWeeklyResetSeconds: Int?

    enum CodingKeys: String, CodingKey {
        case installed
        case status
        case localSessionsDetected = "local_sessions_detected"
        case agy3p5hRemainingPct = "agy_3p_5h_remaining_pct"
        case agy3pWeeklyRemainingPct = "agy_3p_weekly_remaining_pct"
        case agy3p5hResetSeconds = "agy_3p_5h_reset_seconds"
        case agy3pWeeklyResetSeconds = "agy_3p_weekly_reset_seconds"
    }
}
