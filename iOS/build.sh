#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
out="$PWD/build/ios"
mkdir -p "$out"
xcodebuild -project iOS/Moyu.xcodeproj -scheme Moyu -configuration Release -destination 'generic/platform=iOS' -derivedDataPath "$out/device" CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
app="$out/device/Build/Products/Release-iphoneos/Moyu.app"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Info.plist")
[[ "$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")" == com.xcouturecc.moyu.ios ]]
[[ "$(xcrun lipo -archs "$app/Moyu")" == arm64 ]]
xcrun vtool -show-build "$app/Moyu" | grep -E 'platform IOS$'
cmp Art/moyu.db "$app/moyu.db"
test -f "$app/Assets.car"
test ! -e "$app/embedded.mobileprovision"
test ! -e "$app/_CodeSignature"
widget="$app/PlugIns/MoyuWidget.appex"
test -x "$widget/MoyuWidget"
[[ "$(plutil -extract CFBundleShortVersionString raw "$widget/Info.plist")" == "$version" ]]
[[ "$(plutil -extract CFBundleURLTypes.0.CFBundleURLSchemes.0 raw "$app/Info.plist")" == moyu ]]
stage="$(mktemp -d)"
mkdir "$stage/Payload"
ditto "$app" "$stage/Payload/Moyu.app"
# Keep the single-target package for signers without extension support.
package() {
    local name="$1"
    shift
    (cd "$stage" && COPYFILE_DISABLE=1 zip -qry "$name" Payload "$@")
    mv "$stage/$name" "$out/$name"
    (cd "$out" && unzip -tq "$name" && shasum -a 256 "$name" > "$name.sha256")
}
package "Moyu-iOS-$version-unsigned.ipa" -x 'Payload/Moyu.app/PlugIns/*'
package "Moyu-iOS-$version-widget-unsigned.ipa"
