#!/usr/bin/env python3
"""Build content/build from content/exercises + content/media.

Only exercises with "reviewed": true are included. easier/harder links pointing at an
exercise left out of the build are set to null so the app never shows a dead link.
"""

import json
import shutil
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from validate_content import CONTENT, load_exercises, validate  # noqa: E402

BUILD = CONTENT / "build"
FORMAT_VERSION = 1


def main():
    exercises = load_exercises()
    errors = validate(exercises)
    if errors:
        sys.exit("content invalid, run scripts/validate_content.py")

    included = sorted(
        (ex for ex in exercises.values() if ex["reviewed"]), key=lambda ex: ex["id"]
    )
    ids = {ex["id"] for ex in included}
    out = []
    for ex in included:
        ex = dict(ex)
        for key in ("easier", "harder"):
            if ex[key] not in ids:
                ex[key] = None
        out.append(ex)

    if BUILD.exists():
        for child in BUILD.iterdir():
            if child.name != ".gitkeep":
                shutil.rmtree(child) if child.is_dir() else child.unlink()
    (BUILD / "media").mkdir(parents=True, exist_ok=True)
    for ex in out:
        for name in ex["media"].values():
            shutil.copy2(CONTENT / "media" / name, BUILD / "media" / name)
    payload = {"formatVersion": FORMAT_VERSION, "exercises": out}
    (BUILD / "exercises.json").write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n")
    skipped = len(exercises) - len(out)
    print(f"built {len(out)} exercises ({skipped} skipped: reviewed=false)")


if __name__ == "__main__":
    main()
