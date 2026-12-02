#!/bin/bash
# Screenshots every DesignGallery section in light and dark mode.
# Needs a DEBUG simulator build; relies on the DEBUG-only `-designGallerySection` launch argument.
#
# Usage: scripts/screenshot_design_gallery.sh <FitPlan.app> <out-dir> <name>:<simulator-udid>...
# Example:
#   scripts/screenshot_design_gallery.sh DerivedData/.../Debug-iphonesimulator/FitPlan.app \
#     /tmp/shots se:<SE-UDID> promax:<ProMax-UDID>
# Then shrink for the repo (Pro Max to 50%, 256-colour PNG):
#   magick in.png -resize 50% -colors 256 PNG8:docs/screenshots/design-gallery/in.png
set -euo pipefail
APP=$1; OUT=$2; shift 2
SECTIONS=(colors colors2 type spacing format icons card metrics metrics2 gauge buttons status timer timerDone workout workout2 exerciseRow workoutRow dayCell stepList media media2 field rpe steps states statesError comparison charts charts2)
for pair in "$@"; do
  name=${pair%%:*}; D=${pair#*:}
  xcrun simctl install "$D" "$APP"
  for mode in light dark; do
    xcrun simctl ui "$D" appearance $mode
    i=0
    for sec in "${SECTIONS[@]}"; do
      i=$((i+1)); n=$(printf %02d $i)
      xcrun simctl terminate "$D" com.tuanngo.fitplan 2>/dev/null
      xcrun simctl launch "$D" com.tuanngo.fitplan -designGallerySection "$sec" >/dev/null
      sleep 4
      xcrun simctl io "$D" screenshot --type=png "$OUT/$name-$mode-$n-$sec.png" >/dev/null 2>&1
    done
  done
done
