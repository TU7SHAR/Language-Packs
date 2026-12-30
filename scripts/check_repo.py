#!/usr/bin/env python3
"""Checks this repository. CI runs it on every push and pull request.

  python3 scripts/check_repo.py [--base <commit>]

- Every pack in packs/ is named <code>-<first 8 hex digits of its SHA-256>.json
  and is a format 1 pack of that language whose messages are strings.
- packs/index.json lists every pack under "published" with its exact size and
  SHA-256, and each language's current pack is one of them.
- With --base: no pack that existed at <commit> was changed or deleted.
- Every src/<code>.json belongs to a language in languages.json, is an object
  of strings with no key unknown to source-en.json, has balanced braces, and
  keeps the placeholders placeholders.json gives.

Exits 1 when anything fails. Needs only Python 3 and git.
"""

import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PACK = re.compile(r"^([a-z]{2,3}(?:-[A-Z][a-z]{3})?)-([0-9a-f]{8})\.json$")
problems = []
notes = []


def load(path):
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as e:
        problems.append(f"{path.relative_to(ROOT).as_posix()}: not valid JSON ({e})")
        return None


def check_packs():
    files = {}
    for f in sorted((ROOT / "packs").glob("*.json")):
        if f.name == "index.json":
            continue
        data = f.read_bytes()
        digest = hashlib.sha256(data).hexdigest()
        files[f.name] = (len(data), digest)
        m = PACK.match(f.name)
        if not m:
            problems.append(f"packs/{f.name}: not a pack file name")
            continue
        if digest[:8] != m.group(2):
            problems.append(f"packs/{f.name}: its SHA-256 starts {digest[:8]}, not {m.group(2)}")
        try:
            pack = json.loads(data.decode("utf-8"))
        except ValueError as e:
            problems.append(f"packs/{f.name}: not valid JSON ({e})")
            continue
        messages = pack.get("messages")
        if (
            pack.get("format") != 1
            or pack.get("code") != m.group(1)
            or not isinstance(messages, dict)
            or not all(isinstance(v, str) for v in messages.values())
        ):
            problems.append(f"packs/{f.name}: not a format 1 pack of {m.group(1)}")

    index = load(ROOT / "packs" / "index.json") or {}
    published = {e.get("file"): e for e in index.get("published", [])}
    for name, (size, digest) in files.items():
        e = published.get(name)
        if e is None:
            problems.append(f'packs/{name}: not listed under "published" in packs/index.json')
        elif e.get("bytes") != size or e.get("sha256") != digest:
            problems.append(f"packs/{name}: its size or SHA-256 differs from packs/index.json")
    for name in published:
        if name not in files:
            problems.append(f"packs/{name}: listed as published, but missing")
    codes = set()
    for lang in index.get("languages", []):
        code = lang.get("code")
        if lang.get("file") not in published:
            problems.append(f"{code}: its current pack {lang.get('file')} is not published")
        if code in codes:
            problems.append(f"{code}: listed twice in packs/index.json")
        codes.add(code)
    return files, published


def check_unchanged(base):
    """No pack that existed at the base commit was changed or deleted."""
    if not base or re.fullmatch(r"0+", base):
        return
    out = subprocess.run(
        ["git", "diff", "--name-status", "--no-renames", base, "HEAD", "--", "packs/"],
        cwd=ROOT, capture_output=True, text=True, check=True,
    ).stdout
    for line in out.splitlines():
        status, path = line.split("\t", 1)
        if path != "packs/index.json" and status != "A":
            problems.append(f"{path}: a published pack never changes or disappears ({status})")


def check_sources():
    source = load(ROOT / "source-en.json") or {}
    placeholders = load(ROOT / "placeholders.json") or {}
    languages = load(ROOT / "languages.json") or []
    known = [l.get("code") for l in languages]
    if len(set(known)) != len(known):
        problems.append("languages.json: a code is listed twice")
    count = 0
    for f in sorted((ROOT / "src").glob("*.json")):
        count += 1
        code = f.stem
        where = f"src/{f.name}"
        if code not in known:
            problems.append(f"{where}: {code} is not in languages.json")
        t = load(f)
        if not isinstance(t, dict):
            continue
        for k, v in t.items():
            if k not in source:
                problems.append(f"{where}: unknown key {k}")
                continue
            if not isinstance(v, str) or not v.strip():
                problems.append(f"{where}: {k} is empty or not text")
                continue
            depth = 0
            balanced = True
            for ch in v:
                if ch == "{":
                    depth += 1
                elif ch == "}":
                    depth -= 1
                    balanced = balanced and depth >= 0
            if not balanced or depth != 0:
                problems.append(f"{where}: {k}: unbalanced braces")
            for name in placeholders.get(k, []):
                if not re.search(r"\{\s*" + re.escape(name) + r"\s*[,}]", v):
                    problems.append(f"{where}: {k}: placeholder {{{name}}} missing")
        missing = [k for k in source if k not in t]
        if missing:
            notes.append(f"{where}: {len(missing)} messages not translated yet; the app shows them in English")
    return count


def main():
    base = sys.argv[sys.argv.index("--base") + 1] if "--base" in sys.argv else ""
    files, published = check_packs()
    check_unchanged(base)
    translations = check_sources()
    for n in notes:
        print(f"note: {n}")
    if problems:
        print("\n".join(problems))
        print(f"{len(problems)} problems.")
        sys.exit(1)
    print(f"OK: {len(files)} packs, {len(published)} published, {translations} translations.")


main()
