#!/usr/bin/env bash
# Run the UI tests on a fresh install so state from earlier runs cannot leak.
set -euo pipefail

cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

DEVICE_NAME="${DEVICE_NAME:-CatholicDaily}"
DEVICE_ID="${DEVICE_ID:-$(xcrun simctl list devices -j | python3 -c "
import json, sys
name = sys.argv[1]
devices = json.load(sys.stdin)['devices']
for runtime in devices.values():
    for device in runtime:
        if device['name'] == name and device['isAvailable']:
            print(device['udid'])
            raise SystemExit
raise SystemExit('no simulator named ' + name)
" "$DEVICE_NAME")}"

echo "Device: $DEVICE_ID"
xcrun simctl bootstatus "$DEVICE_ID" -b >/dev/null
xcrun simctl uninstall "$DEVICE_ID" com.tomstoll.CatholicDaily 2>/dev/null || true

rm -rf .build/result.xcresult
xcodebuild test \
  -project CatholicDaily.xcodeproj \
  -scheme CatholicDaily \
  -destination "id=$DEVICE_ID" \
  -derivedDataPath .build/dd \
  -resultBundlePath .build/result.xcresult \
  "$@" 2>&1 | grep -E "Test Case|error:|TEST (SUCCEEDED|FAILED)" || true
