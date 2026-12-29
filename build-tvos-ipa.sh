#!/bin/bash
# Builds an unsigned tvOS IPA of "Smart Tube" for ATVLoadly.
# Put this next to the .xcodeproj and run: bash build-tvos-ipa.sh
set -euo pipefail
cd "$(dirname "$0")"

PROJECTS=(*.xcodeproj)
PROJECT="${PROJECTS[0]}"
[ "${#PROJECTS[@]}" -eq 1 ] && [ -d "$PROJECT" ] || { echo "Expected exactly one .xcodeproj here"; exit 1; }
[ -f ../SmartTubeIOS/Package.swift ] || { echo "Missing local package ../SmartTubeIOS"; exit 1; }

# Temporarily drop the tvOS target's Crashlytics phase; restored on exit.
PBX="$PROJECT/project.pbxproj"
BACKUP="$(mktemp)"
cp "$PBX" "$BACKUP"
APP="Smart Tube/Smart_TubeApp.swift"
APPBACKUP="$(mktemp)"
cp "$APP" "$APPBACKUP"
trap 'cp "$BACKUP" "$PBX"; cp "$APPBACKUP" "$APP"; rm -f "$BACKUP" "$APPBACKUP"' EXIT

# Firebase crashes at launch without its config file, so only enable it if bundled.
sed -i.tmp 's/CrashlyticsLogger\.isEnabled = !settingsStore\.settings\.disableAnalytics/CrashlyticsLogger.isEnabled = Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil \&\& !settingsStore.settings.disableAnalytics/' "$APP"
rm -f "$APP.tmp"
grep -q 'forResource: "GoogleService-Info"' "$APP" || { echo "Could not patch $APP"; exit 1; }
sed -i.tmp '/^[[:space:]]*674707572FB7AD00005095A5 \/\* ShellScript \*\/,$/d' "$PBX"
rm -f "$PBX.tmp"

rm -rf build Payload SmartTube-tvOS.ipa
xcodebuild -project "$PROJECT" -scheme "Smart Tube" \
  -configuration Release -sdk appletvos \
  -destination 'generic/platform=tvOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  build

mkdir Payload
cp -R "build/Build/Products/Release-appletvos/Smart Tube.app" Payload/
zip -qry SmartTube-tvOS.ipa Payload
rm -rf Payload
echo "Created $PWD/SmartTube-tvOS.ipa"
