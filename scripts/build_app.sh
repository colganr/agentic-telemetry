#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
APP_NAME="Agentic Telemetry.app"
DIST_DIR="${PROJECT_DIR}/dist"
APP_BUNDLE_DIST="${DIST_DIR}/${APP_NAME}"
APP_BUNDLE_SYS="/Applications/${APP_NAME}"
APP_BUNDLE_USER="${HOME}/Applications/${APP_NAME}"

DIST_ONLY=0
for arg in "$@"; do
    case "$arg" in
        --dist-only)
            DIST_ONLY=1
            ;;
        -h|--help)
            echo "Usage: $(basename "$0") [--dist-only]"
            echo "  --dist-only   Build and sign into dist/${APP_NAME} without modifying /Applications"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

cd "${PROJECT_DIR}"
echo "[*] Compiling AgenticWidget (Release)..."
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/AgenticWidget"

echo "[*] Packaging ${APP_NAME}..."
mkdir -p "${DIST_DIR}"
rm -rf "${APP_BUNDLE_DIST}"
mkdir -p "${APP_BUNDLE_DIST}/Contents/MacOS"
mkdir -p "${APP_BUNDLE_DIST}/Contents/Resources"

cp "${BIN_PATH}" "${APP_BUNDLE_DIST}/Contents/MacOS/AgenticWidget"
chmod +x "${APP_BUNDLE_DIST}/Contents/MacOS/AgenticWidget"

cp "${PROJECT_DIR}/scripts/telemetry_engine.py" "${APP_BUNDLE_DIST}/Contents/Resources/telemetry_engine.py"
chmod +x "${APP_BUNDLE_DIST}/Contents/Resources/telemetry_engine.py"

cp "${PROJECT_DIR}/scripts/apk_lan_server.py" "${APP_BUNDLE_DIST}/Contents/Resources/apk_lan_server.py"
chmod +x "${APP_BUNDLE_DIST}/Contents/Resources/apk_lan_server.py"

if [ -f "${PROJECT_DIR}/Resources/conthrax-sb.ttf" ]; then
    cp "${PROJECT_DIR}/Resources/conthrax-sb.ttf" "${APP_BUNDLE_DIST}/Contents/Resources/conthrax-sb.ttf"
elif [ -f "${HOME}/Library/Fonts/conthrax-sb.ttf" ] && [ "${DIST_ONLY}" -eq 0 ]; then
    cp "${HOME}/Library/Fonts/conthrax-sb.ttf" "${APP_BUNDLE_DIST}/Contents/Resources/conthrax-sb.ttf"
fi

cat > "${APP_BUNDLE_DIST}/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>AgenticWidget</string>
    <key>CFBundleIdentifier</key>
    <string>io.github.colganr.agentic-telemetry</string>
    <key>CFBundleName</key>
    <string>Agentic Telemetry</string>
    <key>CFBundleDisplayName</key>
    <string>Agentic Telemetry</string>
    <key>CFBundleVersion</key>
    <string>1.1.0</string>
    <key>CFBundleShortVersionString</key>
    <string>1.1.0</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>ATSApplicationFontsPath</key>
    <string>.</string>
</dict>
</plist>
EOF

codesign --force --deep --sign - "${APP_BUNDLE_DIST}"

if [ "${DIST_ONLY}" -eq 1 ]; then
    echo "[+] Built dist-only bundle at:"
    echo "    - ${APP_BUNDLE_DIST}"
else
    rm -rf "${APP_BUNDLE_SYS}" "${APP_BUNDLE_USER}"
    mv "${APP_BUNDLE_DIST}" "${APP_BUNDLE_SYS}"
    echo "[+] Built and moved to:"
    echo "    - ${APP_BUNDLE_SYS}"
fi
