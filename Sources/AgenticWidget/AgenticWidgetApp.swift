import SwiftUI
import AppKit
import Combine
import CoreText

/// Custom Borderless Always-On-Top Floating NSPanel for the Desktop HUD
final class FloatingHUDPanel: NSPanel {
    private var initialMouseLocation: NSPoint = .zero
    private var initialWindowOrigin: NSPoint = .zero

    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        self.isFloatingPanel = true
        self.level = .floating
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        self.backgroundColor = .clear
        self.isOpaque = false
        self.hasShadow = false
        self.isMovable = true
        self.isMovableByWindowBackground = true
        self.titleVisibility = .hidden
        self.titlebarAppearsTransparent = true
    }

    override var canBecomeKey: Bool {
        return true
    }

    override func sendEvent(_ event: NSEvent) {
        switch event.type {
        case .leftMouseDown:
            initialMouseLocation = NSEvent.mouseLocation
            initialWindowOrigin = self.frame.origin
            super.sendEvent(event)
        case .leftMouseDragged:
            let currentLocation = NSEvent.mouseLocation
            let dx = currentLocation.x - initialMouseLocation.x
            let dy = currentLocation.y - initialMouseLocation.y
            // Drag smoothly whenever the cursor moves >2pt
            if hypot(dx, dy) > 2.0 {
                self.setFrameOrigin(NSPoint(
                    x: initialWindowOrigin.x + dx,
                    y: initialWindowOrigin.y + dy
                ))
            } else {
                super.sendEvent(event)
            }
        default:
            super.sendEvent(event)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let viewModel = TelemetryViewModel()
    var statusItem: NSStatusItem!
    let popover = NSPopover()
    var hudPanel: FloatingHUDPanel?
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Register Conthrax SemiBold font if present in ~/Library/Fonts or bundle
        let userFontURL = URL(fileURLWithPath: NSString(string: "~/Library/Fonts/conthrax-sb.ttf").expandingTildeInPath)
        if FileManager.default.fileExists(atPath: userFontURL.path) {
            CTFontManagerRegisterFontsForURL(userFontURL as CFURL, .process, nil)
        } else if let bundleFontURL = Bundle.main.url(forResource: "conthrax-sb", withExtension: "ttf") {
            CTFontManagerRegisterFontsForURL(bundleFontURL as CFURL, .process, nil)
        }

        // Snapshot export mode for visual comparison sheets: `AgenticWidget --render-preview <output.png>`
        let args = CommandLine.arguments
        if let idx = args.firstIndex(of: "--render-preview"), idx + 1 < args.count {
            let outPath = args[idx + 1]
            renderPreviewSheetAndExit(to: outPath, hudModes: false)
            return
        }
        if let idx = args.firstIndex(of: "--render-hud-preview"), idx + 1 < args.count {
            let outPath = args[idx + 1]
            renderPreviewSheetAndExit(to: outPath, hudModes: true)
            return
        }
        if let idx = args.firstIndex(of: "--render-time-ideas"), idx + 1 < args.count {
            let outDir = args[idx + 1]
            renderTimeIdeasAndExit(toDir: outDir)
            return
        }
        if let idx = args.firstIndex(of: "--render-auto-ideas"), idx + 1 < args.count {
            let outDir = args[idx + 1]
            renderAutoIdeasAndExit(toDir: outDir)
            return
        }
        if let idx = args.firstIndex(of: "--render-360-270-ideas"), idx + 1 < args.count {
            let outDir = args[idx + 1]
            renderHybrid360x270IdeasAndExit(toDir: outDir)
            return
        }

        if args.contains("--enable-launch-at-login") {
            _ = LaunchAtLoginManager.setEnabled(true)
            NSApp.terminate(nil)
            return
        }

        // Prevent duplicate Menu Bar icons / HUD panels if launched at login and clicked manually
        if let bundleID = Bundle.main.bundleIdentifier {
            let currentPID = ProcessInfo.processInfo.processIdentifier
            let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
                .filter { $0.processIdentifier != currentPID && !$0.isTerminated }
            if !others.isEmpty {
                NSApp.terminate(nil)
                return
            }
        }

        // Hide Dock icon so it behaves as a pure macOS Menu Bar + Desktop Widget app
        NSApp.setActivationPolicy(.accessory)

        setupMenuBarItem()
        setupPopover()
        setupFloatingHUD()
        bindViewModel()
    }

    private func saveViewAsPNG<V: View>(_ view: V, to path: String) {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2.0
        if let nsImage = renderer.nsImage,
           let tiff = nsImage.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff),
           let png = rep.representation(using: .png, properties: [:]) {
            try? png.write(to: URL(fileURLWithPath: path))
        }
    }

    private func renderTimeIdeasAndExit(toDir dir: String) {
        guard let basePayload = viewModel.payload else {
            NSApp.terminate(nil)
            return
        }
        saveViewAsPNG(TimeMarkerIdeasPreviewSheet(livePayload: basePayload), to: "\(dir)/time_marker_ideas_overview.png")
        saveViewAsPNG(
            SingleVerticalTimeIdeaSheet(
                ideaNumber: 1,
                badge: "IDEA 1 · CHRONO NEEDLE + GAP",
                title: "CHRONO NEEDLE & DELTA",
                subtitle: "White needle marks Time Left on the outer ring. Red bridge = behind clock; Green highlight = ahead.",
                timeMarkerStyle: "chrono_needle",
                livePayload: basePayload
            ),
            to: "\(dir)/idea_1_chrono_needle.png"
        )
        saveViewAsPNG(
            SingleVerticalTimeIdeaSheet(
                ideaNumber: 2,
                badge: "IDEA 2 · SPLIT-TONE OUTER RING",
                title: "SPLIT-TONE QUOTA RING",
                subtitle: "Outer ring splits at the clock mark: White = time needed, Green = bonus surplus, Red = clock deficit.",
                timeMarkerStyle: "split_tone",
                livePayload: basePayload
            ),
            to: "\(dir)/idea_2_split_tone.png"
        )
        saveViewAsPNG(
            SingleVerticalTimeIdeaSheet(
                ideaNumber: 3,
                badge: "IDEA 3 · ORBITAL CLOCK HALO",
                title: "ORBITAL CLOCK BEZEL",
                subtitle: "Thin 3rd outer bezel ring tracks the clock outside your Quota Ring. Overhangs in Red when behind clock.",
                timeMarkerStyle: "orbital_halo",
                livePayload: basePayload
            ),
            to: "\(dir)/idea_3_orbital_halo.png"
        )
        saveViewAsPNG(
            SingleVerticalTimeIdeaSheet(
                ideaNumber: 4,
                badge: "IDEA 4 · PACEMAKER BEAD + DASH",
                title: "PACEMAKER BEAD & BRIDGE",
                subtitle: "Glowing Pacemaker Bead rides the outer track at Time Left with a dashed surplus/deficit bridge.",
                timeMarkerStyle: "pacemaker_bead",
                livePayload: basePayload
            ),
            to: "\(dir)/idea_4_pacemaker_bead.png"
            )
        NSApp.terminate(nil)
    }

    private func renderAutoIdeasAndExit(toDir dir: String) {
        guard let basePayload = viewModel.payload else {
            NSApp.terminate(nil)
            return
        }
        saveViewAsPNG(AutomotiveIdeasOverviewSheet(livePayload: basePayload), to: "\(dir)/auto_ideas_overview.png")
        saveViewAsPNG(
            SingleAutomotiveIdeaSheet(
                badge: "EXAMPLE 1 · 270° GT TACH + CHRONO NEEDLE",
                title: "270° GT TACH + NEEDLE",
                subtitle: "270° car binnacle (7:30 -> 4:30 RST). Burn & Idea 1 White Clock Needle race clockwise: Green ahead = Send It; Red overtake = Cool Down.",
                clusterStyle: "gt_needle",
                livePayload: basePayload
            ),
            to: "\(dir)/auto_idea_1_gt_needle.png"
        )
        saveViewAsPNG(
            SingleAutomotiveIdeaSheet(
                badge: "EXAMPLE 2 · 270° PACE-CAR BEAD",
                title: "270° PACE-CAR BEAD",
                subtitle: "270° car binnacle + Idea 4 Glowing Pace-Car Bead. Green dashes lead forward to free capacity; Red dashes shoot into 100% Redline.",
                clusterStyle: "pace_bead",
                livePayload: basePayload
            ),
            to: "\(dir)/auto_idea_2_pace_bead.png"
        )
        saveViewAsPNG(
            SingleAutomotiveIdeaSheet(
                badge: "EXAMPLE 3 · 270° CLOCKWISE FUEL-RANGE",
                title: "270° FUEL-RANGE DIAL",
                subtitle: "Center reads '% IN TANK' anchored to 4:30 RST while burning clockwise from 7:30. Green = bonus fuel before clock; Red dashes = range shortfall.",
                clusterStyle: "fuel_range",
                livePayload: basePayload
            ),
            to: "\(dir)/auto_idea_3_fuel_range.png"
        )
        saveViewAsPNG(
            SingleAutomotiveIdeaSheet(
                badge: "EXAMPLE 4 · 360° DAYTONA CHRONO (1+4)",
                title: "360° DAYTONA CHRONO",
                subtitle: "Full 360° clockwise stopwatch from 12:00 combining Idea 1 White Clock Needle + Idea 4 Bead & Dashed Delta + inner RPM redline.",
                clusterStyle: "daytona_360",
                livePayload: basePayload
            ),
            to: "\(dir)/auto_idea_4_daytona_360.png"
        )
        NSApp.terminate(nil)
    }

    private func renderHybrid360x270IdeasAndExit(toDir dir: String) {
        guard let basePayload = viewModel.payload else {
            NSApp.terminate(nil)
            return
        }
        saveViewAsPNG(Hybrid360x270OverviewSheet(livePayload: basePayload), to: "\(dir)/hybrid_360x270_overview.png")
        saveViewAsPNG(
            SingleHybrid360x270Sheet(
                badge: "EXAMPLE 1 · 12:00 ▸ CHRONO + 270° TACH",
                title: "NEEDLE + BOOST BAND",
                subtitle: "Cycle begins & ends at the Gold 12:00 Gate rotating clockwise (▸): Green boost cushion ahead of burn or Red overburn past Clock Needle.",
                hybridStyle: "chrono_zone",
                livePayload: basePayload
            ),
            to: "\(dir)/hybrid_1_chrono_zone.png"
        )
        saveViewAsPNG(
            SingleHybrid360x270Sheet(
                badge: "EXAMPLE 2 · 12:00 ▸ BEAD + PUSH VECTOR",
                title: "SHIFT TACH + PUSH ARC",
                subtitle: "Cycle rotates clockwise from 12:00 Gate (▸): 270° Shift-Light RPM drives a clockwise Push Vector ahead of burn toward the Clock Bead.",
                hybridStyle: "pace_vector",
                livePayload: basePayload
            ),
            to: "\(dir)/hybrid_2_pace_vector.png"
        )
        saveViewAsPNG(
            SingleHybrid360x270Sheet(
                badge: "EXAMPLE 3 · 12:00 ▸ DUAL RIM (% LEFT)",
                title: "DUAL RIM + TICK TACH",
                subtitle: "Both outer Timer Rim & Quota Ring sweep clockwise from 12:00 Gate (▸) back to 12:00 while center displays '% LEFT' + 270° tick tach.",
                hybridStyle: "tank_countdown",
                livePayload: basePayload
            ),
            to: "\(dir)/hybrid_3_tank_countdown.png"
        )
        saveViewAsPNG(
            SingleHybrid360x270Sheet(
                badge: "EXAMPLE 4 · 12:00 ▸ COUPLED 1+4",
                title: "NEEDLE + BEAD + EMPTY",
                subtitle: "Cycle rotates clockwise from 12:00 Gate (▸): Clock Needle + Burn Bead + Amber 'EMPTY @ 84%' stop-bar before hitting 12:00 Reset.",
                hybridStyle: "daytona_coupled",
                livePayload: basePayload
            ),
            to: "\(dir)/hybrid_4_daytona_coupled.png"
        )
        NSApp.terminate(nil)
    }

    private func renderPreviewSheetAndExit(to path: String, hudModes: Bool) {
        guard let basePayload = viewModel.payload else {
            NSApp.terminate(nil)
            return
        }

        if hudModes {
            let previewView = HUDModesPreviewSheet(livePayload: basePayload)
            let renderer = ImageRenderer(content: previewView)
            renderer.scale = 2.0
            if let nsImage = renderer.nsImage,
               let tiff = nsImage.tiffRepresentation,
               let rep = NSBitmapImageRep(data: tiff),
               let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: URL(fileURLWithPath: path))
            }
        } else {
            let previewView = VelocityOptionsPreviewSheet(livePayload: basePayload)
            let renderer = ImageRenderer(content: previewView)
            renderer.scale = 2.0
            if let nsImage = renderer.nsImage,
               let tiff = nsImage.tiffRepresentation,
               let rep = NSBitmapImageRep(data: tiff),
               let png = rep.representation(using: .png, properties: [:]) {
                try? png.write(to: URL(fileURLWithPath: path))
            }
        }
        NSApp.terminate(nil)
    }

    private func setupMenuBarItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "gauge.with.dots.needle.67percent", accessibilityDescription: "Agentic Telemetry")
            button.imagePosition = .imageLeading
            button.title = " " + viewModel.menuBarSummaryText
            button.font = NSFont(name: "ConthraxSb-Regular", size: 10.5)
                ?? NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .bold)
            button.action = #selector(togglePopover(_:))
            button.target = self
        }
    }

    private func setupPopover() {
        popover.contentSize = NSSize(width: 440, height: 590)
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(rootView: PopoverDashboardView(viewModel: viewModel))
    }

    private func setupFloatingHUD() {
        let screenRect = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let targetSize = viewModel.currentHUDWindowSize
        let initialRect = NSRect(
            x: screenRect.maxX - targetSize.width - 24,
            y: screenRect.maxY - targetSize.height - 18,
            width: targetSize.width,
            height: targetSize.height
        )

        let panel = FloatingHUDPanel(contentRect: initialRect)
        let hostingView = NSHostingView(rootView: FloatingHUDView(viewModel: viewModel))
        hostingView.frame = NSRect(origin: .zero, size: targetSize)
        panel.contentView = hostingView
        panel.setFrameAutosaveName("AgenticTelemetryFloatingHUD")

        if viewModel.showFloatingHUD {
            panel.orderFrontRegardless()
        }
        self.hudPanel = panel
    }

    private func bindViewModel() {
        viewModel.$payload
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self = self, let button = self.statusItem.button else { return }
                button.title = " " + self.viewModel.menuBarSummaryText
            }
            .store(in: &cancellables)

        viewModel.$showFloatingHUD
            .receive(on: RunLoop.main)
            .sink { [weak self] show in
                guard let self = self, let panel = self.hudPanel else { return }
                if show {
                    panel.orderFrontRegardless()
                } else {
                    panel.orderOut(nil)
                }
            }
            .store(in: &cancellables)

        Publishers.CombineLatest4(
            viewModel.$hudLayoutMode,
            viewModel.$isAntigravityExpanded,
            viewModel.$isGeminiChatExpanded,
            viewModel.$isClaudeExpanded
        )
        .receive(on: RunLoop.main)
        .sink { [weak self] _, _, _, _ in
            guard let self = self, let panel = self.hudPanel else { return }
            let oldFrame = panel.frame
            let newSize = self.viewModel.currentHUDWindowSize
            let screenMinY = (panel.screen ?? NSScreen.main)?.visibleFrame.minY ?? 0
            let rawY = oldFrame.maxY - newSize.height
            let newOrigin = NSPoint(
                x: oldFrame.maxX - newSize.width,
                y: max(screenMinY + 8, rawY)
            )
            panel.setFrame(NSRect(origin: newOrigin, size: newSize), display: true, animate: true)
        }
        .store(in: &cancellables)
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            viewModel.refreshTelemetry(forceCloud: false)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}

@main
struct AgenticWidgetMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
