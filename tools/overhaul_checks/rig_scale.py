#!/usr/bin/env python3
"""Uniform rig scale check (overhaul gate: "Rig scale is 1.0 on every axis").

Static scan, runs anywhere. Finds every place a character body is given a non-uniform scale:
  - GDScript:  `<target>.scale = Vector3(a, b, c)` or `scale = Vector3(a, b, c)` with a, b, c not all equal
               (also `Vector3(...) * k` and `scale_object_local(Vector3(...))`)
  - Scenes:    `.tscn` / `.tres` nodes whose `transform = Transform3D(...)` basis columns differ in length
A hit counts as a character when the assigned target or the file matches config `rig_scale.character_*`
(rig, actor, player, hero, villager, npc ...). Other non-uniform scales (props, VFX, critters) are listed
as notes and never fail the check.

Optional `--max-scale-dev` also flags a uniform character scale other than 1.0 (the hero must be the same
size as villagers), off by default because uniform scale is allowed for creatures.

Usage:  python3 tools/overhaul_checks/rig_scale.py [--root .] [--json out.json]
Exit 0 when it ran (the verdict is in the output); 1 with --strict and a FAIL.
"""
from __future__ import annotations

import argparse
import json
import math
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import overhaul_common as oc  # noqa: E402

CHECK = "rig_scale"
_N = oc._NUM
ASSIGN_RE = re.compile(
    rf"(?P<target>[A-Za-z_][\w\.\[\]\"']*?)?\s*(?:\.)?\bscale\s*=\s*Vector3\(\s*(?P<a>{_N})\s*,\s*(?P<b>{_N})\s*,\s*(?P<c>{_N})\s*\)"
)
LOCAL_RE = re.compile(
    rf"(?P<target>[A-Za-z_][\w\.]*)\.scale_object_local\(\s*Vector3\(\s*(?P<a>{_N})\s*,\s*(?P<b>{_N})\s*,\s*(?P<c>{_N})\s*\)"
)
DYN_RE = re.compile(r"(?P<target>[A-Za-z_][\w\.]*?)?\s*\.?\bscale\s*=\s*Vector3\(")
TSCN_NODE_RE = re.compile(r'^\[node name="(?P<name>[^"]+)"(?P<rest>[^\]]*)\]')
TSCN_XFORM_RE = re.compile(r"^transform\s*=\s*Transform3D\(([^)]*)\)")


def _vec3_args(line: str, start: int) -> list[str] | None:
    """Top-level comma-separated arguments of the Vector3( that opens just before `start`."""
    depth, cur, out = 1, [], []
    for ch in line[start:]:
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
            if depth == 0:
                out.append("".join(cur).strip())
                return out
        if ch == "," and depth == 1:
            out.append("".join(cur).strip())
            cur = []
            continue
        cur.append(ch)
    return None


def _nonuniform(a: float, b: float, c: float, tol: float) -> bool:
    return max(a, b, c) - min(a, b, c) > tol


def scan(root: str, cfg: dict) -> dict:
    rc = cfg["rig_scale"]
    tol = float(rc["tolerance"])
    target_re = re.compile(rc["character_target_re"], re.I)
    file_re = re.compile(rc["character_file_re"])
    ignore_re = re.compile(rc["ignore_file_re"]) if rc.get("ignore_file_re") else None
    character: list[dict] = []
    other: list[dict] = []
    uniform_char: list[dict] = []
    dynamic_char: list[dict] = []
    files = oc.iter_files(root, rc["scan_dirs"], (".gd", ".tscn", ".tres"))
    for path in files:
        rp = oc.rel(root, path)
        if ignore_re and ignore_re.search(rp):
            continue
        try:
            lines = open(path, encoding="utf-8").read().splitlines()
        except (OSError, UnicodeDecodeError):
            continue
        if path.endswith(".gd"):
            for ln, raw in enumerate(lines, 1):
                line = oc.strip_comment(raw)
                if "scale" not in line:
                    continue
                for rx in (ASSIGN_RE, LOCAL_RE):
                    for m in rx.finditer(line):
                        a, b, c = float(m["a"]), float(m["b"]), float(m["c"])
                        target = (m["target"] or "self").rstrip(".")
                        is_char = bool(target_re.search(target)) or (target == "self" and bool(file_re.search(rp)))
                        hit = {"where": f"{rp}:{ln}", "target": target, "scale": [a, b, c], "code": line.strip()}
                        if _nonuniform(a, b, c, tol):
                            (character if is_char else other).append(hit)
                        elif is_char and abs(a - 1.0) > tol:
                            uniform_char.append(hit)
                for m in DYN_RE.finditer(line):
                    args = _vec3_args(line, m.end())
                    if not args or len(args) != 3:
                        continue
                    if all(re.fullmatch(_N, x) for x in args) or len(set(args)) == 1:
                        continue   # literal (handled above) or the same expression on every axis
                    target = (m["target"] or "self").rstrip(".")
                    is_char = bool(target_re.search(target)) or (target == "self" and bool(file_re.search(rp))) \
                        or bool(file_re.search(rp))
                    if is_char:
                        dynamic_char.append({"where": f"{rp}:{ln}", "target": target, "scale": args, "code": line.strip()})
        else:
            node = ""
            for ln, raw in enumerate(lines, 1):
                mn = TSCN_NODE_RE.match(raw)
                if mn:
                    node = mn["name"]
                    continue
                mx = TSCN_XFORM_RE.match(raw)
                if not mx:
                    continue
                try:
                    v = [float(x) for x in mx.group(1).split(",")]
                except ValueError:
                    continue
                if len(v) != 12:
                    continue
                cols = [math.sqrt(v[0] ** 2 + v[3] ** 2 + v[6] ** 2),
                        math.sqrt(v[1] ** 2 + v[4] ** 2 + v[7] ** 2),
                        math.sqrt(v[2] ** 2 + v[5] ** 2 + v[8] ** 2)]
                if not _nonuniform(*cols, tol):
                    continue
                is_char = bool(target_re.search(node)) or bool(file_re.search(rp))
                hit = {"where": f"{rp}:{ln}", "target": node, "scale": [round(x, 4) for x in cols], "code": raw.strip()}
                (character if is_char else other).append(hit)
    return {"character": character, "other": other, "uniform_non_one": uniform_char, "dynamic": dynamic_char,
            "files_scanned": len(files)}


def run(root: str, cfg: dict, max_scale_dev: bool = False) -> oc.CheckResult:
    s = scan(root, cfg)
    bad = list(s["character"])
    if max_scale_dev:
        bad += s["uniform_non_one"]
    findings = [f"{h['where']}: {h['target']} scale {tuple(h['scale'])}" for h in bad]
    notes = [f"not a character (not gated): {h['where']}: {h['target']} {tuple(h['scale'])}" for h in s["other"]]
    notes += [f"review (computed per-axis scale on a character, not gated): {h['where']}: {h['target']} "
              f"Vector3({', '.join(h['scale'])})" for h in s["dynamic"]]
    if not max_scale_dev:
        notes += [f"uniform character scale != 1 (not gated): {h['where']}: {h['target']} {tuple(h['scale'])}"
                  for h in s["uniform_non_one"]]
    status = oc.FAIL if bad else oc.PASS
    return oc.CheckResult(
        check=CHECK,
        status=status,
        summary=f"{len(bad)} non-uniform character scale(s); {len(s['other'])} other non-uniform scale(s) noted",
        metrics={"character_nonuniform": len(s["character"]), "other_nonuniform": len(s["other"]),
                 "uniform_character_not_one": len(s["uniform_non_one"]),
                 "character_computed_nonuniform_review": len(s["dynamic"]), "files_scanned": s["files_scanned"]},
        limits={"character_nonuniform": 0, "tolerance": cfg["rig_scale"]["tolerance"]},
        findings=findings,
        source="static:" + ",".join(cfg["rig_scale"]["scan_dirs"]),
        notes=notes,
    )


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", default=os.path.dirname(os.path.dirname(oc.HERE)))
    ap.add_argument("--config", default=None)
    ap.add_argument("--json", default=None, help="write the result as JSON here")
    ap.add_argument("--max-scale-dev", action="store_true", help="also fail a uniform character scale != 1")
    ap.add_argument("--strict", action="store_true")
    a = ap.parse_args(argv)
    r = run(a.root, oc.load_config(a.config), a.max_scale_dev)
    print(f"{r.check}: {r.status}: {r.summary}")
    for f in r.findings:
        print("  " + f)
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump(r.to_dict(), f, indent=2)
    return 1 if (a.strict and r.status == oc.FAIL) else 0


if __name__ == "__main__":
    sys.exit(main())
