#!/bin/zsh
# Builds ScopeWATCH.app (native Apple Silicon, macOS 13+). Needs only Xcode Command Line Tools.
set -euo pipefail
cd "$(dirname "$0")"
APP=build/ScopeWATCH.app
rm -rf build && mkdir -p "$APP/Contents/MacOS"
swiftc -O -target arm64-apple-macos13.0 main.swift -o "$APP/Contents/MacOS/ScopeWATCH"
cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>local.scopewatch</string>
  <key>CFBundleName</key><string>ScopeWATCH</string>
  <key>CFBundleExecutable</key><string>ScopeWATCH</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
</dict></plist>
EOF
codesign --force --sign - "$APP"   # ad-hoc sign (required on Apple Silicon)
echo "Built $APP — move it to /Applications and open it."
