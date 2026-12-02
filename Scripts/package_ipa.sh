#!/usr/bin/env bash
# Build an unsigned IPA. FlareStore (or any signing tool) adds the certificate
# and provisioning profile, then installs it on the device.
set -euo pipefail

cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

ARCHIVE=".build/CatholicDaily.xcarchive"
IPA=".build/CatholicDaily-unsigned.ipa"

rm -rf "$ARCHIVE" .build/ipa "$IPA"

xcodebuild archive \
  -project CatholicDaily.xcodeproj \
  -scheme CatholicDaily \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$ARCHIVE" \
  -derivedDataPath .build/dd \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  | grep -E "error:|ARCHIVE (SUCCEEDED|FAILED)"

APP="$ARCHIVE/Products/Applications/CatholicDaily.app"
mkdir -p .build/ipa/Payload
cp -R "$APP" .build/ipa/Payload/
(cd .build/ipa && zip -qry "../$(basename "$IPA")" Payload)

echo "IPA: $(pwd)/$IPA"
