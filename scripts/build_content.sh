#!/bin/sh
# Validate content/, build content/build, copy it into FitContent/Resources.
# Resources is generated: never edit it by hand.
set -e
cd "$(dirname "$0")/.."
python3 -I scripts/validate_content.py
python3 -I scripts/build_content.py
DEST=Packages/FitKit/Sources/FitContent/Resources
rm -rf "$DEST"
mkdir -p "$DEST"
cp content/build/exercises.json "$DEST/"
if [ -n "$(ls content/build/media)" ]; then
    cp -R content/build/media "$DEST/"
fi
echo "copied to $DEST"
