#!/usr/bin/env python3
"""Mouse capture lint (Combat spec docs/COMBAT_CONTROLS_AUDIT_SPEC.md section 3, PR #31).

The spec makes MouseCaptureOwner (game/actors/player/mouse_capture_owner.gd) the only writer of the
OS cursor mode in live play, and asks for a lint that fails on any other write. Today about 50 writes
exist, so this lint starts from a baseline of them and ratchets: a new write anywhere outside the
owner and test files fails, and the baseline only shrinks as scenes move to the owner.

    python3 -I -B tools/input_lint/mouse_capture_lint.py check
    python3 -I -B tools/input_lint/mouse_capture_lint.py report --out docs/mouse-capture/WRITERS.md
    python3 -I -B tools/input_lint/mouse_capture_lint.py shrink     # drop baseline rows that are gone

Exit 1 on a new or grown write. Writes counted: `Input.mouse_mode = ...`, `Input.set_mouse_mode(...)`
and `DisplayServer.mouse_set_mode(...)`, outside comments and strings.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASELINE = Path(__file__).resolve().parent / "mouse_capture_baseline.json"
OWNER = "game/actors/player/mouse_capture_owner.gd"
SCAN = ("game",)
SKIP_DIRS = {".godot", "bin", "results", ".git", "__pycache__"}
WRITE_RE = re.compile(r"Input\s*\.\s*mouse_mode\s*=(?!=)|Input\s*\.\s*set_mouse_mode\s*\(|"
                      r"DisplayServer\s*\.\s*mouse_set_mode\s*\(")
SAVE_RE = re.compile(r"=\s*Input\s*\.\s*mouse_mode\b(?!\s*=)")
FUNC_RE = re.compile(r"^\s*(?:static\s+)?func\s+(\w+)")
FOCUS_RE = re.compile(r"NOTIFICATION_APPLICATION_FOCUS_(?:OUT|IN)|NOTIFICATION_WM_WINDOW_FOCUS_(?:OUT|IN)")
# Spec 3.4 MODALS: [reason, open, close]. The check script calls these on the valley scene or its
# orchestrator; the lint reports which exist today so the test knows which wrappers to add.
MODALS = [
    ("pause", "open_pause_menu", "close_pause_menu"),
    ("screen", "open_screen_inventory", "close_screens"),
    ("screen", "open_screen_journal", "close_screens"),
    ("screen", "open_screen_map", "close_screens"),
    ("screen", "open_screen_character", "close_screens"),
    ("screen", "open_screen_chronicle", "close_screens"),
    ("console", "open_dev_console", "close_dev_console"),
    ("photo", "enter_photo_mode", "exit_photo_mode"),
    ("codex", "open_codex", "close_codex"),
    ("notice_board", "open_notice_board", "close_notice_board"),
    ("atlas", "open_atlas", "close_atlas"),
    ("station", "open_first_station", "close_station"),
    ("road_encounter", "open_test_road_encounter", "close_road_encounter"),
    ("wilderness_site", "open_test_wilderness_site", "close_wilderness_site"),
    ("valley_overlay", "open_valley_overlay", "close_valley_overlay"),
    ("spell_radial", "press_spell_radial", "release_spell_radial"),
]
MODAL_HOSTS = ("game/scenes/valley/living_valley.gd", "game/ui/world_hud_orchestrator.gd")


@dataclass
class Write:
    path: str
    line: int
    func: str
    text: str


def is_test(rel: str) -> bool:
    parts = rel.split("/")
    return "tests" in parts or parts[-1].startswith("test_") or rel.startswith("game/tests/")


def strip_code(line: str) -> str:
    """Blank out string literals and drop a trailing comment, keeping columns."""
    out, quote, i = [], None, 0
    while i < len(line):
        ch = line[i]
        if quote:
            if ch == "\\":
                out.append("  "); i += 2; continue
            if ch == quote:
                quote = None
            out.append(" ")
        elif ch in "\"'":
            quote = ch; out.append(" ")
        elif ch == "#":
            break
        else:
            out.append(ch)
        i += 1
    return "".join(out)


def gd_files(root: Path):
    for top in SCAN:
        base = root / top
        if not base.exists():
            continue
        for p in sorted(base.rglob("*.gd")):
            if not SKIP_DIRS.intersection(p.relative_to(root).parts):
                yield p


def scan(root: Path = ROOT):
    writes, saves, focus_files = [], [], set()
    for p in gd_files(root):
        rel = p.relative_to(root).as_posix()
        func = "<top>"
        for n, raw in enumerate(p.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
            code = strip_code(raw)
            m = FUNC_RE.match(code)
            if m:
                func = m.group(1)
            if FOCUS_RE.search(code):
                focus_files.add(rel)
            if is_test(rel) or rel == OWNER:
                continue
            if WRITE_RE.search(code):
                writes.append(Write(rel, n, func, raw.strip()))
            elif SAVE_RE.search(code):
                saves.append(Write(rel, n, func, raw.strip()))
    return writes, saves, focus_files


def counts(writes) -> dict:
    out: dict[str, dict[str, int]] = {}
    for w in writes:
        out.setdefault(w.path, {}).setdefault(w.func, 0)
        out[w.path][w.func] += 1
    return out


def load_baseline(path: Path = BASELINE) -> dict:
    return json.loads(path.read_text())["writes"]


def compare(now: dict, base: dict):
    new, grown, gone = [], [], []
    for path, funcs in now.items():
        for func, n in funcs.items():
            b = base.get(path, {}).get(func)
            if b is None:
                new.append((path, func, n))
            elif n > b:
                grown.append((path, func, b, n))
    for path, funcs in base.items():
        for func, b in funcs.items():
            n = now.get(path, {}).get(func, 0)
            if n < b:
                gone.append((path, func, b, n))
    return new, grown, gone


def modal_methods(root: Path = ROOT) -> dict:
    defined = set()
    for host in MODAL_HOSTS:
        p = root / host
        if p.exists():
            defined.update(m.group(1) for m in (FUNC_RE.match(strip_code(l)) for l in p.read_text().splitlines()) if m)
    return {name: name in defined for row in MODALS for name in row[1:]}


def report_md(writes, saves, focus_files, methods) -> str:
    c = counts(writes)
    L = ["# Mouse cursor writers", "",
         "Generated by `tools/input_lint/mouse_capture_lint.py report`. Do not edit by hand.", "",
         f"Every write to the OS cursor mode in `game/` outside tests: {len(writes)} writes in {len(c)} files. "
         "The Combat spec (section 3) moves all of them into `MouseCaptureOwner`; this is the checklist for that change "
         "(spec 1.4 has the reasons).", "",
         "| File | Function | Line | Write |", "|---|---|---|---|"]
    for w in writes:
        L.append(f"| `{w.path}` | `{w.func}` | {w.line} | `{w.text[:70]}` |")
    L += ["", "## Saved and restored modes", "",
          "The spec removes these: a saved mode goes stale when another modal changes the cursor in between.", ""]
    L += [f"- `{s.path}:{s.line}` in `{s.func}`: `{s.text[:70]}`" for s in saves] or ["- none"]
    L += ["", "## Window focus", ""]
    L += [f"- `{f}` handles a focus notification" for f in sorted(focus_files)] or \
         ["- Nothing in `game/` handles window focus yet. The owner adds it (spec 3.1)."]
    L += ["", "## Modal methods the spec 3.4 check script calls", "",
          f"Looked up as `func` definitions in {', '.join(f'`{h}`' for h in MODAL_HOSTS)}. "
          "Missing ones need a thin wrapper in the test or the scene.", "",
          "| Reason | Open | Exists | Close | Exists |", "|---|---|---|---|---|"]
    for reason, o, cl in MODALS:
        L.append(f"| {reason} | `{o}` | {'yes' if methods[o] else 'no'} | `{cl}` | {'yes' if methods[cl] else 'no'} |")
    have = sum(methods.values())
    L += ["", f"{have} of {len(methods)} method names exist today.", ""]
    return "\n".join(L)


def main(argv=None) -> int:
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--root", type=Path, default=ROOT)
    p.add_argument("--baseline", type=Path, default=BASELINE)
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    r = sub.add_parser("report"); r.add_argument("--out", type=Path)
    sub.add_parser("shrink")
    args = p.parse_args(argv)
    writes, saves, focus = scan(args.root)
    now = counts(writes)
    if args.cmd == "report":
        md = report_md(writes, saves, focus, modal_methods(args.root))
        if args.out:
            args.out.parent.mkdir(parents=True, exist_ok=True)
            args.out.write_text(md)
        else:
            print(md)
        return 0
    data = json.loads(args.baseline.read_text())
    new, grown, gone = compare(now, data["writes"])
    if args.cmd == "shrink":
        if new or grown:
            print("refusing to shrink: there are new or grown writes; fix those first")
            return 1
        data["writes"] = {pth: {f: n for f, n in fs.items()} for pth, fs in now.items()}
        args.baseline.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")
        print(f"baseline now {sum(sum(f.values()) for f in now.values())} writes in {len(now)} files")
        return 0
    for path, func, n in new:
        print(f"ERROR   M01 {path} {func}: {n} new cursor write(s); go through MouseCaptureOwner (spec 3.1)")
    for path, func, b, n in grown:
        print(f"ERROR   M02 {path} {func}: {n} cursor writes, baseline {b}")
    for path, func, b, n in gone:
        print(f"INFO    M03 {path} {func}: {n} of {b} baseline writes left; run `shrink` to lock it in")
    total = sum(sum(f.values()) for f in now.values())
    print(f"{len(new) + len(grown)} errors; {total} writes outside {OWNER} and tests "
          f"({len(saves)} saved modes, {len(focus)} files handle focus)")
    return 1 if (new or grown) else 0


if __name__ == "__main__":
    sys.exit(main())
