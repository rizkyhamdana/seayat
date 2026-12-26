#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
flutter pub get
flutter build ios --release --no-codesign --no-pub
app=build/ios/iphoneos/Runner.app
test -f "$app/PlugIns/SelaWidget.appex/SelaWidget"
stage=$(mktemp -d)
mkdir "$stage/Payload"
ditto --norsrc --noextattr --noacl "$app" "$stage/Payload/Runner.app"
# AltStore reads the signed entitlements before provisioning each bundle.
# Stage only: no certificate, account, team ID or provisioning profile is embedded.
bundle="$stage/Payload/Runner.app"
for framework in "$bundle"/Frameworks/*.framework; do
  codesign --force --sign - --timestamp=none "$framework"
done
for target in "$bundle/PlugIns/SelaWidget.appex" "$bundle"; do
  codesign --force --sign - --timestamp=none --generate-entitlement-der --entitlements ios/Seayat.entitlements "$target"
  codesign --verify --strict "$target"
done
destination="$PWD/build/Seayat.ipa"
(cd "$stage" && zip -q -X -r Seayat.ipa Payload)
mv "$stage/Seayat.ipa" "$destination"
unzip -tq "$destination"
python3 scripts/verify_ipa.py "$destination"
echo "$destination"
