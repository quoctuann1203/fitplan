#!/usr/bin/env python3
"""Build content/build/exercises.json and programs.json from content/.

Only exercises with "reviewed": true are included. easier/harder links pointing at an
exercise left out of the build are set to null so the app never shows a dead link.
A program is included only when every exercise it references made it into the build.
"""

import json
import shutil
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from validate_content import (  # noqa: E402
    CONTENT, load_exercises, load_programs, program_exercise_ids, validate, validate_programs)

BUILD = CONTENT / "build"
FORMAT_VERSION = 1


def main():
    exercises = load_exercises()
    programs = load_programs()
    errors = validate(exercises) + validate_programs(programs, exercises)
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
    BUILD.mkdir(parents=True, exist_ok=True)
    payload = {"formatVersion": FORMAT_VERSION, "exercises": out}
    (BUILD / "exercises.json").write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n")
    skipped = len(exercises) - len(out)
    print(f"built {len(out)} exercises ({skipped} skipped: reviewed=false)")

    built_programs = []
    for program in sorted(programs.values(), key=lambda p: p["id"]):
        missing = sorted(program_exercise_ids(program) - ids)
        if missing:
            print(f"skipped program {program['id']}: {len(missing)} exercises not reviewed ({', '.join(missing)})")
        else:
            built_programs.append(program)
    payload = {"formatVersion": FORMAT_VERSION, "programs": built_programs}
    (BUILD / "programs.json").write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n")
    print(f"built {len(built_programs)} programs")


if __name__ == "__main__":
    main()
