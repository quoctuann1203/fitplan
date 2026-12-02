#!/usr/bin/env python3
"""Validate content/exercises/*.json against content/schema/exercise.schema.json.

Stdlib only (no jsonschema): implements the subset of JSON Schema the exercise schema uses,
plus cross-file rules (id = file name, easier/harder exist, media files exist and are 4:3 PNG,
video is a valid YouTube link, style rules from docs/design-system.md §6). Exit code 1 on any error.
"""

import json
import re
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONTENT = ROOT / "content"
SCHEMA = json.loads((CONTENT / "schema" / "exercise.schema.json").read_text())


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
        if schema.get("additionalProperties") is False:
            for key in value.keys() - props.keys():
                errors.append(f"{path}: unknown key '{key}'")
        for key, sub in props.items():
            if key in value:
                check(value[key], sub, f"{path}.{key}", errors)


def png_size(path):
    data = path.read_bytes()[:24]
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        return None
    return struct.unpack(">II", data[16:24])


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
    video = ex.get("video")
    if video is None:
        return []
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
        for frame, name in ex["media"].items():
            media = CONTENT / "media" / name
            size = png_size(media) if media.exists() else None
            if size is None:
                errors.append(f"{rel}: media.{frame} '{name}' missing or not PNG")
            elif size[0] * 3 != size[1] * 4:
                errors.append(f"{rel}: media.{frame} is {size[0]}x{size[1]}, must be 4:3")
        errors += video_errors(ex, rel)
        errors += style_errors(ex, rel)
    return errors


def main():
    exercises = load_exercises()
    errors = validate(exercises)
    for e in errors:
        print("error:", e, file=sys.stderr)
    reviewed = sum(ex.get("reviewed") is True for ex in exercises.values())
    videos = sum("video" in ex for ex in exercises.values())
    print(f"{len(exercises)} exercises, {reviewed} reviewed, {videos} with video, {len(errors)} errors")
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
