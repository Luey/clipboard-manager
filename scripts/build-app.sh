#!/usr/bin/env bash
# Builds ClipboardManager.app into ./build. Pass --install to copy it to /Applications.
set -euo pipefail

cd "$(dirname "$0")/.."
APP_NAME="ClipboardManager"
BUNDLE_ID="local.clipboardmanager.ClipboardManager"
APP="build/${APP_NAME}.app"

swift build -c release
BIN="$(swift build -c release --show-bin-path)/${APP_NAME}"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/${APP_NAME}"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>Clipboard Manager</string>
    <key>CFBundleDisplayName</key><string>Clipboard Manager</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleExecutable</key><string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

# Sign with a stable identity if you have one, e.g. SIGN_IDENTITY="Apple Development: you@example.com".
# Otherwise sign ad-hoc, but pin the designated requirement to the bundle ID instead of the
# per-build cdhash, so the Accessibility grant survives rebuilds.
if [[ -n "${SIGN_IDENTITY:-}" ]]; then
    codesign --force --deep --sign "$SIGN_IDENTITY" "$APP"
else
    codesign --force --deep --sign - -r="designated => identifier \"${BUNDLE_ID}\"" "$APP"
fi
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
    pkill -x "$APP_NAME" 2>/dev/null || true
    rm -rf "/Applications/${APP_NAME}.app"
    cp -R "$APP" /Applications/
    # Drop the build copy so Spotlight/Launchpad only see the installed app.
    /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$APP" || true
    rm -rf "$APP"
    open "/Applications/${APP_NAME}.app"
    echo "Installed to /Applications/${APP_NAME}.app"
fi
