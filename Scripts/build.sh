#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"
export CLANG_MODULE_CACHE_PATH="$PWD/.build/ModuleCache"
export SWIFTPM_MODULECACHE_OVERRIDE="$PWD/.build/ModuleCache"
swift build --product Cadence -c release --disable-sandbox --cache-path "$PWD/.build/cache"
app="$PWD/Cadence.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp .build/release/Cadence "$app/Contents/MacOS/Cadence.new"
mv -f "$app/Contents/MacOS/Cadence.new" "$app/Contents/MacOS/Cadence"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Cadence</string>
<key>CFBundleIdentifier</key><string>com.sohan.Cadence</string>
<key>CFBundleName</key><string>Cadence</string>
<key>CFBundleDisplayName</key><string>Cadence</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>3</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSSupportsAutomaticTermination</key><false/>
<key>NSPrincipalClass</key><string>NSApplication</string>
</dict></plist>
PLIST
cp Assets/AppIcon.icns Assets/Cadence-Wallpaper-4K.png "$app/Contents/Resources/"
codesign --force --sign - "$app"
echo "Built $app"
