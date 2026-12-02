#!/bin/bash
# Builds FitPlan (DEBUG) and screenshots the main screens on ONE simulator, in light, dark and
# the largest accessibility text size. Used by the fitplan-ui skill's self-check.
# Screens open through DEBUG launch arguments only (no tapping): -sampleProgram, -startTab,
# -onboardingPreviewStep. Pushed screens (session detail, Library) still need a tap.
#
# Usage: scripts/ui_snapshots.sh [simulator name or UDID] [out-dir]
#   default simulator: "iPhone SE (3rd generation)" (smallest screen catches most layout bugs)
#   default out-dir:   build/ui-snapshots (gitignored build output)
set -euo pipefail
cd "$(dirname "$0")/.."
DEVICE=${1:-"iPhone SE (3rd generation)"}
OUT=${2:-build/ui-snapshots}
BUNDLE=com.tuanngo.fitplan
DERIVED=build/DerivedData
mkdir -p "$OUT"

# Resolve a name to the UDID of the newest available runtime.
if [[ $DEVICE =~ ^[0-9A-F-]{36}$ ]]; then
  UDID=$DEVICE
else
  UDID=$(xcrun simctl list devices available | grep -F "$DEVICE (" | tail -1 \
    | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/')
fi
[[ -n ${UDID:-} ]] || { echo "No simulator named '$DEVICE'" >&2; exit 1; }

xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" -b >/dev/null
xcodebuild -scheme FitPlan -destination "id=$UDID,arch=arm64" -derivedDataPath "$DERIVED" build -quiet
xcrun simctl install "$UDID" "$DERIVED/Build/Products/Debug-iphonesimulator/FitPlan.app"

# name|launch arguments
SCREENS=(
  "today|-sampleProgram today -startTab today"
  "today-rest|-sampleProgram rest -startTab today"
  "schedule|-sampleProgram today -startTab schedule"
  "settings|-sampleProgram today -startTab settings"
  "baseline|-onboardingPreviewStep 4"
)

shoot() { # <appearance> <content size> <name> <args...>
  local mode=$1 size=$2 name=$3; shift 3
  xcrun simctl ui "$UDID" appearance "$mode"
  xcrun simctl ui "$UDID" content_size "$size"
  xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE" "$@" >/dev/null
  sleep 6 # first frame after launch can be blank
  xcrun simctl io "$UDID" screenshot --type=png "$OUT/$name.png" >/dev/null 2>&1
  echo "$OUT/$name.png"
}

for mode in light dark; do
  for entry in "${SCREENS[@]}"; do
    # shellcheck disable=SC2086
    shoot "$mode" large "$mode-${entry%%|*}" ${entry#*|}
  done
done
# Largest accessibility size, light, main screens only.
for entry in "${SCREENS[@]:0:3}"; do
  # shellcheck disable=SC2086
  shoot light accessibility-extra-extra-extra-large "ax5-${entry%%|*}" ${entry#*|}
done
xcrun simctl ui "$UDID" content_size large
xcrun simctl ui "$UDID" appearance light
