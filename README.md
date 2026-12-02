# Agentic Telemetry

<p align="center">
  <strong>Native macOS Liquid Glass HUD &amp; Predictive Quota Engine for Claude + Gemini</strong><br/>
  <sub>Real-time 5-hour &amp; 7-day rate-limit pacing, 360°/270° automotive RPM tachometers, cache-weighted burn analytics, and an optional $0 Firebase Spark Android Companion &amp; Glance Widget — spending <strong>0 LLM tokens</strong>.</sub>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B%20SwiftUI-00D0FF?style=for-the-badge&logo=apple&logoColor=white" alt="macOS 14+ SwiftUI"/>
  <img src="https://img.shields.io/badge/Android-Compose%20%2B%20Glance-30D158?style=for-the-badge&logo=android&logoColor=white" alt="Android Jetpack Compose + Glance"/>
  <img src="https://img.shields.io/badge/LLM%20Tokens%20Spent-0-FFB928?style=for-the-badge" alt="0 LLM Tokens Spent"/>
  <img src="https://img.shields.io/badge/License-MIT-0A84FF?style=for-the-badge" alt="MIT License"/>
</p>

---

<p align="center">
  <img src="docs/screenshots/macos-hud-hero.png" alt="Agentic Telemetry macOS Liquid Glass Floating HUD Modes" width="100%"/>
</p>

**Agentic Telemetry** keeps your AI coding budgets visible without interrupting your flow. Built as a pure-native macOS menu bar & floating `NSPanel` HUD (`LSUIElement`, no Dock icon, zero Electron), it fuses official OAuth quota endpoints with sub-millisecond local transcript telemetry to tell you **not just how much quota is left, but how fast you are burning it relative to the reset clock** — and whether you can push harder (`SEND IT!`) or should throttle down (`HOT! USE FLASH` / `/compact`).

---

## Table of Contents

- [Unified Claude + Gemini Support](#unified-claude--gemini-support)
- [Mac Efficiency Highlights](#mac-efficiency-highlights)
- [Turn-Based Predictive Quota Engine](#turn-based-predictive-quota-engine)
- [Popover Dashboard & 4-Style 360°/270° Gauges](#popover-dashboard--4-style-360270-gauges)
- [Optional Android Companion & Glance Widget](#optional-android-companion--glance-widget)
- [Architecture](#architecture)
- [Quick Start](#quick-start)
- [Configuration & Demo Mode](#configuration--demo-mode)
- [Privacy & Security Guarantees](#privacy--security-guarantees)
- [Contributing & License](#contributing--license)

---

## Unified Claude + Gemini Support

Monitor all of your active AI coding & chat surfaces in one unified HUD:

| Provider / Surface | Telemetry Source | Metrics Tracked | Fallback Behavior |
| :--- | :--- | :--- | :--- |
| **Claude** *(Claude Code, Pro, Max, Team)* | macOS Keychain (`Claude Code-credentials`) OAuth via `api.anthropic.com/api/oauth/usage` + `~/.claude/projects/**/*.jsonl` | Official 5-hour & 7-day utilization, reset countdowns, weighted-token burn velocity, active parallel workers | Automatic CLI auth refresh; local JSONL weighted-token estimation if offline or expired |
| **Gemini** *(Antigravity / Cloud Code)* | Local OAuth / macOS Keychain (`gemini`) via `retrieveUserQuotaSummary` + `~/.gemini/antigravity/brain/**/transcript.jsonl` | Official 5-hour & 7-day remaining fractions, reset timers, per-model breakdown, 24h efficiency telemetry | Clean local weighted-token & turn-budget estimation when OAuth client credentials are omitted |
| **Gemini Web Chat** *(Optional)* | Headless background Chrome DOM sync against `gemini.google.com/usage` (zero Accessibility permissions) | 5-hour & weekly chat usage percentages, reset timestamps, burn pace | Optional toggle in Settings; skipped cleanly when disabled |
| **Credit Ledgers** *(Optional)* | Local JSON ledger (`~/.gemini/config/agentic_widget_credit_ledger.json`) + optional Google Cloud Billing / Monitoring | AI Studio monthly grants, prepay cash wallet (with top-up & exact balance sync), and Cloud trial pool | Defaults cleanly to `$0.00` balances when absent |

---

## Mac Efficiency Highlights

Agentic Telemetry is engineered to stay invisible on your CPU, memory, and battery while running all day on a MacBook:

- **100% Native SwiftUI (`LSUIElement` + Liquid Glass):** Built directly on `AppKit` (`NSPanel`, `NSStatusItem`, `NSVisualEffectView`) and `SwiftUI` with 5-layer smoked translucent Liquid Glass cards. **Zero Electron, zero Chromium renderer overhead** when idle.
- **Sub-Millisecond `mtime` Gating (`<0.4 ms`):** Before touching any network socket or parsing large JSONL histories, `telemetry_engine.py` stats the modification times of local Antigravity and Claude transcripts. When you are idle, it serves cached telemetry with **0 network polls** until the idle TTL expires — and wakes instantly the millisecond a new turn hits disk.
- **`pmset` Battery vs. AC Adaptive Backoff:** A `<5 ms` check against `/usr/bin/pmset -g batt` detects `Battery Power` vs. `AC Power` and automatically stretches background idle polling from `180s` → `600s` (Antigravity) and `120s` → `600s` (Claude), while doubling Cloud billing cache TTLs.
- **0 LLM Tokens Spent:** Every calculation — turn parsing, cache-weighted burn slopes, parallel worker detection, and 24h efficiency coaching — runs deterministically in local Python and Swift.
- **3 Switchable Floating HUD Layouts:** Cycle live between **Vertical Tower**, **Wide Horizontal**, and **Compact Floating Pill**, with per-provider visibility toggles (`Gemini`, `Gemini Chat`, `Claude`).

---

## Turn-Based Predictive Quota Engine

Raw `% remaining` doesn't tell you if you're about to hit a wall mid-sprint. The predictive engine combines server-side quota deltas with local transcript throughput:

- **Dual-Ring 360° Cycle/Clock × 270° Automotive RPM Tachometer:**
  - **Outer 360° Ring** sweeps clockwise from the gold `12:00 ▸` reset gate, comparing cumulative quota burned against elapsed cycle time (`% CLK`). Green surplus bands show free headroom (`SEND IT! +34% FREE`); coral overburn highlights when burn outpaces the clock.
  - **Inner 270° Open-Bottom Tachometer (`7:30 → 4:30`)** plots live AI burn **RPM** (`pace_ratio` = live burn ÷ sustainable burn) with a `1.0x–2.0x` Redline zone and an exponential **Studio VU Peak-Hold needle** (configurable `15m`, `30m`, `1h`, `2h`, or `Hold` decay).
- **Cache-Weighted Token Math:** Transcript throughput weights tokens according to real compute/quota cost:
  $$\text{Weighted Tokens} = 1.0 \times \text{Input} + 0.1 \times \text{Cache Read} + 4.0 \times \text{Output}$$
  Blended with rolling 6-hour server-side drop slopes and a smooth 15-minute flywheel coast-down after 5 minutes of prompt inactivity.
- **Parallel Multi-Worker RPM Spool-Up:** When 2 or more concurrent agent sessions/workers run in parallel, the engine spools the inner 270° RPM gauge faster using 10-minute aggregate burst throughput while keeping `will_exhaust_before_reset` steady against short bursts.
- **Workday-Aware 7-Day Duty Cycle:** Weekly pacing models a realistic `~10 active coding hrs/day` duty cycle when `>=24h` remain (blended with actual 24h weighted share), smoothly ramping to continuous `24h/day` pacing in the final `<24h → <=10h` sprint before reset.
- **24h Quota Efficiency Coaching:** Audits image weight share, cold-cache reloads (`>40K` input without cache hit), and heavy context turns (`>150K`), surfacing actionable `/compact` arbitrage prompts before context bloat wastes your 5-hour window.

---

## Popover Dashboard & 4-Style 360°/270° Gauges

<p align="center">
  <img src="docs/screenshots/macos-dashboard-gauges.png" alt="Agentic Telemetry Popover Dashboard and 4-Style 360/270 Gauges" width="100%"/>
</p>

Click the menu bar status item to open the 4-tab Popover Dashboard (`WINDOWS`, `LEDGER`, `LIVE FEED`, `SETTINGS`) and cycle live between **Classic** rings (`Inner Ring`, `Ghost Arc`, `Runway Bar`) and four **360°/270° Hybrid Tachometer Styles**:

1. **`EX 1` · Chrono Zone (`chrono_zone`):** `12:00▸` clockwise White Clock Needle with solid Emerald free-boost cushion (or Coral Red overburn) × `270°` GT RPM tach.
2. **`EX 2` · Pace Vector (`pace_vector`):** Glowing Clock Bead + segmented Velocity Push Vector driven by a `270°` Shift-Light LED RPM tach.
3. **`EX 3` · Dual Rim % Left (`tank_countdown`):** Dual clockwise Timer Rim & Quota Ring that keeps `% LEFT` centered inside a hashed-redline `270°` tach.
4. **`EX 4` · Daytona Coupled (`daytona_coupled`):** Combined Clock Needle + Burn Bead + Amber projected `EMPTY @ XX%` stop-bar before the `12:00` reset gate.

---

## Optional Android Companion & Glance Widget

<p align="center">
  <img src="docs/screenshots/android-companion.png" alt="Agentic Telemetry Android Companion and Glance Home Screen Widgets" width="100%"/>
</p>

Check your Mac's AI quotas from across the room — or when away from your desk:

- **$0 Firebase Spark Sync via QR Pairing:** Your Mac publishes a single overwritten snapshot document (`telemetry_users/{uid}/snapshots/latest`) authenticated under a private, per-user Firebase Auth UID. Strict `firestore.rules` enforce `request.auth.uid == userId`, schema/size checks, and default-deny everywhere else — zero Blaze billing required.
- **WorkManager Battery-Aware Refresh:** `TelemetrySyncWorker` requires a connected network and non-low battery, honors Android Battery Saver (`isPowerSaveMode`), and optionally polls Antigravity directly when your Mac sleeps.
- **Mac Liquid Glass & Obsidian Stealth Themes:** Full Jetpack Compose Canvas port of `Hybrid360Outer270TachGauge` (`EX 1–4`) and `CircularQuotaGauge` across 4 tabs (`HUD`, `LEDGER`, `FEED`, `SET`), paired with a resizable **Jetpack Glance** home-screen widget in frosted **Mac Liquid Glass** or **Obsidian Stealth (OLED)**.
- **Ephemeral LAN APK Sideloading:** Click **Get APK QR** in Mac Settings to spin up `scripts/apk_lan_server.py` — a single-file, 10-minute auto-expiring HTTP server on your local Wi-Fi.

---

## Architecture

```mermaid
flowchart LR
    subgraph Local["macOS Local Sources (0 LLM Tokens)"]
        T1["~/.gemini/antigravity/brain/**\n(transcript.jsonl)"]
        T2["~/.claude/projects/**\n(*.jsonl)"]
        KC["macOS Keychain\n(Claude & Gemini OAuth)"]
        PM["/usr/bin/pmset -g batt\n(AC vs Battery)"]
        MT["mtime Gate (<0.4ms)"]
    end

    subgraph Engine["Python Telemetry Engine"]
        PY["scripts/telemetry_engine.py\n• Weighted Tokens (1x / 0.1x / 4x)\n• Parallel Worker RPM Spool\n• 7d Duty Cycle & 24h Coaching"]
    end

    subgraph MacApp["Native SwiftUI App (LSUIElement)"]
        VM["TelemetryViewModel"]
        HUD["FloatingHUDView\n(Vertical / Horizontal / Pill)"]
        POP["PopoverDashboardView\n(Windows / Ledger / Feed / Settings)"]
    end

    subgraph Cloud["Optional $0 Firebase Spark"]
        FS["Cloud Firestore\ntelemetry_users/{uid}/snapshots/latest"]
    end

    subgraph Android["Optional Android Companion"]
        CMP["Jetpack Compose App\n(QR Pairing + 360°/270° Parity)"]
        GL["Glance Widget + WorkManager\n(Battery-Aware Background Sync)"]
    end

    T1 & T2 --> MT --> PY
    KC & PM --> PY
    PY -->|"JSON stdout (--demo or live)"| VM
    VM --> HUD & POP
    PY -.->|"Authenticated Owner Write"| FS
    FS -.->|"QR-Paired Read"| CMP
    FS -.-> GL
```

---

## Quick Start

### Prerequisites

- **macOS 14.0+ (Sonoma / Sequoia / Tahoe)** with Xcode Command Line Tools (`swift` 5.10+) and `python3` (3.9+).
- **Android (optional):** JDK 21 and Android SDK (`ANDROID_HOME`) to build the companion APK.

### 1. Run macOS HUD in Safe Demo Mode (Zero Setup)

Clone the repository, build the app bundle into `dist/`, and launch immediately with 100% synthetic telemetry:

```bash
git clone https://github.com/colganr/agentic-telemetry.git
cd agentic-telemetry

# Verify Python engine demo JSON
python3 scripts/telemetry_engine.py --demo

# Build release binary & dist/Agentic Telemetry.app (does not touch /Applications)
bash scripts/build_app.sh --dist-only

# Launch with 100% synthetic demo data (zero network or transcript reads)
AGENTIC_DEMO_MODE=1 open "dist/Agentic Telemetry.app"
```

### 2. Install to `/Applications` for Daily Use

```bash
# Compiles release build and installs to /Applications/Agentic Telemetry.app
bash scripts/build_app.sh
open "/Applications/Agentic Telemetry.app"
```

- **Claude quotas** work automatically if you are signed into Claude Code (`~/.claude` / macOS Keychain `Claude Code-credentials`).
- **Gemini (Antigravity) quotas** fall back automatically to local weighted-token & transcript estimation out of the box. To enable official server-side quota percentages, set `AGENTIC_AGY_CLIENT_ID` and `AGENTIC_AGY_CLIENT_SECRET` via `.env` or `~/.gemini/config/agentic_widget_config.json` (see [Configuration](#configuration--demo-mode)).

### 3. Build the Optional Android Companion & Firebase Sync

The Android project compiles out of the box **without** Firebase config files (Gradle applies `google-services` conditionally only when `android/app/google-services.json` exists):

```bash
cd android
./gradlew :app:compileDebugKotlin
```

To enable `$0` Firebase Spark cloud sync & APK builds:

1. Create a free Firebase Spark project and enable **Email/Password Auth** and **Cloud Firestore**.
2. Copy `firebase/.firebaserc.example` → `firebase/.firebaserc` with your project ID and deploy `firebase/firestore.rules`.
3. Download your Android `google-services.json` (package `io.github.colganr.agentictelemetry`) into `android/app/google-services.json` (see `android/app/google-services.json.example`).
4. Build & install the APK:
   ```bash
   cd android
   ./gradlew :app:assembleDebug
   ```
5. On macOS, open **Settings → Pair Android Phone**, and scan the QR code from the Android app.

---

## Configuration & Demo Mode

See [`.env.example`](.env.example) for supported environment variables:

| Variable / Config Key | Purpose | Default |
| :--- | :--- | :--- |
| `AGENTIC_DEMO_MODE=1` / `--demo` | Serves 100% synthetic telemetry with zero network, keychain, or transcript reads | `0` |
| `AGENTIC_AGY_CLIENT_ID` / `AGENTIC_AGY_CLIENT_SECRET` | Optional Antigravity / Cloud Code OAuth client credentials (or `agy_oauth_client_id` / `agy_oauth_client_secret` in `~/.gemini/config/agentic_widget_config.json`) | Unset (local weighted-token estimation) |
| `AGENTIC_CREDIT_LEDGER_PATH` | Override path for the local credit ledger JSON | `~/.gemini/config/agentic_widget_credit_ledger.json` (`$0` when absent) |
| `~/.gemini/config/agentic_widget_config.json` | Persists HUD layout, gauge cluster style (`classic` / `chrono_zone` / `pace_vector` / `tank_countdown` / `daytona_coupled`), VU peak decay, polling interval, and section toggles | Auto-created on first run |

> **Typography Note:** Agentic Telemetry uses **Conthrax SemiBold** (freeware by Typodermic Fonts — see [`android/FONT_ATTRIBUTION.md`](android/FONT_ATTRIBUTION.md)) when bundled or installed in `~/Library/Fonts/conthrax-sb.ttf`, and falls back automatically to crisp native `.rounded` / `.monospaced` system fonts on macOS if not installed.

---

## Privacy & Security Guarantees

- **Local-First & Read-Only:** Transcript scanners only aggregate turn timestamps, token counts, model identifiers, and media read counts. Prompt text, source code, and conversation contents are never sent to external telemetry servers.
- **Zero Hardcoded Secrets:** No OAuth client secrets, API keys, or personal Firebase configs are committed to this repository. Sensitive local state (`google-services.json`, `.firebaserc`, `local.properties`, `*.apk`, `*.jks`, `.env`) is excluded via [`.gitignore`](.gitignore).
- **Strict Owner-Only Firestore Rules:** [`firebase/firestore.rules`](firebase/firestore.rules) locks reads and writes strictly to `request.auth.uid == userId` on a single `snapshots/latest` document (`<= 200 KB`), blocks anonymous auth, and denies all other paths.
- **Zero Accessibility Permissions Needed:** Headless Gemini Web Chat polling never requests macOS Accessibility (`AXIsProcessTrusted`) access.

---

## Contributing & License

Contributions, bug reports, and gauge style ideas are welcome! Please open an issue or pull request, and ensure any PR keeps `python3 -m py_compile scripts/telemetry_engine.py`, `swift build -c release`, and `./gradlew :app:compileDebugKotlin` passing cleanly without hardcoded credentials.

Licensed under the **MIT License** — copyright © 2026 **Ryan Colgan**. See [`LICENSE`](LICENSE) for details.
