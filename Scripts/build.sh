#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
sdk=$(xcrun --sdk iphoneos --show-sdk-version)
if (( ${sdk%%.*} < 27 )); then echo "iOS 27 SDK fehlt" >&2; exit 1; fi
bash Scripts/test.sh
python3 Scripts/icons.py
xcodegen generate
temp=$(mktemp -d)
xcodebuild -project CustomTweaks.xcodeproj -scheme CustomTweaks -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath "$temp/Derived" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
mkdir -p "$temp/Payload" dist
app="$temp/Payload/CustomTweaks.app"
ditto "$temp/Derived/Build/Products/Release-iphoneos/CustomTweaks.app" "$app"
test -x "$app/CustomTweaks"
test -x "$app/PlugIns/FocusIsland.appex/FocusIsland"
test -f "$app/Assets.car"
test "$(plutil -extract MinimumOSVersion raw "$app/Info.plist")" = 27.0
plutil -extract CFBundleIcons.CFBundleAlternateIcons.Ember xml1 -o - "$app/Info.plist" >/dev/null
plutil -extract CFBundleIcons.CFBundleAlternateIcons.Violet xml1 -o - "$app/Info.plist" >/dev/null
(cd "$temp" && zip -qry CustomTweaks.ipa Payload)
unzip -tq "$temp/CustomTweaks.ipa"
mv "$temp/CustomTweaks.ipa" dist/CustomTweaks.ipa
shasum -a 256 dist/CustomTweaks.ipa
