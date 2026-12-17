#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
sdk=$(xcrun --sdk iphoneos --show-sdk-version)
if (( ${sdk%%.*} < 26 )); then echo "iOS 26+ SDK fehlt" >&2; exit 1; fi
bash Scripts/test.sh
python3 Scripts/icons.py
if (( ${sdk%%.*} == 26 )); then sed -i "" 's/iOS: "27.0"/iOS: "26.0"/' project.yml; fi
xcodegen generate
temp=$(mktemp -d)
xcodebuild -project CustomTweaks.xcodeproj -scheme CustomTweaks -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath "$temp/Derived" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
mkdir -p "$temp/Payload" dist
app="$temp/Payload/CustomTweaks.app"
ditto "$temp/Derived/Build/Products/Release-iphoneos/CustomTweaks.app" "$app"
if (( ${sdk%%.*} == 26 )); then
  for plist in "$app/Info.plist" "$app/PlugIns/FocusIsland.appex/Info.plist"; do
    plutil -replace MinimumOSVersion -string 27.0 "$plist"
  done
fi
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
