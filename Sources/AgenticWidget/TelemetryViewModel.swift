import Foundation
import SwiftUI
import Combine
import ApplicationServices
import CoreImage
import CoreImage.CIFilterBuiltins

enum HUDLayoutMode: String, CaseIterable {
    case horizontal = "horizontal"
    case vertical = "vertical"
    case compact = "compact"

    var label: String {
        switch self {
        case .horizontal: return "WIDE HUD"
        case .vertical: return "VERTICAL TOWER"
        case .compact: return "COMPACT PILL"
        }
    }

    var windowSize: NSSize {
        switch self {
        case .horizontal: return NSSize(width: 365, height: 188)
        case .vertical: return NSSize(width: 206, height: 416)
        case .compact: return NSSize(width: 325, height: 48)
        }
    }

    func nextMode() -> HUDLayoutMode {
        switch self {
        case .horizontal: return .vertical
        case .vertical: return .compact
        case .compact: return .horizontal
        }
    }
}

enum PaceVisualStyle: String, CaseIterable {
    case dualRing = "dual_ring"
    case ghostArc = "ghost_arc"
    case runwayBar = "runway_bar"

    var label: String {
        switch self {
        case .dualRing: return "INNER RING"
        case .ghostArc: return "GHOST ARC"
        case .runwayBar: return "RUNWAY BAR"
        }
    }

    var caption: String {
        switch self {
        case .dualRing: return "Concentric inner burn ring + studio VU peak-hold limit line that pushes up & slowly retracts"
        case .ghostArc: return "Shows bright survivor arc at reset vs dimmed projected burn zone"
        case .runwayBar: return "Single outer ring + horizontal burn bar with studio VU peak-hold limit line"
        }
    }
}

enum GaugeClusterMode: String, CaseIterable {
    case classic = "classic"
    case chronoZone = "chrono_zone"
    case paceVector = "pace_vector"
    case dualRimLeft = "tank_countdown"
    case daytonaCoupled = "daytona_coupled"

    var label: String {
        switch self {
        case .classic: return "CLASSIC"
        case .chronoZone: return "EX 1"
        case .paceVector: return "EX 2"
        case .dualRimLeft: return "EX 3"
        case .daytonaCoupled: return "EX 4"
        }
    }

    var badge: String {
        switch self {
        case .classic: return "CLASSIC (% LEFT)"
        case .chronoZone: return "360/270 · EX 1 ZONE"
        case .paceVector: return "360/270 · EX 2 VECTOR"
        case .dualRimLeft: return "360/270 · EX 3 % LEFT"
        case .daytonaCoupled: return "360/270 · EX 4 EMPTY"
        }
    }

    var caption: String {
        switch self {
        case .classic:
            return "Original counter-clockwise % LEFT ring + Classic Inner Ring / Ghost Arc / Runway Bar."
        case .chronoZone:
            return "12:00 ▸ 360° White Clock Needle + solid Green boost cushion (or Red overburn) × 270° GT RPM tach."
        case .paceVector:
            return "12:00 ▸ 360° Clock Bead + segmented Velocity Push Vector driven by a 270° Shift-Light LED RPM tach."
        case .dualRimLeft:
            return "12:00 ▸ Dual Clockwise Timer Rim & Quota Ring (keeps % LEFT in center) × 270° Hashed-Redline tick tach."
        case .daytonaCoupled:
            return "12:00 ▸ Clock Needle + Burn Bead + Amber projected EMPTY stop-bar × 270° GT RPM tach."
        }
    }

    func nextMode() -> GaugeClusterMode {
        let all = Self.allCases
        guard let idx = all.firstIndex(of: self) else { return .classic }
        return all[(idx + 1) % all.count]
    }
}

enum PollIntervalOption: Int, CaseIterable {
    case sec10 = 10
    case sec15 = 15
    case sec30 = 30
    case min1 = 60
    case min2 = 120
    case min5 = 300
    case manual = 0

    var label: String {
        switch self {
        case .sec10: return "10S"
        case .sec15: return "15S"
        case .sec30: return "30S"
        case .min1: return "1M"
        case .min2: return "2M"
        case .min5: return "5M"
        case .manual: return "MANUAL"
        }
    }
}

enum VUPeakDecayOption: Int, CaseIterable {
    case min15 = 15
    case min30 = 30
    case hour1 = 60
    case hour2 = 120
    case hold = 0

    var label: String {
        switch self {
        case .min15: return "15M"
        case .min30: return "30M"
        case .hour1: return "1H"
        case .hour2: return "2H"
        case .hold: return "HOLD"
        }
    }

    var badge: String {
        switch self {
        case .min15: return "15M FAST DROP"
        case .min30: return "30M MED DROP"
        case .hour1: return "1H SLOW DROP"
        case .hour2: return "2H GLACIAL DROP"
        case .hold: return "HOLD UNTIL RESET"
        }
    }
}

enum LaunchAtLoginManager {
    static let label = "io.github.colganr.agentic-telemetry"
    static var plistURL: URL {
        let dir = NSString(string: "~/Library/LaunchAgents").expandingTildeInPath
        return URL(fileURLWithPath: dir).appendingPathComponent("\(label).plist")
    }

    static var resolvedAppBundlePath: String {
        let bundlePath = Bundle.main.bundlePath
        if bundlePath.hasSuffix(".app") && FileManager.default.fileExists(atPath: bundlePath) {
            return bundlePath
        }
        let sysApp = "/Applications/Agentic Telemetry.app"
        if FileManager.default.fileExists(atPath: sysApp) {
            return sysApp
        }
        return NSString(string: "~/Applications/Agentic Telemetry.app").expandingTildeInPath
    }

    static var isEnabled: Bool {
        FileManager.default.fileExists(atPath: plistURL.path)
    }

    @discardableResult
    static func setEnabled(_ enabled: Bool) -> Bool {
        let fm = FileManager.default
        if enabled {
            let launchAgentsDir = plistURL.deletingLastPathComponent()
            try? fm.createDirectory(at: launchAgentsDir, withIntermediateDirectories: true)
            let appPath = resolvedAppBundlePath
            let plistDict: [String: Any] = [
                "Label": label,
                "ProgramArguments": ["/usr/bin/open", "-a", appPath],
                "RunAtLoad": true,
                "KeepAlive": false,
                "LimitLoadToSessionType": "Aqua"
            ]
            if let data = try? PropertyListSerialization.data(fromPropertyList: plistDict, format: .xml, options: 0) {
                do {
                    try data.write(to: plistURL, options: .atomic)
                    return true
                } catch {
                    return false
                }
            }
            return false
        } else {
            let uid = getuid()
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/bin/launchctl")
            proc.arguments = ["bootout", "gui/\(uid)/\(label)"]
            proc.standardOutput = Pipe()
            proc.standardError = Pipe()
            try? proc.run()
            proc.waitUntilExit()
            try? fm.removeItem(at: plistURL)
            return false
        }
    }

    /// Keeps the LaunchAgent path pointed at whichever `.app` bundle is currently running (e.g. after moving to `/Applications`).
    static func refreshTargetIfEnabled() {
        if isEnabled {
            _ = setEnabled(true)
        }
    }
}

@MainActor
final class TelemetryViewModel: ObservableObject {
    @Published var payload: TelemetryPayload?
    @Published var isRefreshing: Bool = false
    @Published var isCloudSyncing: Bool = false
    @Published var lastError: String?
    @Published var showFloatingHUD: Bool = true
    @Published var hudLayoutMode: HUDLayoutMode = .vertical
    @Published var paceVisualStyle: PaceVisualStyle = .dualRing
    @Published var gaugeClusterMode: GaugeClusterMode = .classic
    @Published var isAntigravityExpanded: Bool = true
    @Published var isGeminiChatExpanded: Bool = false
    @Published var isClaudeExpanded: Bool = true
    @Published var pollIntervalSeconds: Int = 60
    @Published var vuPeakDecayMinutes: Int = 60
    @Published var launchAtLogin: Bool = LaunchAtLoginManager.isEnabled
    @Published var selectedTab: DashboardTab = .overview
    @Published var edit5hBudget: String = "800"
    @Published var edit7dBudget: String = "15000"
    @Published var editPrepayAmount: String = "20.00"
    @Published var isHoveringHUD: Bool = false
    @Published var isAccessibilityTrusted: Bool = AXIsProcessTrusted()
    @Published var isSyncingGeminiChat: Bool = false
    @Published var cloudSyncEnabled: Bool = true
    @Published var androidPairIncludeOfflineAgy: Bool = true
    @Published var isGeneratingPairingQR: Bool = false
    @Published var androidPairingURI: String? = nil
    @Published var androidPairUID: String? = nil
    @Published var androidPairCopied: Bool = false
    @Published var androidPairError: String? = nil
    @Published var apkShareURL: String? = nil
    @Published var isStartingApkServer: Bool = false
    private var apkServerProcess: Process? = nil

    private var signInWatchTimer: Timer?
    private var sawSignInWindow: Bool = false
    private var signInWatchTicks: Int = 0

    var currentHUDWindowSize: NSSize {
        switch hudLayoutMode {
        case .compact:
            let w: CGFloat = 392 + (isClaudeExpanded ? 96 : 0)
            return NSSize(width: w, height: 48)
        case .vertical:
            var h: CGFloat = 132 // Header + Cloud Ledger
            if isAntigravityExpanded { h += 204 }
            if isGeminiChatExpanded { h += 132 }
            if isClaudeExpanded { h += 204 }
            return NSSize(width: 214, height: h)
        case .horizontal:
            var h: CGFloat = 136 // Header + top row
            if isAntigravityExpanded { h += 24 }
            if isGeminiChatExpanded { h += 68 }
            if isClaudeExpanded { h += 126 }
            return NSSize(width: 382, height: h)
        }
    }

    enum DashboardTab: String, CaseIterable {
        case overview = "WINDOWS"
        case credits = "LEDGER"
        case activity = "LIVE FEED"
        case settings = "SETTINGS"
    }

    let isDemoMode: Bool = {
        let envVal = (ProcessInfo.processInfo.environment["AGENTIC_DEMO_MODE"] ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        if envVal == "1" || envVal == "true" || envVal == "yes" {
            return true
        }
        return CommandLine.arguments.contains("--demo")
    }()

    private static func findRepoRoot() -> URL? {
        let fm = FileManager.default
        var candidates: [URL] = []
        if let envRoot = ProcessInfo.processInfo.environment["AGENTIC_REPO_DIR"], !envRoot.isEmpty {
            candidates.append(URL(fileURLWithPath: envRoot))
        }
        candidates.append(Bundle.main.bundleURL)
        candidates.append(URL(fileURLWithPath: fm.currentDirectoryPath))

        for start in candidates {
            var cur = start.standardizedFileURL
            for _ in 0..<7 {
                let probe = cur.appendingPathComponent("scripts/telemetry_engine.py").path
                if fm.fileExists(atPath: probe) {
                    return cur
                }
                let parent = cur.deletingLastPathComponent()
                if parent.path == cur.path { break }
                cur = parent
            }
        }
        return nil
    }

    private var timer: Timer?
    private let repoRoot: URL? = TelemetryViewModel.findRepoRoot()
    private let scriptPath: String = {
        let fm = FileManager.default
        if let root = TelemetryViewModel.findRepoRoot() {
            let wsScript = root.appendingPathComponent("scripts/telemetry_engine.py").path
            if fm.fileExists(atPath: wsScript) {
                return wsScript
            }
        }
        if let bundled = Bundle.main.path(forResource: "telemetry_engine", ofType: "py"),
           fm.fileExists(atPath: bundled) {
            return bundled
        }
        return URL(fileURLWithPath: fm.currentDirectoryPath)
            .appendingPathComponent("scripts/telemetry_engine.py").path
    }()
    private let cachePath: String = NSString(string: "~/.gemini/config/agentic_widget_telemetry.json").expandingTildeInPath
    private let pythonBin: String = FileManager.default.fileExists(atPath: "/opt/homebrew/bin/python3")
        ? "/opt/homebrew/bin/python3"
        : "/usr/bin/python3"

    init() {
        LaunchAtLoginManager.refreshTargetIfEnabled()
        self.launchAtLogin = LaunchAtLoginManager.isEnabled
        if isDemoMode {
            loadDemoTelemetrySynchronously()
        } else {
            loadCachedTelemetryImmediately()
        }
        refreshTelemetry(forceCloud: false)
        startPollingTimer()
    }

    func loadDemoTelemetrySynchronously() {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: pythonBin)
        proc.arguments = [scriptPath, "--demo"]
        let outPipe = Pipe()
        proc.standardOutput = outPipe
        proc.standardError = Pipe()
        do {
            try proc.run()
            proc.waitUntilExit()
            let data = outPipe.fileHandleForReading.readDataToEndOfFile()
            if let decoded = try? JSONDecoder().decode(TelemetryPayload.self, from: data) {
                applyPayloadConfig(decoded)
            }
        } catch {
            self.lastError = error.localizedDescription
        }
    }

    func loadCachedTelemetryImmediately() {
        guard FileManager.default.fileExists(atPath: cachePath),
              let data = try? Data(contentsOf: URL(fileURLWithPath: cachePath)),
              let decoded = try? JSONDecoder().decode(TelemetryPayload.self, from: data) else {
            return
        }
        applyPayloadConfig(decoded)
    }

    private func applyPayloadConfig(_ decoded: TelemetryPayload) {
        self.payload = decoded
        self.showFloatingHUD = decoded.config.showFloatingHudOnLaunch
        if let m = decoded.config.hudLayoutMode, let mode = HUDLayoutMode(rawValue: m) {
            self.hudLayoutMode = mode
        } else if decoded.config.hudCompactMode == true {
            self.hudLayoutMode = .compact
        }
        if let ps = decoded.config.paceVisualStyle, let style = PaceVisualStyle(rawValue: ps) {
            self.paceVisualStyle = style
        }
        if let gm = decoded.config.gaugeClusterMode, let gMode = GaugeClusterMode(rawValue: gm) {
            self.gaugeClusterMode = gMode
        }
        if let showAgy = decoded.config.hudShowAntigravity {
            self.isAntigravityExpanded = showAgy
        }
        if let showChat = decoded.config.hudShowGeminiChat {
            self.isGeminiChatExpanded = showChat
        }
        if let showClaude = decoded.config.hudShowClaude {
            self.isClaudeExpanded = showClaude
        }
        if let vuDecay = decoded.config.vuPeakDecayMinutes {
            self.vuPeakDecayMinutes = vuDecay
        }
        if let cs = decoded.config.cloudSyncEnabled {
            self.cloudSyncEnabled = cs
        }
        self.pollIntervalSeconds = decoded.config.refreshIntervalSeconds
        self.edit5hBudget = "\(decoded.config.fiveHourTurnBudget)"
        self.edit7dBudget = "\(decoded.config.weeklyTurnBudget)"
    }

    func setLayoutMode(_ mode: HUDLayoutMode) {
        self.hudLayoutMode = mode
        self.showFloatingHUD = true
        runEngineCommand(extraArgs: ["--set-layout", mode.rawValue])
    }

    func cycleLayoutMode() {
        setLayoutMode(hudLayoutMode.nextMode())
    }

    func setPaceStyle(_ style: PaceVisualStyle) {
        self.paceVisualStyle = style
        runEngineCommand(extraArgs: ["--set-pace-style", style.rawValue])
    }

    func setGaugeClusterMode(_ mode: GaugeClusterMode) {
        self.gaugeClusterMode = mode
        runEngineCommand(extraArgs: ["--set-gauge-mode", mode.rawValue])
    }

    func cycleGaugeClusterMode() {
        setGaugeClusterMode(gaugeClusterMode.nextMode())
    }

    func setVUPeakDecay(_ minutes: Int) {
        self.vuPeakDecayMinutes = minutes
        runEngineCommand(extraArgs: ["--set-vu-decay", "\(minutes)"])
    }

    func toggleAntigravityExpanded() {
        self.isAntigravityExpanded.toggle()
        let val = self.isAntigravityExpanded ? "true" : "false"
        runEngineCommand(extraArgs: ["--set-show-agy", val])
    }

    func toggleGeminiChatExpanded() {
        self.isGeminiChatExpanded.toggle()
        let val = self.isGeminiChatExpanded ? "true" : "false"
        runEngineCommand(extraArgs: ["--set-show-chat", val])
    }

    func toggleClaudeExpanded() {
        self.isClaudeExpanded.toggle()
        let val = self.isClaudeExpanded ? "true" : "false"
        runEngineCommand(extraArgs: ["--set-show-claude", val])
    }

    func setPollInterval(_ seconds: Int) {
        self.pollIntervalSeconds = seconds
        startPollingTimer()
        runEngineCommand(extraArgs: ["--set-poll-interval", "\(seconds)"])
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        self.launchAtLogin = LaunchAtLoginManager.setEnabled(enabled)
    }

    func toggleLaunchAtLogin() {
        setLaunchAtLogin(!launchAtLogin)
    }

    func startPollingTimer() {
        timer?.invalidate()
        timer = nil
        guard pollIntervalSeconds > 0 else { return }
        timer = Timer.scheduledTimer(withTimeInterval: TimeInterval(pollIntervalSeconds), repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshTelemetry(forceCloud: false)
            }
        }
    }

    func refreshTelemetry(forceCloud: Bool = false) {
        if isRefreshing && !forceCloud { return }
        isRefreshing = true
        if forceCloud { isCloudSyncing = true }
        lastError = nil

        let py = pythonBin
        let script = scriptPath
        let demo = isDemoMode
        Task.detached(priority: .userInitiated) {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: py)
            var args = [script]
            if demo {
                args.append("--demo")
            }
            if forceCloud {
                args.append("--force-cloud")
            }
            proc.arguments = args

            let outPipe = Pipe()
            let errPipe = Pipe()
            proc.standardOutput = outPipe
            proc.standardError = errPipe

            do {
                try proc.run()
                proc.waitUntilExit()
                let data = outPipe.fileHandleForReading.readDataToEndOfFile()
                if let decoded = try? JSONDecoder().decode(TelemetryPayload.self, from: data) {
                    await MainActor.run {
                        self.payload = decoded
                        self.isAccessibilityTrusted = AXIsProcessTrusted()
                        self.isRefreshing = false
                        self.isCloudSyncing = false
                    }
                } else {
                    let errStr = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? "Decode error"
                    await MainActor.run {
                        self.lastError = errStr
                        self.isRefreshing = false
                        self.isCloudSyncing = false
                    }
                }
            } catch {
                await MainActor.run {
                    self.lastError = error.localizedDescription
                    self.isRefreshing = false
                    self.isCloudSyncing = false
                }
            }
        }
    }

    func runEngineCommand(extraArgs: [String]) {
        let py = pythonBin
        let script = scriptPath
        let demo = isDemoMode
        Task.detached(priority: .userInitiated) {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: py)
            var args = [script]
            if demo && !extraArgs.contains("--demo") {
                args.append("--demo")
            }
            args.append(contentsOf: extraArgs)
            proc.arguments = args
            let outPipe = Pipe()
            proc.standardOutput = outPipe
            proc.standardError = Pipe()
            try? proc.run()
            proc.waitUntilExit()
            let data = outPipe.fileHandleForReading.readDataToEndOfFile()
            if let decoded = try? JSONDecoder().decode(TelemetryPayload.self, from: data) {
                await MainActor.run {
                    self.payload = decoded
                    self.isAccessibilityTrusted = AXIsProcessTrusted()
                }
            }
        }
    }

    func updateBudgets(fiveHour: Int, weekly: Int) {
        runEngineCommand(extraArgs: ["--set-5h-budget", "\(fiveHour)", "--set-7d-budget", "\(weekly)"])
    }

    func logGeminiWebPrompt(delta: Int = 1) {
        runEngineCommand(extraArgs: ["--log-web-prompt", "\(delta)"])
    }

    func resetGeminiWeb5h() {
        runEngineCommand(extraArgs: ["--reset-web-5h"])
    }

    func addPrepayFunds(amount: Double) {
        guard amount > 0 else { return }
        runEngineCommand(extraArgs: ["--add-prepay", String(format: "%.2f", amount)])
    }

    func syncExactPrepayBalance(balance: Double) {
        guard balance >= 0 else { return }
        runEngineCommand(extraArgs: ["--set-prepay-balance", String(format: "%.2f", balance)])
    }

    func toggleCloudSyncEnabled() {
        let next = !cloudSyncEnabled
        cloudSyncEnabled = next
        runEngineCommand(extraArgs: ["--set-cloud-sync", next ? "true" : "false"])
    }

    func generateAndroidPairingInfo(rotate: Bool = false) {
        guard !isGeneratingPairingQR else { return }
        isGeneratingPairingQR = true
        androidPairError = nil
        androidPairCopied = false
        let py = pythonBin
        let script = scriptPath
        var args = [script, "--pair-android"]
        if androidPairIncludeOfflineAgy {
            args.append("--include-agy-token")
        }
        if rotate {
            args.append("--rotate-android-pair")
        }
        Task.detached(priority: .userInitiated) {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: py)
            proc.arguments = args
            let outPipe = Pipe()
            proc.standardOutput = outPipe
            proc.standardError = Pipe()
            do {
                try proc.run()
                proc.waitUntilExit()
                let data = outPipe.fileHandleForReading.readDataToEndOfFile()
                if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   (obj["status"] as? String) == "ok",
                   let uri = obj["pairing_uri"] as? String {
                    let uid = obj["uid"] as? String
                    await MainActor.run {
                        self.androidPairingURI = uri
                        self.androidPairUID = uid
                        self.isGeneratingPairingQR = false
                    }
                } else {
                    let msg = String(data: data, encoding: .utf8) ?? "Pairing failed"
                    await MainActor.run {
                        self.androidPairError = msg.prefix(120).description
                        self.isGeneratingPairingQR = false
                    }
                }
            } catch {
                await MainActor.run {
                    self.androidPairError = error.localizedDescription
                    self.isGeneratingPairingQR = false
                }
            }
        }
    }

    func copyAndroidPairingURI() {
        guard let uri = androidPairingURI else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(uri, forType: .string)
        androidPairCopied = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            self.androidPairCopied = false
        }
    }

    func qrNSImage(from string: String) -> NSImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        guard let outputImage = filter.outputImage else { return nil }
        let scaled = outputImage.transformed(by: CGAffineTransform(scaleX: 8, y: 8))
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return NSImage(cgImage: cgImage, size: NSSize(width: 148, height: 148))
    }

    private func resolvedApkServerScriptPath() -> String? {
        let fm = FileManager.default
        if let root = repoRoot {
            let ws = root.appendingPathComponent("scripts/apk_lan_server.py").path
            if fm.fileExists(atPath: ws) { return ws }
        }
        if let bundled = Bundle.main.path(forResource: "apk_lan_server", ofType: "py"),
           fm.fileExists(atPath: bundled) {
            return bundled
        }
        return nil
    }

    private func resolvedApkPath() -> String? {
        let fm = FileManager.default
        var candidates: [String] = []
        if let root = repoRoot {
            candidates.append(root.appendingPathComponent("Agentic-Telemetry.apk").path)
            candidates.append(root.appendingPathComponent("dist/Agentic-Telemetry.apk").path)
            candidates.append(root.appendingPathComponent("android/app/build/outputs/apk/release/app-release.apk").path)
            candidates.append(root.appendingPathComponent("android/app/build/outputs/apk/debug/app-debug.apk").path)
        }
        if let bundled = Bundle.main.path(forResource: "Agentic-Telemetry", ofType: "apk") {
            candidates.append(bundled)
        }
        return candidates.first { fm.fileExists(atPath: $0) }
    }

    func toggleApkLanServer() {
        if let proc = apkServerProcess, proc.isRunning {
            proc.terminate()
            apkServerProcess = nil
            apkShareURL = nil
            return
        }
        guard !isStartingApkServer else { return }
        isStartingApkServer = true
        androidPairError = nil

        let py = pythonBin
        guard let serverScript = resolvedApkServerScriptPath() else {
            isStartingApkServer = false
            androidPairError = "Missing scripts/apk_lan_server.py"
            return
        }
        guard let apkPath = resolvedApkPath() else {
            isStartingApkServer = false
            androidPairError = "APK not found. Build Android APK or place Agentic-Telemetry.apk in repo root."
            return
        }

        Task.detached(priority: .userInitiated) {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: py)
            proc.arguments = [serverScript, apkPath, "600"]
            let outPipe = Pipe()
            proc.standardOutput = outPipe
            proc.standardError = Pipe()
            proc.terminationHandler = { _ in
                Task { @MainActor in
                    self.apkServerProcess = nil
                    self.apkShareURL = nil
                }
            }
            do {
                try proc.run()
                let handle = outPipe.fileHandleForReading
                var lineData = Data()
                while true {
                    let ch = handle.readData(ofLength: 1)
                    if ch.isEmpty || ch.first == 10 { break }
                    lineData.append(ch)
                    if lineData.count > 1024 { break }
                }
                if let obj = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any],
                   let url = obj["url"] as? String {
                    await MainActor.run {
                        self.apkServerProcess = proc
                        self.apkShareURL = url
                        self.isStartingApkServer = false
                    }
                } else {
                    proc.terminate()
                    await MainActor.run {
                        self.androidPairError = "Unable to start LAN APK server"
                        self.isStartingApkServer = false
                    }
                }
            } catch {
                await MainActor.run {
                    self.androidPairError = error.localizedDescription
                    self.isStartingApkServer = false
                }
            }
        }
    }

    func revealApkInFinder() {
        if let apkPath = resolvedApkPath() {
            NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: apkPath)])
        } else if let root = repoRoot {
            NSWorkspace.shared.activateFileViewerSelecting([root])
            androidPairError = "APK not found. Build Android APK or place Agentic-Telemetry.apk in repo root."
        } else {
            NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
        }
    }

    func syncGeminiChatNow() {
        signInWatchTimer?.invalidate()
        signInWatchTimer = nil
        sawSignInWindow = false
        isSyncingGeminiChat = true
        let py = pythonBin
        let script = scriptPath
        Task.detached(priority: .userInitiated) {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: py)
            proc.arguments = [script, "--sync-chat"]
            let outPipe = Pipe()
            proc.standardOutput = outPipe
            proc.standardError = Pipe()
            try? proc.run()
            proc.waitUntilExit()
            let data = outPipe.fileHandleForReading.readDataToEndOfFile()
            let decoded = try? JSONDecoder().decode(TelemetryPayload.self, from: data)
            await MainActor.run {
                if let decoded = decoded {
                    self.applyPayloadConfig(decoded)
                }
                self.isSyncingGeminiChat = false
            }
        }
    }

    func openGeminiWebSignIn() {
        self.isGeminiChatExpanded = true
        self.sawSignInWindow = false
        self.signInWatchTicks = 0
        let py = pythonBin
        let script = scriptPath
        Task.detached(priority: .userInitiated) {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: py)
            proc.arguments = [script, "--open-gemini-web-login"]
            let outPipe = Pipe()
            proc.standardOutput = outPipe
            proc.standardError = Pipe()
            try? proc.run()
            proc.waitUntilExit()
            let data = outPipe.fileHandleForReading.readDataToEndOfFile()
            let decoded = try? JSONDecoder().decode(TelemetryPayload.self, from: data)
            await MainActor.run {
                if let decoded = decoded {
                    self.applyPayloadConfig(decoded)
                }
                self.startSignInWindowWatcher()
            }
        }
    }

    func openClaudeCliSignIn() {
        self.isClaudeExpanded = true
        let py = pythonBin
        let script = scriptPath
        Task.detached(priority: .userInitiated) {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: py)
            proc.arguments = [script, "--open-claude-login"]
            proc.standardOutput = Pipe()
            proc.standardError = Pipe()
            try? proc.run()
            proc.waitUntilExit()
        }
        for delay in [5.0, 10.0, 18.0, 28.0, 45.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self = self else { return }
                if self.payload?.claudeUsage?.authExpired == true {
                    self.runEngineCommand(extraArgs: ["--force-cloud"])
                }
            }
        }
    }

    private func startSignInWindowWatcher() {
        signInWatchTimer?.invalidate()
        signInWatchTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkSignInWindowState()
            }
        }
    }

    private func checkSignInWindowState() {
        signInWatchTicks += 1
        if signInWatchTicks > 180 {
            signInWatchTimer?.invalidate()
            signInWatchTimer = nil
            return
        }
        guard let pid = payload?.geminiUsage.geminiWebGauge.signinChromePid, pid > 0 else {
            // Process exited (e.g. user pressed Cmd+Q) -> sync immediately!
            if signInWatchTicks >= 2 {
                syncGeminiChatNow()
            }
            return
        }
        if kill(pid_t(pid), 0) != 0 {
            syncGeminiChatNow()
            return
        }
        let winList = CGWindowListCopyWindowInfo([.excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        let hasNormalWindow = winList.contains { info in
            guard let ownerPid = info[kCGWindowOwnerPID as String] as? Int,
                  let layer = info[kCGWindowLayer as String] as? Int else { return false }
            return ownerPid == pid && layer == 0
        }
        if hasNormalWindow {
            sawSignInWindow = true
        } else if sawSignInWindow || signInWatchTicks >= 5 {
            // User closed the Sign-In window (red X / Cmd+W) -> cleanly flush & poll headlessly!
            syncGeminiChatNow()
        }
    }

    func requestAccessibilityPermission() {
        let promptKey = "AXTrustedCheckOptionPrompt" as CFString
        let options = [promptKey: kCFBooleanTrue!] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        self.isAccessibilityTrusted = AXIsProcessTrusted()

        let agentDesktop = "/opt/homebrew/bin/agent-desktop"
        if FileManager.default.fileExists(atPath: agentDesktop) {
            Task.detached(priority: .userInitiated) {
                let proc = Process()
                proc.executableURL = URL(fileURLWithPath: agentDesktop)
                proc.arguments = ["permissions", "--guide"]
                proc.standardOutput = Pipe()
                proc.standardError = Pipe()
                try? proc.run()
                proc.waitUntilExit()
            }
        }

        // Poll briefly after prompting so once toggled in System Settings, Gemini Chat syncs automatically
        for delay in [4.0, 9.0, 16.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self = self else { return }
                let trustedNow = AXIsProcessTrusted()
                if trustedNow != self.isAccessibilityTrusted {
                    self.isAccessibilityTrusted = trustedNow
                    if trustedNow {
                        self.syncGeminiChatNow()
                    }
                }
            }
        }
    }

    var menuBarSummaryText: String {
        guard let p = payload else { return "AGY ..." }
        let rem5h = Int(p.geminiUsage.fiveHourGauge.remainingPct.rounded())
        let rem7d = Int(p.geminiUsage.weeklyGauge.remainingPct.rounded())
        let aiBal = String(format: "AI:$%.2f", p.cloudLedger.aiStudioAvailableUsd)
        if isClaudeExpanded, let cu = p.claudeUsage {
            let cld5h = Int(cu.fiveHourGauge.remainingPct.rounded())
            if isAntigravityExpanded {
                return "G:\(rem5h)% · C:\(cld5h)% · \(aiBal)"
            } else {
                let cld7d = Int(cu.weeklyGauge.remainingPct.rounded())
                return "C5h:\(cld5h)% · C7d:\(cld7d)% · \(aiBal)"
            }
        }
        return "5h:\(rem5h)% · 7d:\(rem7d)% · \(aiBal)"
    }

    static func formatDuration(_ seconds: Int) -> String {
        if seconds <= 0 { return "Now" }
        let d = seconds / 86400
        let h = (seconds % 86400) / 3600
        let m = (seconds % 3600) / 60
        if d > 0 {
            return "\(d)d \(h)h"
        } else if h > 0 {
            return "\(h)h \(m)m"
        }
        return "\(m)m"
    }

    static func formatETA(etaSeconds: Int?, willExhaust: Bool?, resetSeconds: Int) -> String {
        guard let eta = etaSeconds, eta > 0 else {
            return "IDLE · SAFE"
        }
        if willExhaust == true {
            return "KILL IN \(formatDuration(eta))!"
        }
        return "SAFE (\(formatDuration(eta)) RUN)"
    }

    static func formatTokens(_ count: Int) -> String {
        if count >= 1_000_000 {
            return String(format: "%.1fM", Double(count) / 1_000_000.0)
        } else if count >= 1_000 {
            return String(format: "%.1fK", Double(count) / 1_000.0)
        }
        return "\(count)"
    }

    static func computeTimeElapsedPct(resetSeconds: Int, windowDurationSeconds: Int, usedPct: Double) -> Double {
        guard windowDurationSeconds > 0 else { return 0.0 }
        if resetSeconds <= 0 {
            return usedPct < 0.5 ? 0.0 : 100.0
        }
        let clampedRem = min(windowDurationSeconds, max(0, resetSeconds))
        let elapsed = Double(windowDurationSeconds - clampedRem) / Double(windowDurationSeconds) * 100.0
        return min(100.0, max(0.0, elapsed))
    }

    static func formatTachCallout(
        usedPct: Double,
        timeElapsedPct: Double,
        paceRatio: Double,
        willExhaust: Bool,
        resetSeconds: Int
    ) -> (text: String, color: Color) {
        if resetSeconds <= 0 && usedPct < 0.5 {
            return ("READY @ 12:00", LiquidGlassTheme.emeraldGreen)
        }
        let delta = timeElapsedPct - usedPct // >0 = clock ahead (free cushion!); <0 = burn ahead of clock
        if (willExhaust && paceRatio > 1.05 && delta < 15.0) || (usedPct >= 80.0 && willExhaust) {
            return ("HOT! USE FLASH", LiquidGlassTheme.coralRed)
        } else if willExhaust && paceRatio > 1.05 {
            return ("FAST · +\(Int(delta.rounded()))% FREE", LiquidGlassTheme.warmGold)
        } else if usedPct > timeElapsedPct + 2.0 {
            return ("AHEAD +\(Int(abs(delta).rounded()))% CLK", LiquidGlassTheme.warmGold)
        } else if delta >= 10.0 {
            return ("SEND IT! +\(Int(delta.rounded()))% FREE", LiquidGlassTheme.emeraldGreen)
        } else {
            return ("ON PACE · SAFE", LiquidGlassTheme.emeraldGreen)
        }
    }
}
