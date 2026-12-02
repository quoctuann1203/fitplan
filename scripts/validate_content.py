#!/usr/bin/env python3
"""Validate content/exercises/*.json and content/programs/*.json against content/schema/.

Stdlib only (no jsonschema): implements the subset of JSON Schema the schemas use,
plus cross-file rules (id = file name, easier/harder exist, video is a valid YouTube link, style rules from docs/design-system.md §6;
programs only reference existing exercises, weeks and phases line up). Exit code 1 on any error.
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONTENT = ROOT / "content"


def load_schema(name):
    """Load a schema and inline local "$ref": "#/$defs/<name>" references."""
    root = json.loads((CONTENT / "schema" / name).read_text())
    defs = root.get("$defs", {})

    def resolve(node):
        if isinstance(node, dict):
            if "$ref" in node:
                ref = node["$ref"].removeprefix("#/$defs/")
                merged = {**defs[ref], **{k: v for k, v in node.items() if k != "$ref"}}
                return resolve(merged)
            return {k: resolve(v) for k, v in node.items() if k != "$defs"}
        if isinstance(node, list):
            return [resolve(v) for v in node]
        return node

    return resolve(root)


SCHEMA = load_schema("exercise.schema.json")
PROGRAM_SCHEMA = load_schema("program.schema.json")


def check(value, schema, path, errors):
    """Minimal JSON Schema check: type, enum, required, additionalProperties, length, pattern."""
    types = schema.get("type")
    if types is not None:
        types = types if isinstance(types, list) else [types]
        pytypes = {
            "string": str, "boolean": bool, "array": list, "object": dict, "null": type(None),
            "integer": int,
        }
        ok = any(
            isinstance(value, pytypes[t]) and not (t != "boolean" and isinstance(value, bool))
            for t in types
        )
        if not ok:
            errors.append(f"{path}: expected {'/'.join(types)}")
            return
    if "enum" in schema and value not in schema["enum"]:
        errors.append(f"{path}: {value!r} not in {schema['enum']}")
    if isinstance(value, str):
        if len(value) < schema.get("minLength", 0):
            errors.append(f"{path}: empty")
        if "maxLength" in schema and len(value) > schema["maxLength"]:
            errors.append(f"{path}: longer than {schema['maxLength']} chars")
        if "pattern" in schema and not re.search(schema["pattern"], value):
            errors.append(f"{path}: does not match {schema['pattern']}")
    if isinstance(value, int) and not isinstance(value, bool):
        if "minimum" in schema and value < schema["minimum"]:
            errors.append(f"{path}: less than {schema['minimum']}")
    if isinstance(value, list):
        if len(value) < schema.get("minItems", 0):
            errors.append(f"{path}: needs at least {schema['minItems']} items")
        if "maxItems" in schema and len(value) > schema["maxItems"]:
            errors.append(f"{path}: at most {schema['maxItems']} items")
        if schema.get("uniqueItems") and len(set(map(json.dumps, value))) != len(value):
            errors.append(f"{path}: duplicate items")
        for i, item in enumerate(value):
            check(item, schema.get("items", {}), f"{path}[{i}]", errors)
    if isinstance(value, dict):
        props = schema.get("properties", {})
        for key in schema.get("required", []):
            if key not in value:
                errors.append(f"{path}: missing '{key}'")
        extra = schema.get("additionalProperties")
        if extra is False:
            for key in value.keys() - props.keys():
                errors.append(f"{path}: unknown key '{key}'")
        elif isinstance(extra, dict):
            for key in sorted(value.keys() - props.keys()):
                check(value[key], extra, f"{path}.{key}", errors)
        for key, sub in props.items():
            if key in value:
                check(value[key], sub, f"{path}.{key}", errors)


YOUTUBE_ID = re.compile(r"^[A-Za-z0-9_-]{11}$")
YOUTUBE_HOSTS = {
    "youtube.com", "www.youtube.com", "m.youtube.com", "music.youtube.com",
    "youtube-nocookie.com", "www.youtube-nocookie.com",
}


def youtube_id(link):
    """Same rules as FitCore.YouTubeVideo(link:): bare id, youtu.be/<id>, watch?v=<id>,
    /shorts|embed|live|v/<id> on YouTube hosts. None when the link is not one of those."""
    from urllib.parse import parse_qs, urlsplit
    link = link.strip()
    if YOUTUBE_ID.match(link):
        return link
    parts = urlsplit(link if "://" in link else "https://" + link)
    host = (parts.hostname or "").lower()
    path = [p for p in parts.path.split("/") if p]
    vid = None
    if host in ("youtu.be", "www.youtu.be"):
        vid = path[0] if path else None
    elif host in YOUTUBE_HOSTS:
        if path[:1] == ["watch"]:
            vid = (parse_qs(parts.query).get("v") or [None])[0]
        elif len(path) >= 2 and path[0] in ("shorts", "embed", "live", "v"):
            vid = path[1]
    return vid if vid and YOUTUBE_ID.match(vid) else None


def video_errors(ex, path):
    video = ex["video"]  # Required by the schema, checked before this runs.
    errors = []
    if youtube_id(video["youtube"]) is None:
        errors.append(f"{path}: video.youtube '{video['youtube']}' is not a YouTube link")
    start, end = video.get("start", 0), video.get("end")
    if end is not None and end <= start:
        errors.append(f"{path}: video.end must be after video.start")
    return errors


def style_errors(ex, path):
    """docs/design-system.md §6: no exclamation marks; Vietnamese words over English jargon."""
    errors = []
    texts = [ex["summary"], ex["breathing"], *ex["steps"], *ex["muscles"]]
    texts += [t for m in ex["mistakes"] for t in (m["mistake"], m["fix"])]
    banned = re.compile(r"\b(core|rep|reps|set|sets|dumbbell|band|glute)\b", re.I)
    for text in texts:
        if "!" in text:
            errors.append(f"{path}: no '!' allowed: {text}")
        if banned.search(text):
            errors.append(f"{path}: use Vietnamese term instead of '{banned.search(text)[0]}': {text}")
    return errors


def load_exercises():
    return {p: json.loads(p.read_text()) for p in sorted((CONTENT / "exercises").glob("*.json"))}


def validate(exercises):
    errors = []
    ids = {ex.get("id") for ex in exercises.values()}
    for path, ex in exercises.items():
        rel = path.relative_to(ROOT)
        before = len(errors)
        check(ex, SCHEMA, str(rel), errors)
        if len(errors) > before:
            continue
        if ex["id"] != path.stem:
            errors.append(f"{rel}: id '{ex['id']}' must equal file name")
        for key in ("easier", "harder"):
            ref = ex[key]
            if ref is not None and (ref not in ids or ref == ex["id"]):
                errors.append(f"{rel}: {key} '{ref}' is not another exercise")
        errors += video_errors(ex, rel)
        errors += style_errors(ex, rel)
    return errors


def load_programs():
    return {p: json.loads(p.read_text()) for p in sorted((CONTENT / "programs").glob("*.json"))}


def program_exercise_ids(program):
    """Every exercise id a program references, in any field."""
    ids = set()
    for ph in program["phases"]:
        if ph.get("finisher"):
            ids.update(ph["finisher"]["exercises"])
    ids.update(item["exercise"] for item in program["test"]["items"])
    for t in program["templates"]:
        for routine in (t["warmup"], t["cooldown"]):
            ids.update(item["exercise"] for item in routine["items"] if "exercise" in item)
        for slot in t.get("slots", []):
            for options in slot["options"].values():
                ids.update(options)
        for option in t.get("cardio", {}).get("options", []):
            ids.update(option["exercises"])
    return ids


def program_text(program):
    texts = [program["name"], program["summary"], program["deload"]["note"]]
    texts += [ph["name"] for ph in program["phases"]]
    texts += [t for ph in program["phases"] if ph["finisher"] for t in (ph["finisher"]["name"], ph["finisher"]["note"])]
    texts += [item["note"] for item in program["test"]["items"]]
    for t in program["templates"]:
        texts += [t["name"], t["focus"]]
        for routine in (t["warmup"], t["cooldown"]):
            texts += [item.get(k) for item in routine["items"] for k in ("name", "note") if item.get(k)]
        if "cardio" in t:
            texts.append(t["cardio"]["talkTest"])
            texts += [o.get(k) for o in t["cardio"]["options"] for k in ("name", "note") if o.get(k)]
    return texts


def program_errors(program, exercises_by_id, rel):
    errors = []
    if program["id"] != rel.stem:
        errors.append(f"{rel}: id '{program['id']}' must equal file name")

    for ex_id in sorted(program_exercise_ids(program) - exercises_by_id.keys()):
        errors.append(f"{rel}: unknown exercise '{ex_id}'")

    def check_range(r, where):
        if r["max"] < r["min"]:
            errors.append(f"{rel}: {where} max < min")

    weeks = program["weeks"]
    phases = program["phases"]
    phase_ids = [ph["id"] for ph in phases]
    if len(set(phase_ids)) != len(phase_ids):
        errors.append(f"{rel}: duplicate phase id")
    expected_from = 1
    for ph in phases:
        for key in ("sets", "reps", "holdSeconds", "restSeconds"):
            check_range(ph[key], f"phase {ph['id']}.{key}")
        if ph["fromWeek"] != expected_from or ph["toWeek"] < ph["fromWeek"]:
            errors.append(f"{rel}: phase {ph['id']} weeks must follow on from week {expected_from}")
        expected_from = ph["toWeek"] + 1
        fin = ph["finisher"]
        if fin:
            check_range(fin["minutes"], f"phase {ph['id']}.finisher.minutes")
            check_range(fin["rounds"], f"phase {ph['id']}.finisher.rounds")
            per_round = fin["workSeconds"] * len(fin["exercises"]) + fin["restSecondsAfterRound"]
            for bound in ("min", "max"):
                if fin["rounds"][bound] * per_round != fin["minutes"][bound] * 60:
                    errors.append(f"{rel}: phase {ph['id']} finisher rounds.{bound} does not add up to minutes.{bound}")
    if expected_from - 1 != weeks:
        errors.append(f"{rel}: phases cover {expected_from - 1} weeks, program has {weeks}")

    schedule = program["schedule"]
    if [w["week"] for w in schedule] != list(range(1, weeks + 1)):
        errors.append(f"{rel}: schedule must list weeks 1…{weeks} in order")
    by_id = {ph["id"]: ph for ph in phases}
    for w in schedule:
        ph = by_id.get(w["phase"])
        if ph is None:
            errors.append(f"{rel}: week {w['week']} has unknown phase '{w['phase']}'")
        elif not ph["fromWeek"] <= w["week"] <= ph["toWeek"]:
            errors.append(f"{rel}: week {w['week']} is outside phase {ph['id']}")

    minutes = [s["minutes"] for s in program["sessionLengths"]]
    if sorted(minutes) != [30, 45, 60]:
        errors.append(f"{rel}: sessionLengths must cover 30, 45 and 60 minutes once each")

    templates = {t["id"]: t for t in program["templates"]}
    if len(templates) != len(program["templates"]):
        errors.append(f"{rel}: duplicate template id")
    for ph in phases:
        for t_id in (ph["finisher"] or {}).get("templates", []):
            if templates.get(t_id, {}).get("kind") != "strength":
                errors.append(f"{rel}: finisher of {ph['id']} targets '{t_id}', not a strength template")
    for t in program["templates"]:
        where = f"{rel}: template {t['id']}"
        for part in ("warmup", "cooldown"):
            routine = t[part]
            total = sum(item["seconds"] for item in routine["items"])
            if total != routine["minutes"] * 60:
                errors.append(f"{where}: {part} items add up to {total}s, not {routine['minutes']} minutes")
            for item in routine["items"]:
                if ("exercise" in item) == ("name" in item):
                    errors.append(f"{where}: {part} item needs exactly one of exercise or name")
        if t["kind"] == "strength":
            if "slots" not in t or "cardio" in t:
                errors.append(f"{where}: strength template needs slots and no cardio")
                continue
            if not any(not s["accessory"] for s in t["slots"]):
                errors.append(f"{where}: needs at least one non-accessory slot for 30-minute sessions")
            seen = set()
            for slot in t["slots"]:
                if slot["id"] in seen:
                    errors.append(f"{where}: duplicate slot '{slot['id']}'")
                seen.add(slot["id"])
                if set(slot["options"]) != set(phase_ids):
                    errors.append(f"{where}: slot {slot['id']} options must have exactly the phases {phase_ids}")
                for ph_id, options in slot["options"].items():
                    load = by_id.get(ph_id, {}).get("load")
                    for ex_id in options:
                        ex = exercises_by_id.get(ex_id)
                        if load == "bodyweight" and ex and "dumbbell" in ex["equipment"]:
                            errors.append(f"{where}: slot {slot['id']} uses '{ex_id}' in bodyweight phase {ph_id}")
        else:
            if "cardio" not in t or "slots" in t:
                errors.append(f"{where}: cardio template needs cardio and no slots")
                continue
            check_range(t["cardio"]["heartRatePercentMax"], f"template {t['id']}.heartRatePercentMax")

    layouts = program["weeklyLayouts"]
    if sorted(layout["daysPerWeek"] for layout in layouts) != [3, 4, 5]:
        errors.append(f"{rel}: weeklyLayouts must cover 3, 4 and 5 days once each")
    for layout in layouts:
        if len(layout["templates"]) != layout["daysPerWeek"]:
            errors.append(f"{rel}: layout for {layout['daysPerWeek']} days lists {len(layout['templates'])} sessions")
        for t_id in layout["templates"]:
            if t_id not in templates:
                errors.append(f"{rel}: layout for {layout['daysPerWeek']} days uses unknown template '{t_id}'")
    used = {t_id for layout in layouts for t_id in layout["templates"]}
    for t_id in sorted(templates.keys() - used):
        errors.append(f"{rel}: template '{t_id}' is not used by any weekly layout")

    for text in program_text(program):
        if "!" in text:
            errors.append(f"{rel}: no '!' allowed: {text}")
    return errors


def validate_programs(programs, exercises):
    errors = []
    exercises_by_id = {ex.get("id"): ex for ex in exercises.values()}
    for path, program in programs.items():
        rel = path.relative_to(ROOT)
        before = len(errors)
        check(program, PROGRAM_SCHEMA, str(rel), errors)
        if len(errors) > before:
            continue
        errors += program_errors(program, exercises_by_id, rel)
    return errors


def main():
    exercises = load_exercises()
    programs = load_programs()
    errors = validate(exercises) + validate_programs(programs, exercises)
    for e in errors:
        print("error:", e, file=sys.stderr)
    reviewed = sum(ex.get("reviewed") is True for ex in exercises.values())
    print(f"{len(exercises)} exercises, {reviewed} reviewed, {len(programs)} programs, {len(errors)} errors")
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
