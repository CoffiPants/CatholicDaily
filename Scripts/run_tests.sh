#!/usr/bin/env bash
# Compile the model layer for macOS and run the logic checks.
set -euo pipefail

cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

mkdir -p .build/fixtures
FIXTURE=".build/fixtures/calendar-2027.json"
if [[ ! -f "$FIXTURE" ]]; then
  curl -sSL "https://litcal.johnromanodorazio.com/api/dev/calendar?year=2027&locale=en" -o "$FIXTURE"
fi

SOURCES=(
  "CatholicDaily/Models/Books.swift"
  "CatholicDaily/Models/Scripture.swift"
  "CatholicDaily/Models/Store.swift"
  "CatholicDaily/Services/StreakSchedule.swift"
  "Shared/StreakActivityCopy.swift"
  "CatholicDaily/Services/Localization.swift"
  "CatholicDaily/Services/LiturgicalService.swift"
  "CatholicDaily/Services/DailyMissalService.swift"
  "Tests/main.swift"
)

xcrun swiftc -Onone \
  -target arm64-apple-macos14.0 \
  -o .build/logic-tests \
  "${SOURCES[@]}"

./.build/logic-tests .build/fixtures
