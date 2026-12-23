#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

# macOS 27.3 Command Line Tools omits libSwiftUIMacros.dylib required by MacOSX27.3.sdk's @State macro.
# Use the installed MacOSX26.5.sdk when SwiftUIMacros plugin is not present.
SDK_FLAG=()
if [ -d "/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk" ] && [ ! -f "/Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/libSwiftUIMacros.dylib" ]; then
    export SDKROOT="/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk"
    SDK_FLAG=(--sdk "$SDKROOT")
    echo "Using SDKROOT=$SDKROOT (avoids missing libSwiftUIMacros.dylib in macOS 27.3 CLT)"
fi

echo "Building M4Vice (release)..."
swift build -c release "${SDK_FLAG[@]}"

BIN_PATH="$(swift build -c release "${SDK_FLAG[@]}" --show-bin-path)"
EXECUTABLE="$BIN_PATH/M4Vice"

if [ ! -f "$EXECUTABLE" ]; then
    echo "ERROR: Compiled binary not found at $EXECUTABLE" >&2
    exit 1
fi

APP_BUNDLE="$(pwd)/M4Vice.app"
rm -rf "$APP_BUNDLE"
mkdir -p "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

cp "$EXECUTABLE" "$APP_BUNDLE/Contents/MacOS/M4Vice"
chmod +x "$APP_BUNDLE/Contents/MacOS/M4Vice"

# Embed original app icon and atmospheric hero banner before codesign
ICON_FILE_ENTRY=""
if [ -f "Assets/M4Vice.icns" ]; then
    cp "Assets/M4Vice.icns" "$APP_BUNDLE/Contents/Resources/M4Vice.icns"
    ICON_FILE_ENTRY="    <key>CFBundleIconFile</key>
    <string>M4Vice</string>"
    echo "Embedded Assets/M4Vice.icns"
else
    echo "WARNING: Assets/M4Vice.icns not found!" >&2
fi

if [ -f "Assets/hero-banner.png" ]; then
    cp "Assets/hero-banner.png" "$APP_BUNDLE/Contents/Resources/hero-banner.png"
    echo "Embedded Assets/hero-banner.png"
fi

cat > "$APP_BUNDLE/Contents/Info.plist" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>M4Vice</string>
    <key>CFBundleIdentifier</key>
    <string>local.m4vice.launcher</string>
    <key>CFBundleName</key>
    <string>M4Vice</string>
    <key>CFBundleDisplayName</key>
    <string>M4Vice</string>
${ICON_FILE_ENTRY}
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSSupportsAutomaticTermination</key>
    <false/>
</dict>
</plist>
EOF

echo "Ad-hoc signing M4Vice.app..."
codesign --force --deep --sign - "$APP_BUNDLE"
codesign --verify --deep --strict "$APP_BUNDLE"

echo "Done: $APP_BUNDLE"
