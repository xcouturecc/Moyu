#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
app="build/Moyu.app"
export CLANG_MODULE_CACHE_PATH="$PWD/build/ModuleCache"
swiftc -swift-version 5 -parse-as-library Sources/Learning.swift Sources/Exchange.swift Tests/Checks.swift -o build/checks
build/checks
mkdir -p "$app/Contents/"{MacOS,Resources}
cp Art/*.svg Art/moyu.db "$app/Contents/Resources/"
icons="$(mktemp -d)/Moyu.iconset"
mkdir "$icons"
for size in 16 32 128 256 512; do
    sips -z "$size" "$size" Art/Moyu.png --out "$icons/icon_${size}x${size}.png" >/dev/null
    sips -z "$((size*2))" "$((size*2))" Art/Moyu.png --out "$icons/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/Moyu.icns"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.xcouturecc.moyu.mac</string>
<key>CFBundleName</key><string>Moyu</string>
<key>CFBundleExecutable</key><string>Moyu</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIconFile</key><string>Moyu.icns</string>
<key>CFBundleVersion</key><string>7</string>
<key>CFBundleShortVersionString</key><string>1.5.2</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSServices</key><array><dict>
<key>NSMenuItem</key><dict><key>default</key><string>收藏到 Moyu</string></dict>
<key>NSMessage</key><string>collectWord</string>
<key>NSPortName</key><string>Moyu</string>
<key>NSSendTypes</key><array><string>public.utf8-plain-text</string><string>NSStringPboardType</string></array>
</dict></array>
</dict></plist>
PLIST
for arch in arm64 x86_64; do
  xcrun swiftc -target "${arch}-apple-macosx14.0" -swift-version 5 -O -parse-as-library Sources/*.swift -o "build/Moyu-$arch"
done
xcrun lipo -create build/Moyu-arm64 build/Moyu-x86_64 -output "$app/Contents/MacOS/Moyu"
archs="$(xcrun lipo -archs "$app/Contents/MacOS/Moyu")"
[[ "$archs" == *arm64* && "$archs" == *x86_64* ]]
codesign --force --sign - "$app"
codesign --verify --strict "$app"
stage="$(mktemp -d)"
ditto "$app" "$stage/Moyu.app"
ln -s /Applications "$stage/Applications"
hdiutil create -ov -volname "Moyu 1.5.2" -format UDZO -srcfolder "$stage" build/Moyu-1.5.2.dmg
hdiutil verify build/Moyu-1.5.2.dmg
(cd build && shasum -a 256 Moyu-1.5.2.dmg > Moyu-1.5.2.dmg.sha256)
