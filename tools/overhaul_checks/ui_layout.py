#!/usr/bin/env python3
"""UI layout check (overhaul gates: safe zone, no sibling overlap, no rotated text, no accidental
full-screen menus, the merchant bark on one line).

Two parts:

1. Static scan (runs anywhere). All UI is built in GDScript, so this reads the .gd files under
   config ui_layout.scan_dirs and, per file, tracks which class each variable was created as
   (`var x := Label.new()`, `x = Panel.new()`, or the file's own `extends` for bare calls). It counts:
   - rotated text:        a literal non-zero rotation / rotation_degrees set on a text control
   - full-rect surfaces:  a drawing control (Panel, ColorRect, TextureRect, NinePatchRect, PanelContainer)
                          anchored PRESET_FULL_RECT, whose name and file don't match full_screen_allow_re
                          (title, map, journal, dimmers ...). It fills its parent, which is the screen for an
                          overlay; the runtime probe below is the authority on what really covers the screen
   - unbounded autowrap:  a Label/RichTextLabel with autowrap on that sits where nothing gives it a width:
                          added to an HBox/HFlow/Center/Grid container, or set to a SHRINK width, with no
                          custom_minimum_size, size, max_lines_visible or clip_text in the same file. Godot then
                          gives it its minimum width and it wraps into a tall column (the bark complaint).
                          A label in a VBox fills the box's width by default, so it is not counted
   A line ending in `# overhaul-ok: <reason>` is skipped, so a deliberate case can be accepted in code review.

2. Runtime probe (needs the PC): game/tests/overhaul_checks/ui_layout_probe.gd opens the HUD and every
   menu at each resolution, walks the visible drawing Controls and writes JSON:
   {"runs": [{"resolution": [w, h], "screen", "controls": [{"path", "class", "rect": [x, y, w, h],
     "rotation", "text"}], "bark": {"rect": [...], "lines": n}}]}
   Gated per run: no drawing control within edge_margin_px of the screen edge (ignoring surfaces that cover
   >= full_screen_cover of it, which are judged by name against the allow list instead), no overlap between
   siblings (same parent path), no rotation on text, and at 1080p the bark on 1 line, <= 48 px tall.

Usage:  python3 tools/overhaul_checks/ui_layout.py [--root .] [--probe ui_layout.json] [--json out.json]
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import overhaul_common as oc  # noqa: E402

CHECK = "ui_layout"
TEXT_CLASSES = {"Label", "RichTextLabel", "Button", "LinkButton", "LineEdit", "CheckBox", "OptionButton", "MenuButton"}
SURFACE_CLASSES = {"Panel", "PanelContainer", "ColorRect", "TextureRect", "NinePatchRect"}
WRAP_CLASSES = {"Label", "RichTextLabel"}
OK_MARK = re.compile(r"#\s*overhaul-ok\b")

NEW_RE = re.compile(r"^\s*(?:var\s+)?([A-Za-z_][\w.]*)\s*(?::\s*\w+\s*)?:?=\s*([A-Z]\w*)\.new\(")
EXTENDS_RE = re.compile(r"^extends\s+(\w+)")
TARGET = r"(?:([A-Za-z_][\w.]*)\.)?"
FULL_RE = re.compile(r"^\s*" + TARGET + r"set_anchors(?:_and_offsets)?_preset\(\s*(?:Control\.)?PRESET_FULL_RECT")
ROT_RE = re.compile(r"^\s*" + TARGET + r"(rotation(?:_degrees)?)\s*=\s*(-?[\d.]+)\s*$")
WRAP_RE = re.compile(r"^\s*" + TARGET + r"autowrap_mode\s*=\s*(?:TextServer\.)?AUTOWRAP_(WORD_SMART|WORD|ARBITRARY)")
BOUND_ATTRS = ("custom_minimum_size", "size", "max_lines_visible", "clip_text", "set_custom_minimum_size",
               "set_size", "offset_right", "set_deferred(\"size")
SHRINK_RE = r"size_flags_horizontal\s*=\s*(?:Control\.)?SIZE_SHRINK_"
SHRINK_PARENTS = {"HBoxContainer", "HFlowContainer", "CenterContainer", "GridContainer"}
ADD_RE = re.compile(r"^\s*" + TARGET + r"add_child\(\s*([A-Za-z_][\w.]*)")


def _bounded(lines: list[str], name: str) -> bool:
    pat = re.compile(r"(?:^|[^\w.])" + re.escape(name) + r"\.(" + "|".join(re.escape(a) for a in BOUND_ATTRS) + r")")
    return any(pat.search(oc.strip_comment(ln)) for ln in lines)


def _no_width(lines: list[str], name: str, classes: dict[str, str], self_cls: str) -> bool:
    """True when `name` is added to a container that gives it only its minimum width, or set to shrink."""
    shrink = re.compile(r"(?:^|[^\w.])" + re.escape(name) + r"\." + SHRINK_RE)
    for ln in lines:
        ln = oc.strip_comment(ln)
        if shrink.search(ln):
            return True
        m = ADD_RE.match(ln)
        if m and m.group(2) == name:
            parent = m.group(1) or "self"
            if classes.get(parent, self_cls if parent == "self" else "") in SHRINK_PARENTS:
                return True
    return False


def scan_file(path: str, root: str, allow_re: re.Pattern) -> dict:
    with open(path, encoding="utf-8", errors="replace") as f:
        lines = f.read().splitlines()
    rp = oc.rel(root, path)
    self_cls = ""
    classes: dict[str, str] = {}
    out = {"rotated_text": [], "full_rect": [], "full_rect_allowed": 0, "autowrap": []}
    for i, raw in enumerate(lines, 1):
        if OK_MARK.search(raw):
            continue
        ln = oc.strip_comment(raw).rstrip()
        m = EXTENDS_RE.match(ln)
        if m:
            self_cls = m.group(1)
        m = NEW_RE.match(ln)
        if m:
            classes[m.group(1)] = m.group(2)
            continue
        m = FULL_RE.match(ln)
        if m:
            name = m.group(1) or "self"
            cls = classes.get(name, self_cls if name == "self" else "")
            if cls in SURFACE_CLASSES:
                if allow_re.search(name) or allow_re.search(rp):
                    out["full_rect_allowed"] += 1
                else:
                    out["full_rect"].append(f"{rp}:{i}: {name} ({cls}) anchored full-rect")
            continue
        m = ROT_RE.match(ln)
        if m:
            name = m.group(1) or "self"
            cls = classes.get(name, self_cls if name == "self" else "")
            if cls in TEXT_CLASSES and abs(float(m.group(3))) > 1e-6:
                out["rotated_text"].append(f"{rp}:{i}: {name} ({cls}) {m.group(2)} = {m.group(3)}")
            continue
        m = WRAP_RE.match(ln)
        if m:
            name = m.group(1) or "self"
            cls = classes.get(name, self_cls if name == "self" else "")
            if (cls in WRAP_CLASSES and name != "self" and _no_width(lines, name, classes, self_cls)
                    and not _bounded(lines, name)):
                out["autowrap"].append(f"{rp}:{i}: {name} ({cls}) autowraps in a container that gives it no width")
    return out


def static_scan(root: str, cfg: dict) -> dict:
    uc = cfg["ui_layout"]
    allow = re.compile(uc["full_screen_allow_re"])
    ign = re.compile(uc["ignore_file_re"])
    files = [p for p in oc.iter_files(root, uc["scan_dirs"], (".gd",)) if not ign.search(oc.rel(root, p))]
    agg = {"files": len(files), "rotated_text": [], "full_rect": [], "full_rect_allowed": 0, "autowrap": []}
    for p in files:
        r = scan_file(p, root, allow)
        for k in ("rotated_text", "full_rect", "autowrap"):
            agg[k] += r[k]
        agg["full_rect_allowed"] += r["full_rect_allowed"]
    return agg


# ------------------------------------------------------------------------------------- runtime probe
TOUCH_PX = 0.5
CONTAIN_SHARE = 0.999


def _overlap(a: list[float], b: list[float]) -> float:
    """Overlap area in px2. The probe snaps rects to 0.1 px, so two stacked controls that touch can read as
    overlapping by 0.1 px along their whole width: under TOUCH_PX in either direction is touching, not overlap."""
    w = min(a[0] + a[2], b[0] + b[2]) - max(a[0], b[0])
    h = min(a[1] + a[3], b[1] + b[3]) - max(a[1], b[1])
    if w < TOUCH_PX or h < TOUCH_PX:
        return 0.0
    return w * h


def evaluate_probe(probe: dict, cfg: dict) -> list[str]:
    uc = cfg["ui_layout"]
    allow = re.compile(uc["full_screen_allow_re"])
    m = uc["edge_margin_px"]
    findings: list[str] = []
    seen_res = set()
    for run in probe.get("runs", []):
        w, h = run["resolution"]
        seen_res.add((w, h))
        tag = f"{run.get('screen', '?')} @{w}x{h}"
        ctrls = run.get("controls", [])
        for c in ctrls:
            x, y, cw, ch = c["rect"]
            if cw <= 0 or ch <= 0:
                continue
            if cw * ch >= uc["full_screen_cover"] * w * h:
                if not allow.search(c["path"].rsplit("/", 1)[-1]):   # judge by the node's own name
                    findings.append(f"{tag}: {c['path']} ({c['class']}) covers the whole screen")
                continue
            if x < m or y < m or x + cw > w - m or y + ch > h - m:
                findings.append(f"{tag}: {c['path']} ({c['class']}) within {m} px of the edge "
                                f"at [{x:.0f}, {y:.0f}, {cw:.0f}, {ch:.0f}]")
            if c["class"] in TEXT_CLASSES and abs(float(c.get("rotation", 0.0))) > 1e-4:
                findings.append(f"{tag}: {c['path']} text rotated {c['rotation']:.3f} rad")
        by_parent: dict[str, list[dict]] = {}
        for c in ctrls:
            by_parent.setdefault(c["path"].rsplit("/", 1)[0], []).append(c)
        for parent, kids in by_parent.items():
            for i in range(len(kids)):
                for j in range(i + 1, len(kids)):
                    a, b = kids[i], kids[j]
                    ov = _overlap(a["rect"], b["rect"])
                    # One sibling inside the other (a window on its scrim) is containment, not overlap; rounding
                    # can leave the overlap a hair under the smaller rect's area.
                    if ov > 4.0 and ov < CONTAIN_SHARE * min(a["rect"][2] * a["rect"][3], b["rect"][2] * b["rect"][3]):
                        findings.append(f"{tag}: siblings {a['path']} and {b['path']} overlap by {ov:.0f} px2")
        bark = run.get("bark")
        if (w, h) == (1920, 1080) and bark:
            if int(bark.get("lines", 1)) != 1 or bark["rect"][3] > uc["bark_max_height_px_1080p"]:
                findings.append(f"{tag}: bark shows on {bark.get('lines')} lines, {bark['rect'][3]:.0f} px tall "
                                f"(limit 1 line, {uc['bark_max_height_px_1080p']} px)")
    for res in uc["resolutions"]:
        if tuple(res) not in seen_res:
            findings.append(f"resolution {res[0]}x{res[1]} not probed")
    return findings


def run(root: str, cfg: dict, probe_path: str | None = None) -> oc.CheckResult:
    uc = cfg["ui_layout"]
    s = static_scan(root, cfg)
    findings = s["rotated_text"] + s["full_rect"] + s["autowrap"]
    static_fail = (len(s["rotated_text"]) > uc["max_rotated_text"] or len(s["full_rect"]) > uc["max_unallowed_full_rect"]
                   or len(s["autowrap"]) > uc["max_unbounded_autowrap"])
    metrics = {"files_scanned": s["files"], "rotated_text": len(s["rotated_text"]),
               "unallowed_full_rect_surfaces": len(s["full_rect"]), "allowed_full_rect_surfaces": s["full_rect_allowed"],
               "unbounded_autowrap": len(s["autowrap"])}
    notes = []
    source = "static:" + ",".join(uc["scan_dirs"])
    probe_findings: list[str] = []
    if probe_path and os.path.exists(probe_path):
        with open(probe_path, encoding="utf-8") as f:
            probe_findings = evaluate_probe(json.load(f), cfg)
        metrics["runtime_findings"] = len(probe_findings)
        source += ";probe:" + os.path.basename(probe_path)
    else:
        notes.append("runtime part (safe zone, sibling overlap, full-screen cover, bark height) needs the PC: "
                     "godot --path game --script res://tests/overhaul_checks/ui_layout_probe.gd -- out=<dir>/ui_layout.json")
    findings = probe_findings + findings
    if static_fail or probe_findings:
        status = oc.FAIL
    elif probe_path is None or not os.path.exists(probe_path):
        status = oc.NEEDS_PC
    else:
        status = oc.PASS
    summary = (f"{len(s['rotated_text'])} rotated text, {len(s['full_rect'])} full-rect surfaces outside the allow list, "
               f"{len(s['autowrap'])} unbounded autowrap labels (static, {s['files']} files)")
    if "runtime_findings" in metrics:
        summary += f"; {len(probe_findings)} runtime findings"
    else:
        summary += "; runtime part not run"
    return oc.CheckResult(check=CHECK, status=status, summary=summary, metrics=metrics,
                          limits={k: uc[k] for k in ("edge_margin_px", "full_screen_cover", "max_rotated_text",
                                                      "max_unallowed_full_rect", "max_unbounded_autowrap",
                                                      "bark_max_height_px_1080p", "resolutions")},
                          findings=findings, source=source, notes=notes)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", default=os.path.abspath(os.path.join(oc.HERE, "..", "..")))
    ap.add_argument("--probe", default=None)
    ap.add_argument("--config", default=None)
    ap.add_argument("--json", default=None)
    ap.add_argument("--strict", action="store_true")
    a = ap.parse_args(argv)
    r = run(a.root, oc.load_config(a.config), a.probe)
    print(f"{r.check}: {r.status}: {r.summary}")
    for f in r.findings[:60]:
        print("  " + f)
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump(r.to_dict(), f, indent=2)
    return 1 if (a.strict and r.status == oc.FAIL) else 0


if __name__ == "__main__":
    sys.exit(main())
