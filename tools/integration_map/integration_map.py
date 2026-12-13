#!/usr/bin/env python3
"""Spike integration map: inventory every spikes/* Godot project and check the fold-in plan.

Milestones M4 to M8 were each built as a separate headless Godot project under spikes/.
The only playable builds are game/ and spikes/hamlet. This tool lists what every project
provides, so the plan in docs/INTEGRATION_PLAN.md can say where each piece goes:

  - class_names (global GDScript classes, test scripts excluded)
  - commands: CommandOps.BUILTIN keys, CommandOps.register(&"name", ...) calls, op spec
    lists fed to CommandOps.register, and the string verbs of per-slot submit*() dispatchers
  - data files read under data/ (string literals that resolve to a file or folder in data/)
  - save / persistence entry points (func save*/load*/to_dict/from_dict/snapshot/delta ...)
    and the save formats they imply (RLMSAVE/DLT2, binary deltas, JSON snapshots, ...)
  - per-player-slot markers (player_slot / PlayerSlot references)
  - test suites (*.gd under any tests/ folder, counted apart from the class map)
  - GDExtension manifests and the native libraries (DLLs) they load
  - clashes: the same command name or class_name defined differently in two projects
  - shared-core copies: data_root, rng, command bus, player slots, voxel palette

Modes:
  --out / --json         write the inventory as Markdown / JSON
  --check DOC            exit 1 if a spike or a spike class_name is missing from DOC's
                         machine-readable tables (or listed twice); 0 otherwise
  --emit-sections FILE   write the generated doc sections (milestone facts, clashes,
                         spike map, class map); with --from-doc, keep the targets already
                         chosen in that doc and only draft rows for new entries

Read-only over the repo. Python 3.11+ standard library only.
Exit codes: 0 ok; 1 --check found missing / duplicate / invalid rows; 2 bad input.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sys
import time

TOOL_VERSION = "1.0"

# Folders never scanned for scripts. bin/ is still walked for native libraries.
SKIP_DIRS = {".godot", ".import", "__pycache__", ".git"}
# Folders whose scripts are not part of the class map.
NO_MAP_DIRS = {"tests", "bin", "results"}

TEST_PROJECT = "stays a test project"

# Doc markers for the machine-readable tables.
MARK = {
    "facts": ("<!-- integration-map:milestone-facts:begin -->", "<!-- integration-map:milestone-facts:end -->"),
    "clashes": ("<!-- integration-map:clashes:begin -->", "<!-- integration-map:clashes:end -->"),
    "spikes": ("<!-- integration-map:spike-map:begin -->", "<!-- integration-map:spike-map:end -->"),
    "classes": ("<!-- integration-map:class-map:begin -->", "<!-- integration-map:class-map:end -->"),
}

# Milestone of each project. Unknown spikes fall back to their m<N>_ prefix, else "pre-M4".
MILESTONE_OF = {
    "game": "target",
    "spikes/hamlet": "M3",
    "spikes/chronicle_view": "M1", "spikes/world": "M1", "spikes/perf": "M0",
    "spikes/rig": "M2", "spikes/stream": "M3", "spikes/nav": "M3",
    "spikes/villagers": "M3", "spikes/cottages": "M3",
}
MILESTONE_ORDER = ["target", "M8", "M7", "M6", "M5", "M4", "M3", "M2", "M1", "M0", "pre-M4"]

# Shared core modules (one canonical copy each in game/). Matched on the script's file name.
CORE_MODULES = [
    ("data_root", re.compile(r"(^|_)data_root\.gd$")),
    ("rng", re.compile(r"(^|_)rng\.gd$")),
    ("command_bus", re.compile(r"^command_bus\.gd$")),
    ("command_ops", re.compile(r"^command_ops\.gd$")),
    ("game_command", re.compile(r"^game_command\.gd$")),
    ("command_source", re.compile(r"^command_source\.gd$")),
    ("player_slots", re.compile(r"^player_slots\.gd$")),
    ("voxel_palette", re.compile(r"^voxel_palette\.gd$")),
]

RE_CLASS = re.compile(r"^class_name\s+([A-Za-z_]\w*)", re.M)
RE_FUNC = re.compile(r"^(?:static\s+)?func\s+([A-Za-z_]\w*)\s*\(([^)]*)\)?", re.M)
RE_TOPLEVEL = re.compile(r"^(?:static\s+func|func|class\s|class_name|const|var|static\s+var|enum|signal|@)", re.M)
RE_REGISTER = re.compile(r"\b(CommandOps|ops)\.register\(\s*&?\"(\w+)\"\s*,([^\n]*)")
RE_SPEC_ITEM = re.compile(r"\[\s*&\"(\w+)\"\s*,\s*(\[[^\]]*\])")
RE_BUILTIN_KEY = re.compile(r"^\s*&\"(\w+)\"\s*:\s*(\{.*\})")
RE_MATCH_ARM = re.compile(r"^\s*&?\"(\w+)\"\s*:\s*(#.*)?$")
RE_VERB_CONST = re.compile(r"^const\s+(\w*VERBS\w*)\s*(?::\s*\w+\s*)?:?=\s*\[(.*?)\]", re.M | re.S)
RE_QUOTED = re.compile(r"&?\"(\w+)\"")
RE_JSON_LIT = re.compile(r"\"([A-Za-z0-9_./%-]+\.json)\"")
RE_STR_LIT = re.compile(r"\"([A-Za-z0-9_][A-Za-z0-9_/-]*)\"")
RE_SAVE_FUNC = re.compile(
    r"^(save\w*|load\w*|to_dict|from_dict|snapshot\w*|restore\w*|encode_delta|apply_delta|"
    r"serialize\w*|deserialize\w*|to_bytes|from_bytes)$")
RE_FORMAT_TAG = re.compile(r"\"format\"\s*:\s*\"([\w.-]+)\"")
RE_USER_PATH = re.compile(r"\"(user://[^\"]+)\"")
RE_SLOT = re.compile(r"\bplayer_slot\b")
RE_SLOTCLS = re.compile(r"\bPlayerSlots?\b")
RE_INI_KV = re.compile(r"^\s*([\w./-]+)\s*=\s*\"?([^\"\n]*)\"?\s*$")


# ----------------------------------------------------------------------------- helpers
def read_text(path):
    with open(path, "r", encoding="utf-8", errors="replace", newline="") as f:
        return f.read().replace("\r\n", "\n").replace("\r", "\n")


def sha(text_or_bytes, n=12):
    b = text_or_bytes.encode("utf-8") if isinstance(text_or_bytes, str) else text_or_bytes
    return hashlib.sha256(b).hexdigest()[:n]


def file_sha(path, n=12):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()[:n]


def rel(path, root):
    return os.path.relpath(path, root).replace(os.sep, "/")


def milestone_of(project):
    if project in MILESTONE_OF:
        return MILESTONE_OF[project]
    m = re.match(r"spikes/m(\d+)_", project)
    return f"M{m.group(1)}" if m else "pre-M4"


def ms_rank(ms):
    return MILESTONE_ORDER.index(ms) if ms in MILESTONE_ORDER else len(MILESTONE_ORDER)


def strip_comment(s):
    out, q = [], False
    for ch in s:
        if ch == '"':
            q = not q
        if ch == "#" and not q:
            break
        out.append(ch)
    return "".join(out).strip()


def norm_sig(s):
    return re.sub(r"\s+", " ", strip_comment(s)).strip().rstrip(",").strip()


def req_args(s):
    """The required-argument list of an op spec, e.g. '["dir"]' -> 'dir'; '' when there is none."""
    m = re.search(r"\"req\"\s*:\s*\[([^\]]*)\]", s) or re.search(r"\[([^\]]*)\]", s)
    return ",".join(re.findall(r"\"(\w+)\"", m.group(1))) if m else ""


def func_bodies(text):
    """[(name, params, body_text)] for every top-level func."""
    out = []
    starts = [m for m in RE_FUNC.finditer(text)]
    tops = [m.start() for m in RE_TOPLEVEL.finditer(text)]
    for m in starts:
        nxt = [t for t in tops if t > m.start()]
        end = nxt[0] if nxt else len(text)
        out.append((m.group(1), m.group(2) or "", text[m.end():end]))
    return out


def parse_ini(text):
    """Godot .godot / .gdextension style: {section: {key: value}}."""
    sec, out = "", {}
    for line in text.split("\n"):
        s = line.strip()
        if not s or s.startswith(";"):
            continue
        if s.startswith("[") and s.endswith("]"):
            sec = s[1:-1]
            out.setdefault(sec, {})
            continue
        m = RE_INI_KV.match(line)
        if m:
            out.setdefault(sec, {})[m.group(1)] = m.group(2)
    return out


# ----------------------------------------------------------------------------- data index
class DataIndex:
    def __init__(self, data_dir):
        self.dir = data_dir
        self.files, self.dirs = set(), set()
        self.by_base = {}
        if os.path.isdir(data_dir):
            for dp, dns, fns in os.walk(data_dir):
                dns[:] = sorted(d for d in dns if d not in SKIP_DIRS)
                r = rel(dp, data_dir)
                if r != ".":
                    self.dirs.add(r)
                for fn in fns:
                    p = fn if r == "." else f"{r}/{fn}"
                    self.files.add(p)
                    self.by_base.setdefault(fn, []).append(p)
        self.top = {d for d in self.dirs if "/" not in d}

    def resolve_file(self, lit):
        lit = lit.lstrip("./")
        if lit.startswith("data/"):
            lit = lit[5:]
        if "%" in lit:
            return None
        if lit in self.files:
            return lit
        if "/" in lit:
            hits = [p for p in self.files if p.endswith("/" + lit)]
            return hits[0] if len(hits) == 1 else None
        hits = self.by_base.get(lit, [])
        return hits[0] if len(hits) == 1 else None

    def resolve_dir(self, lit):
        lit = lit.strip("/")
        if lit.startswith("data/"):
            lit = lit[5:]
        return lit + "/" if lit in self.dirs and (lit in self.top or "/" in lit) else None


# ----------------------------------------------------------------------------- script scan
def scan_script(text, data):
    """Everything one .gd file contributes."""
    info = {
        "class_name": None, "commands": [], "data": set(), "save_entries": [], "formats": [],
        "slot_refs": 0, "slot_class_refs": 0, "slot_api": [],
    }
    m = RE_CLASS.search(text)
    if m:
        info["class_name"] = m.group(1)
    bodies = func_bodies(text)

    # --- commands: CommandOps.BUILTIN
    if info["class_name"] == "CommandOps":
        lines = text.split("\n")
        in_b = False
        for line in lines:
            if re.match(r"^const\s+BUILTIN\b", line):
                in_b = True
                continue
            if in_b:
                if line.startswith("}"):
                    break
                bm = RE_BUILTIN_KEY.match(line)
                if bm:
                    spec = norm_sig(bm.group(2))
                    route = "SIM" if "Route.SIM" in spec else "BUBBLE" if "Route.BUBBLE" in spec else ""
                    info["commands"].append({"name": bm.group(1), "kind": "builtin", "sig": req_args(spec), "route": route})
    # --- commands: CommandOps.register(&"name", ...) and ops.register(&"name", ...)
    for rm in RE_REGISTER.finditer(text):
        tail = norm_sig(rm.group(3))
        route = "SIM" if ("Route.SIM" in tail or re.match(r"^0\b", tail)) else \
            "BUBBLE" if ("Route.BUBBLE" in tail or re.match(r"^1\b", tail)) else ""
        info["commands"].append({"name": rm.group(2), "kind": "register", "sig": req_args(tail), "route": route})
    # --- commands: spec lists fed to CommandOps.register(op_spec[0], ...)
    for name, params, body in bodies:
        if re.search(r"CommandOps\.register\(\s*[A-Za-z_]", body):
            route = "SIM" if re.search(r"CommandOps\.register\(\s*[A-Za-z_][^\n]*Route\.SIM", body) else ""
            for sm in RE_SPEC_ITEM.finditer(body):
                info["commands"].append({"name": sm.group(1), "kind": "register-list",
                                         "sig": req_args(sm.group(2)), "route": route})
    # --- commands: per-slot string dispatchers  func submit*(slot..., verb/kind...)
    verb_consts = {}
    for vm in RE_VERB_CONST.finditer(text):
        verb_consts[vm.group(1)] = RE_QUOTED.findall(vm.group(2))
    for name, params, body in bodies:
        if not name.startswith("submit") or "slot" not in params:
            continue
        found = []
        for line in body.split("\n"):
            am = RE_MATCH_ARM.match(line)
            if am:
                found.append(am.group(1))
        for cname, verbs in verb_consts.items():
            if cname in body:
                found.extend(verbs)
        for v in dict.fromkeys(found):
            info["commands"].append({"name": v, "kind": "dispatch", "sig": f"{name}()", "route": "local"})

    # --- data files (comments ignored; "combat/%s.json" counts as the combat/ folder)
    code = "\n".join(strip_comment(l) for l in text.split("\n"))
    for jm in RE_JSON_LIT.finditer(code):
        lit = jm.group(1)
        if lit.startswith(("user://", "res://")):
            continue
        r = data.resolve_dir(lit[:lit.index("%")].rsplit("/", 1)[0]) if "%" in lit and "/" in lit[:lit.index("%")] \
            else data.resolve_file(lit)
        if r:
            info["data"].add(r)
    for line in code.split("\n"):
        if not re.search(r"path_join|data_root|DataRoot|\bdata\b|_dir\b|dir\(", line):
            continue
        for sm in RE_STR_LIT.finditer(line):
            r = data.resolve_dir(sm.group(1))
            if r:
                info["data"].add(r)

    # --- save entries and formats
    names = set()
    for name, params, body in bodies:
        if RE_SAVE_FUNC.match(name):
            info["save_entries"].append(name)
            names.add(name)
    owner = info["class_name"]
    fmts = []
    if "RLMSAVE" in text or "DLT2" in text:
        fmts.append("rlmsave")
    if {"encode_delta", "apply_delta"} & names or {"to_bytes", "from_bytes"} & names:
        fmts.append("binary-delta")
    if (names & {"save_snapshot", "save_json", "save", "save_bundle", "load_snapshot", "load_json"}) and \
            "JSON.stringify" in text:
        fmts.append("json-snapshot")
    if "ConfigFile" in text and ".save(" in text:
        fmts.append("config-file")
    if {"to_dict", "from_dict"} <= names:
        fmts.append("dict")
    for tm in RE_FORMAT_TAG.finditer(text):
        fmts.append("tag:" + tm.group(1))
    if "FileAccess.WRITE" in text or "store_" in text:
        for um in RE_USER_PATH.finditer(text):
            p = um.group(1)
            if not p.endswith((".png", ".txt")) and p != "user://":
                fmts.append("user-file:" + p)
    info["formats"] = [{"kind": f, "owner": owner} for f in dict.fromkeys(fmts)]

    # --- slot markers; public per-slot methods that mutate state (future CommandOps entries)
    for name, params, body in bodies:
        first = params.split(",")[0].split(":")[0].strip()
        if first in ("player_slot", "slot", "owner_slot") and not name.startswith("_") and \
                not re.match(r"(get|has|is|can|slot_hash|find|list|describe|preview|state_hash)", name):
            info["slot_api"].append(name)
    info["slot_refs"] = len(RE_SLOT.findall(text))
    info["slot_class_refs"] = len(RE_SLOTCLS.findall(text))
    info["data"] = sorted(info["data"])
    return info


# ----------------------------------------------------------------------------- project scan
def find_projects(root):
    projs = []
    g = os.path.join(root, "game", "project.godot")
    if os.path.isfile(g):
        projs.append("game")
    sp = os.path.join(root, "spikes")
    if os.path.isdir(sp):
        for d in sorted(os.listdir(sp)):
            if os.path.isfile(os.path.join(sp, d, "project.godot")):
                projs.append(f"spikes/{d}")
    return projs


def is_test_path(parts):
    return "tests" in parts


def scan_project(root, proj, data):
    pdir = os.path.join(root, proj)
    pg = parse_ini(read_text(os.path.join(pdir, "project.godot")))
    res = {
        "project": proj, "milestone": milestone_of(proj),
        "main_scene": pg.get("application", {}).get("run/main_scene", ""),
        "autoloads": sorted(pg.get("autoload", {}).keys()),
        "scripts": 0, "classes": [], "class_dupes": [], "tests": [], "commands": [], "data": [],
        "save_entries": [], "formats": [], "slot_refs": 0, "slot_files": 0, "slot_class_refs": 0, "slot_api": [],
        "extensions": [], "libraries": [], "core": [],
    }
    data_set = set()
    seen_cls = {}
    for dp, dns, fns in os.walk(pdir):
        dns[:] = sorted(d for d in dns if d not in SKIP_DIRS)
        rdir = rel(dp, pdir)
        parts = [] if rdir == "." else rdir.split("/")
        for fn in sorted(fns):
            fpath = os.path.join(dp, fn)
            frel = fn if not parts else f"{rdir}/{fn}"
            if fn.endswith(".gdextension"):
                ini = parse_ini(read_text(fpath))
                libs = ini.get("libraries", {})
                ext = {"file": frel, "entry_symbol": ini.get("configuration", {}).get("entry_symbol", ""),
                       "libraries": {}}
                for k, v in sorted(libs.items()):
                    lp = v.replace("res://", "")
                    ext["libraries"][k] = {"path": lp, "present": os.path.isfile(os.path.join(pdir, lp))}
                res["extensions"].append(ext)
                continue
            if fn.endswith((".dll", ".so", ".dylib")):
                res["libraries"].append({"file": frel, "sha": file_sha(fpath), "bytes": os.path.getsize(fpath)})
                continue
            if not fn.endswith(".gd"):
                continue
            if is_test_path(parts):
                res["tests"].append(frel)
                continue
            text = read_text(fpath)
            res["scripts"] += 1
            info = scan_script(text, data)
            mapped = not (set(parts) & NO_MAP_DIRS)
            for cname, rx in CORE_MODULES:
                if rx.search(fn):
                    res["core"].append({"module": cname, "file": frel, "sha": sha(text, 10),
                                        "class_name": info["class_name"]})
            if info["class_name"] and mapped:
                c = info["class_name"]
                entry = {"name": c, "file": frel, "sha": sha(text, 10)}
                if c in seen_cls:
                    res["class_dupes"].append({"name": c, "files": [seen_cls[c], frel]})
                else:
                    seen_cls[c] = frel
                    res["classes"].append(entry)
            for cmd in info["commands"]:
                cmd = dict(cmd, file=frel)
                res["commands"].append(cmd)
            data_set.update(info["data"])
            for s in info["save_entries"]:
                res["save_entries"].append(f"{frel}:{s}")
            if "tools" not in parts:  # capture/probe harness output is not a save format
                for f in info["formats"]:
                    res["formats"].append(dict(f, file=frel))
            res["slot_api"].extend(f"{frel}:{n}" for n in info["slot_api"])
            res["slot_refs"] += info["slot_refs"]
            res["slot_class_refs"] += info["slot_class_refs"]
            if info["slot_refs"]:
                res["slot_files"] += 1
    res["data"] = sorted(data_set)
    res["classes"].sort(key=lambda c: c["name"])
    res["tests"].sort()
    return res


# ----------------------------------------------------------------------------- cross-project analysis
def class_index(projects):
    """{class_name: [{project, file, sha}]} over every project."""
    idx = {}
    for p in projects:
        for c in p["classes"]:
            idx.setdefault(c["name"], []).append({"project": p["project"], "file": c["file"], "sha": c["sha"]})
    return idx


def class_clashes(projects):
    out = []
    for name, defs in sorted(class_index(projects).items()):
        if len({d["project"] for d in defs}) < 2:
            continue
        shas = {d["sha"] for d in defs}
        files = {d["file"].rsplit("/", 1)[-1] for d in defs}
        out.append({
            "name": name, "defs": defs, "versions": len(shas),
            "status": "identical copies" if len(shas) == 1 else "drifted",
            "different_files": len(files) > 1,
        })
    for p in projects:
        for d in p["class_dupes"]:
            out.append({"name": d["name"], "defs": [{"project": p["project"], "file": f, "sha": ""} for f in d["files"]],
                        "versions": 2, "status": "defined twice in one project", "different_files": True})
    return out


def command_clashes(projects):
    by = {}
    for p in projects:
        for c in p["commands"]:
            by.setdefault(c["name"], []).append(dict(c, project=p["project"]))
    clashes = []
    for name, defs in sorted(by.items()):
        projs = {d["project"] for d in defs}
        sigs = {(d["kind"] if d["kind"] == "dispatch" else "ops", d["sig"]) for d in defs}
        modules = {d["file"].rsplit("/", 1)[-1] for d in defs}
        routes = {d["route"] for d in defs if d["route"]}
        reasons = []
        if len(projs) >= 2 and len(sigs) > 1:
            reasons.append("different argument shape")
        if len(projs) >= 2 and len(modules) > 1:
            reasons.append("owned by different modules")
        if len(routes) > 1:
            reasons.append("different route (" + "/".join(sorted(routes)) + ")")
        if reasons:
            clashes.append({"name": name, "kind": "same name", "reasons": reasons,
                            "defs": [{k: d[k] for k in ("project", "file", "kind", "route", "sig")} for d in defs]})
    # near-name overlaps: market_buy vs buy, sleep_rest vs rest (different projects)
    names = sorted(by)
    overlaps = []
    for a in names:
        for b in names:
            if a == b or not (a.endswith("_" + b) or a.startswith(b + "_")):
                continue
            pa = {d["project"] for d in by[a]}
            pb = {d["project"] for d in by[b]}
            if pa == pb:
                continue
            overlaps.append({"name": a, "kind": "overlaps " + b,
                             "reasons": [f"'{a}' ({', '.join(sorted(pa))}) looks like '{b}' ({', '.join(sorted(pb))})"],
                             "defs": [{k: d[k] for k in ("project", "file", "kind", "route", "sig")} for d in by[a]]})
    return clashes, overlaps


def core_copies(projects):
    out = {}
    for p in projects:
        for c in p["core"]:
            out.setdefault(c["module"], []).append(dict(c, project=p["project"]))
    rows = []
    for cname, _ in CORE_MODULES:
        defs = out.get(cname, [])
        rows.append({"module": cname, "copies": len(defs), "versions": len({d["sha"] for d in defs}),
                     "in_game": any(d["project"] == "game" for d in defs), "defs": defs})
    return rows


def save_formats(p):
    """Distinct (kind, owner) formats, dict round-trips counted apart."""
    fm = {}
    for f in p["formats"]:
        key = (f["kind"], f["owner"] or f["file"])
        fm.setdefault(key, f["file"])
    real = sorted(k for k in fm if k[0] != "dict")
    dicts = sorted(k for k in fm if k[0] == "dict")
    return real, dicts


def shared_needs(p, game_cls):
    """Game modules this project carries its own copy of, grouped by game top-level folder."""
    groups = {}
    for c in p["classes"]:
        if c["name"] in game_cls:
            gpath = game_cls[c["name"]]["file"]
            parts = gpath.split("/")
            grp = "/".join(parts[:2]) if parts[0] in ("core", "actors") and len(parts) > 2 else parts[0]
            groups.setdefault(grp, []).append(c["name"])
    return groups


def build_inventory(root):
    root = os.path.abspath(root)
    data = DataIndex(os.path.join(root, "data"))
    projs = find_projects(root)
    if not projs:
        raise FileNotFoundError(f"no game/project.godot or spikes/*/project.godot under {root}")
    projects = [scan_project(root, p, data) for p in projs]
    game = next((p for p in projects if p["project"] == "game"), None)
    game_cls = {c["name"]: c for c in game["classes"]} if game else {}
    cmd_clashes, cmd_overlaps = command_clashes(projects)
    cls_clashes = class_clashes(projects)
    for p in projects:
        real, dicts = save_formats(p)
        p["save_formats"] = [{"kind": k, "owner": o} for k, o in real]
        p["dict_roundtrips"] = [o for _, o in dicts]
        p["shared_needs"] = shared_needs(p, game_cls) if p["project"] != "game" else {}
        p["new_classes"] = [c["name"] for c in p["classes"] if c["name"] not in game_cls]
        dll = sorted({(os.path.basename(l["file"]).split(".")[0], l["sha"]) for l in p["libraries"]})
        p["dll_builds"] = [f"{n}@{s}" for n, s in dll]
    spikes = [p for p in projects if p["project"] != "game"]
    spike_classes = sorted({c["name"] for p in spikes for c in p["classes"]})
    return {
        "tool": "integration_map", "version": TOOL_VERSION,
        "generated": time.strftime("%Y-%m-%d %H:%M:%S"),
        "root": root,
        "projects": projects,
        "spike_classes": spike_classes,
        "command_clashes": cmd_clashes,
        "command_overlaps": cmd_overlaps,
        "class_clashes": cls_clashes,
        "core_copies": core_copies(projects),
        "totals": {
            "projects": len(projects), "spikes": len(spikes),
            "spike_class_names": len(spike_classes),
            "spike_class_names_new": len([c for c in spike_classes if c not in game_cls]),
            "command_clashes": len(cmd_clashes), "command_overlaps": len(cmd_overlaps),
            "class_name_clashes": len([c for c in cls_clashes if c["status"] != "identical copies"]),
            "class_name_identical_copies": len([c for c in cls_clashes if c["status"] == "identical copies"]),
            "save_formats": sum(len(p["save_formats"]) for p in spikes),
            "test_suites": sum(len(p["tests"]) for p in spikes),
        },
    }


# ----------------------------------------------------------------------------- class targets (draft)
# Spike subfolder -> game folder, for classes that are not in game/ yet.
DIR_MAP = [
    (r"^core/commands/", "core/commands/"),
    (r"^core/", "core/"),
    (r"^hamlet/", "world/hamlet/"),
    (r"^villagers/", "people/villagers/"),
    (r"^grammar/", "world/grammar/"),
    (r"^nav/", "world/nav/"),
    (r"^scenes/", "scenes/hamlet/"),
    (r"^dungeon/", "world/dungeon/"),
    (r"^dungeons/", "world/dungeon/"),
    (r"^surfaces/", "surfaces/"),
    (r"^ops/", "world/structures/ops/"),
    (r"^builders/", "world/structures/"),
    (r"^quests/", "quests/"),
    (r"^ui/", "ui/"),
    (r"^bestiary/", "monsters/"),
    (r"^crafting/", "crafting/"),
    (r"^craft/", "crafting/"),
    (r"^crime/", "crime/"),
    (r"^gather/", "gather/"),
    (r"^stealth/", "stealth/"),
    (r"^new_game/", "ui/new_game/"),
    (r"^notables/", "people/notables/"),
    (r"^progression/", "progression/"),
    (r"^battle/", "combat/battle/"),
    (r"^civic/", "economy/"),
    (r"^scale/", "world/scale/"),
    (r"^travel/", "travel/"),
    (r"^actors/player/", "actors/player/"),
    (r"^actors/critters/", "actors/critters/"),
    (r"^actors/", "actors/player/"),
    (r"^world/plans/", "world/plans/"),
    (r"^world/", "world/"),
    (r"^rig/", "rig/"),
    (r"^combat/", "combat/"),
    (r"^rendering/", "rendering/"),
    (r"^audio/", "audio/"),
]
# Class-name rules applied before the folder map (canonical merges).
NAME_RULES = [
    (r"DataRoot$", "game/core/data_root.gd"),
    (r"^(Cc|Craft|Sg|M5Quest|M6Notables|M7|M8|Plan|Villager)Rng$", "game/core/rng.gd"),
    (r"^(Cc|Sg|M8)Session$", "game/core/game_session.gd"),
    (r"^M6ChronicleFormat$", "game/core/chronicle_format.gd"),
    (r"^ValleySave$", "game/core/save_game.gd"),
    (r"^CcData$", "game/crime/crime_data.gd"),
    (r"^SgData$", "game/gather/gather_data.gd"),
    (r"^KitHost$", "game/world/dungeon_builder.gd"),
    (r"^BiomeLoader$", "game/world/structures/m4_biome_data.gd"),
    (r"(Capture|Render|Sheet|Showcase|Probe)", TEST_PROJECT),
    (r"^StreamWalker$", TEST_PROJECT),
]


def draft_target(name, defs, game_cls):
    if name in game_cls:
        return "game/" + game_cls[name]["file"]
    for rx, tgt in NAME_RULES:
        if re.search(rx, name):
            return tgt
    src = canonical_def(defs)
    f = src["file"]
    if f.startswith("tools/") or "/tools/" in f:
        return TEST_PROJECT
    for rx, g in DIR_MAP:
        m = re.match(rx, f)
        if m:
            return "game/" + g + f[m.end():]
    return "game/" + f


PREFERRED = ["spikes/hamlet"]  # the playable M3 release wins ties inside a milestone


def canonical_def(defs):
    return sorted(defs, key=lambda d: (ms_rank(milestone_of(d["project"])),
                                       0 if d["project"] in PREFERRED else 1, d["project"]))[0]


def class_rows(inv):
    game = next((p for p in inv["projects"] if p["project"] == "game"), None)
    game_cls = {c["name"]: c for c in game["classes"]} if game else {}
    idx = class_index([p for p in inv["projects"] if p["project"] != "game"])
    rows = []
    for name in inv["spike_classes"]:
        defs = idx[name]
        src = canonical_def(defs)
        versions = len({d["sha"] for d in defs} | ({"g:" + game_cls[name]["sha"]} if name in game_cls else set()))
        if name in game_cls:
            same = sum(1 for d in defs if d["sha"] == game_cls[name]["sha"])
            status = "in game" + (f"; {len(defs) - same} drifted spike cop{'y' if len(defs) - same == 1 else 'ies'}"
                                  if len(defs) - same else "; spike copies identical")
        else:
            status = "new" + (f"; {len(defs)} copies, {versions} versions" if len(defs) > 1 else "")
        rows.append({"name": name, "target": draft_target(name, defs, game_cls),
                     "source": f"{src['project']}/{src['file']}",
                     "also": sorted({d["project"] for d in defs if d is not src}), "status": status})
    return rows


# ----------------------------------------------------------------------------- doc tables
def md_cell(s):
    return str(s).replace("|", "\\|").replace("\n", " ")


def between(text, key):
    b, e = MARK[key]
    i, j = text.find(b), text.find(e)
    if i < 0 or j < 0 or j < i:
        return None
    return text[i + len(b):j]


def table_rows(block):
    """Markdown table rows as lists of cells (header and separator dropped)."""
    rows = []
    for line in block.split("\n"):
        s = line.strip()
        if not s.startswith("|"):
            continue
        cells = [c.strip() for c in re.split(r"(?<!\\)\|", s.strip("|"))]
        if all(re.fullmatch(r":?-{3,}:?", c) for c in cells if c):
            continue
        rows.append(cells)
    return rows[1:] if rows else []


def unwrap(cell):
    return cell.strip().strip("`").strip()


def check_doc(inv, doc_path):
    text = read_text(doc_path)
    problems, notes = [], []
    spikes = [p["project"] for p in inv["projects"]]
    sblock = between(text, "spikes")
    cblock = between(text, "classes")
    if sblock is None:
        problems.append(f"spike map markers not found ({MARK['spikes'][0]} ... {MARK['spikes'][1]})")
    if cblock is None:
        problems.append(f"class map markers not found ({MARK['classes'][0]} ... {MARK['classes'][1]})")
    if sblock is not None:
        seen = {}
        for r in table_rows(sblock):
            p = unwrap(r[0]).rstrip("/")
            seen[p] = seen.get(p, 0) + 1
        for p in spikes:
            if p not in seen:
                problems.append(f"missing project: {p}")
            elif seen[p] > 1:
                problems.append(f"project listed {seen[p]} times: {p}")
        for p in sorted(set(seen) - set(spikes)):
            notes.append(f"spike map lists {p}, which has no project.godot")
    if cblock is not None:
        seen = {}
        for r in table_rows(cblock):
            if len(r) < 2:
                problems.append(f"class map row has fewer than 2 cells: {' | '.join(r)}")
                continue
            name, tgt = unwrap(r[0]), unwrap(r[1])
            seen.setdefault(name, []).append(tgt)
        for name in inv["spike_classes"]:
            if name not in seen:
                problems.append(f"missing class_name: {name}")
            elif len(seen[name]) > 1:
                problems.append(f"class_name mapped {len(seen[name])} times: {name} -> {', '.join(seen[name])}")
        for name, tgts in sorted(seen.items()):
            for t in tgts:
                if t.lower() != TEST_PROJECT and not (t.startswith("game/") and t.endswith(".gd")):
                    problems.append(f"bad target for {name}: '{t}' (want game/<path>.gd or '{TEST_PROJECT}')")
        stale = sorted(set(seen) - set(inv["spike_classes"]))
        for name in stale:
            notes.append(f"class map lists {name}, which no spike defines any more")
    # generated sections drift: warning only
    for key, gen in (("clashes", render_clashes(inv)), ("facts", render_facts(inv))):
        block = between(text, key)
        if block is not None and block.strip() != gen.strip():
            notes.append(f"generated section '{key}' is stale; regenerate with --emit-sections")
    return problems, notes


# ----------------------------------------------------------------------------- renderers
def render_facts(inv):
    projects = [p for p in inv["projects"] if p["project"] != "game"]
    clash_by = {}
    for c in inv["command_clashes"]:
        for d in c["defs"]:
            clash_by.setdefault(d["project"], set()).add(c["name"])
    cls_by = {}
    for c in inv["class_clashes"]:
        if c["status"] == "identical copies":
            continue
        for d in c["defs"]:
            cls_by.setdefault(d["project"], set()).add(c["name"])
    lines = ["| Spike | Milestone | New classes | Shared modules it carries (copies of game/) | Native libs |"
             " Command clashes | class_name clashes | Save formats | Per-slot methods |",
             "|---|---|---:|---|---|---|---|---|---:|"]
    for p in sorted(projects, key=lambda p: (-ms_rank(p["milestone"]), p["project"])):
        needs = ", ".join(f"{g} ({len(v)})" for g, v in sorted(p["shared_needs"].items())) or "none"
        cmds = ", ".join(f"`{n}`" for n in sorted(clash_by.get(p["project"], ()))) or "none"
        clss = ", ".join(f"`{n}`" for n in sorted(cls_by.get(p["project"], ())))
        if len(cls_by.get(p["project"], ())) > 8:
            clss = f"{len(cls_by[p['project']])} (see clashes table)"
        fm = ", ".join(f"{k} ({o})" for k, o in ((f["kind"], f["owner"]) for f in p["save_formats"])) or "none"
        if p["dict_roundtrips"]:
            fm += f"; {len(p['dict_roundtrips'])} to_dict/from_dict"
        libs = ", ".join(p["dll_builds"]) or "none (pure GDScript)"
        lines.append(f"| `{p['project']}` | {p['milestone']} | {len(p['new_classes'])} | {md_cell(needs)} | {libs} | "
                     f"{md_cell(cmds)} | {md_cell(clss or 'none')} | {md_cell(fm)} | {len(p['slot_api'])} |")
    return "\n".join(lines)


def render_clashes(inv):
    out = ["**Command names** (same name defined in two projects with a different shape or owner, "
           "or near-duplicate names that will confuse a single CommandOps registry):", "",
           "| Command | Problem | Where |", "|---|---|---|"]
    for c in inv["command_clashes"] + inv["command_overlaps"]:
        where = "; ".join(sorted({f"{d['project']} ({d['kind']}{', ' + d['route'] if d['route'] else ''})"
                                  for d in c["defs"]}))
        out.append(f"| `{c['name']}` | {md_cell(c['kind'] + ': ' + ', '.join(c['reasons']))} | {md_cell(where)} |")
    if len(out) == 4:
        out.append("| none | | |")
    out += ["", "**class_names defined differently in two or more projects** (Godot allows one global "
            "class per name, so each needs one canonical copy before the merge):", "",
            "`*` marks a project whose copy differs from game/'s.", "",
            "| class_name | Versions | Projects |", "|---|---:|---|"]
    n = 0
    for c in inv["class_clashes"]:
        if c["status"] == "identical copies":
            continue
        n += 1
        gsha = next((d["sha"] for d in c["defs"] if d["project"] == "game"), None)
        projs = ", ".join(sorted({d["project"].replace("spikes/", "") + ("*" if gsha and d["sha"] != gsha else "")
                                  for d in c["defs"]}))
        extra = " (different file names)" if c["different_files"] else ""
        if c["status"] == "defined twice in one project":
            extra = " (defined twice in one project)"
        out.append(f"| `{c['name']}` | {c['versions']}{extra} | {md_cell(projs)} |")
    if n == 0:
        out.append("| none | | |")
    ident = [c["name"] for c in inv["class_clashes"] if c["status"] == "identical copies"]
    out += ["", f"Identical copies (no conflict, just delete the spare copies): {len(ident)} class_names"
            + (": " + ", ".join(f"`{x}`" for x in ident) if ident else "") + ".", "",
            "**Shared core copies** (one canonical copy each; JOB-029 reports the drift in detail):", "",
            "| Module | Copies | Distinct versions | In game/ |", "|---|---:|---:|---|"]
    for r in inv["core_copies"]:
        out.append(f"| {r['module']} | {r['copies']} | {r['versions']} | {'yes' if r['in_game'] else 'no'} |")
    return "\n".join(out)


def render_spike_rows(inv, keep=None):
    keep = keep or {}
    lines = ["| Project | Milestone | Step | Role |", "|---|---|---|---|"]
    for p in sorted(inv["projects"], key=lambda p: (ms_rank(p["milestone"]) * -1 if p["project"] != "game" else -99,
                                                      p["project"])):
        k = keep.get(p["project"])
        if k:
            lines.append("| " + " | ".join([f"`{p['project']}`"] + k[1:]) + " |")
        else:
            role = "integration target" if p["project"] == "game" else "TODO"
            lines.append(f"| `{p['project']}` | {p['milestone']} | TODO | {role} |")
    return "\n".join(lines)


def render_class_rows(inv, keep=None):
    keep = keep or {}
    lines = ["| class_name | Target | Newest spike copy | Also in | Status |", "|---|---|---|---|---|"]
    for r in class_rows(inv):
        tgt = keep.get(r["name"], r["target"])
        also = ", ".join(a.replace("spikes/", "") for a in r["also"]) or "-"
        tcell = tgt if tgt == TEST_PROJECT else f"`{tgt}`"
        lines.append(f"| `{r['name']}` | {tcell} | `{r['source']}` | {md_cell(also)} | {md_cell(r['status'])} |")
    return "\n".join(lines)


def emit_sections(inv, out_path, from_doc=None):
    keep_cls, keep_sp = {}, {}
    if from_doc:
        text = read_text(from_doc)
        cb, sb = between(text, "classes"), between(text, "spikes")
        for r in table_rows(cb or ""):
            if len(r) >= 2:
                keep_cls[unwrap(r[0])] = unwrap(r[1])
        for r in table_rows(sb or ""):
            keep_sp[unwrap(r[0]).rstrip("/")] = r
    parts = []
    for key, body in (("facts", render_facts(inv)), ("clashes", render_clashes(inv)),
                      ("spikes", render_spike_rows(inv, keep_sp)), ("classes", render_class_rows(inv, keep_cls))):
        b, e = MARK[key]
        parts.append(f"{b}\n{body}\n{e}\n")
    with open(out_path, "w", encoding="utf-8", newline="") as f:
        f.write("\n".join(parts))


def render_report(inv):
    t = inv["totals"]
    L = ["# Spike integration inventory", "",
         f"Generated by `tools/integration_map/integration_map.py` v{inv['version']} on {inv['generated']}.", "",
         f"- projects: {t['projects']} ({t['spikes']} spikes + game/)",
         f"- spike class_names: {t['spike_class_names']} ({t['spike_class_names_new']} not in game/ yet)",
         f"- command clashes: {t['command_clashes']} (+{t['command_overlaps']} near-name overlaps)",
         f"- class_name clashes (drifted): {t['class_name_clashes']}; identical copies: "
         f"{t['class_name_identical_copies']}",
         f"- save formats brought by spikes: {t['save_formats']}",
         f"- spike test scripts: {t['test_suites']}", "",
         "## Projects", "",
         "| Project | MS | Main scene | Scripts | class_names (new) | Tests | Commands | Data refs | "
         "Save entries | Save formats | player_slot refs (files) | Per-slot methods | Native libs |",
         "|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|"]
    for p in inv["projects"]:
        L.append(f"| `{p['project']}` | {p['milestone']} | `{p['main_scene'].replace('res://', '')}` | {p['scripts']} | "
                 f"{len(p['classes'])} ({len(p['new_classes'])}) | {len(p['tests'])} | {len(p['commands'])} | "
                 f"{len(p['data'])} | {len(p['save_entries'])} | {len(p['save_formats'])} | "
                 f"{p['slot_refs']} ({p['slot_files']}) | {len(p['slot_api'])} | {', '.join(p['dll_builds']) or '-'} |")
    L += ["", "## Clashes", "", render_clashes(inv), "", "## Per-milestone facts", "", render_facts(inv), ""]
    for p in inv["projects"]:
        L += [f"## `{p['project']}` ({p['milestone']})", ""]
        if p["autoloads"]:
            L.append(f"- autoloads: {', '.join(p['autoloads'])}")
        for e in p["extensions"]:
            libs = ", ".join(f"{k}={v['path']}{'' if v['present'] else ' (MISSING)'}" for k, v in e["libraries"].items())
            L.append(f"- extension `{e['file']}` ({e['entry_symbol']}): {libs}")
        for lib in p["libraries"]:
            L.append(f"- native lib `{lib['file']}` sha256:{lib['sha']} ({lib['bytes']:,} bytes)")
        L.append(f"- class_names ({len(p['classes'])}): " + (", ".join(c["name"] for c in p["classes"]) or "none"))
        if p["new_classes"] and p["project"] != "game":
            L.append(f"- not in game/ ({len(p['new_classes'])}): " + ", ".join(p["new_classes"]))
        if p["shared_needs"]:
            L.append("- carries copies of game/ modules: " +
                     "; ".join(f"{g}: {', '.join(v)}" for g, v in sorted(p["shared_needs"].items())))
        if p["commands"]:
            by_kind = {}
            for c in p["commands"]:
                by_kind.setdefault(c["kind"], []).append(c["name"])
            for k, v in by_kind.items():
                L.append(f"- commands ({k}, {len(v)}): " + ", ".join(f"`{n}`" for n in v))
        L.append(f"- data read ({len(p['data'])}): " + (", ".join(f"`{d}`" for d in p["data"]) or "none found"))
        if p["save_entries"]:
            L.append(f"- save/load entry points ({len(p['save_entries'])}): " + ", ".join(p["save_entries"][:40])
                     + (" ..." if len(p["save_entries"]) > 40 else ""))
        L.append("- save formats: " + (", ".join(f"{f['kind']} ({f['owner']})" for f in p["save_formats"]) or "none")
                 + (f"; to_dict/from_dict in {len(p['dict_roundtrips'])} classes" if p["dict_roundtrips"] else ""))
        L.append(f"- player_slot: {p['slot_refs']} refs in {p['slot_files']} scripts; PlayerSlot(s): "
                 f"{p['slot_class_refs']} refs")
        if p["slot_api"]:
            L.append(f"- public per-slot methods, CommandOps candidates ({len(p['slot_api'])}): " + ", ".join(p["slot_api"][:30])
                     + (" ..." if len(p["slot_api"]) > 30 else ""))
        L.append(f"- tests ({len(p['tests'])}): " + (", ".join(p["tests"]) or "none"))
        L.append("")
    return "\n".join(L)


# ----------------------------------------------------------------------------- main
def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--root", default=".", help="repo root (default: .)")
    ap.add_argument("--out", help="write the Markdown inventory here")
    ap.add_argument("--json", help="write the JSON inventory here")
    ap.add_argument("--check", metavar="DOC", help="check DOC's spike map and class map; exit 1 on gaps")
    ap.add_argument("--emit-sections", metavar="FILE", help="write the generated doc sections to FILE")
    ap.add_argument("--from-doc", metavar="DOC", help="with --emit-sections: keep targets already chosen in DOC")
    ap.add_argument("--quiet", action="store_true", help="print only the summary line")
    a = ap.parse_args(argv)
    try:
        inv = build_inventory(a.root)
    except (OSError, ValueError) as e:
        print(f"integration_map: {e}", file=sys.stderr)
        return 2
    t = inv["totals"]
    if a.out:
        with open(a.out, "w", encoding="utf-8", newline="") as f:
            f.write(render_report(inv))
    if a.json:
        with open(a.json, "w", encoding="utf-8", newline="") as f:
            json.dump(inv, f, indent=1, sort_keys=False)
            f.write("\n")
    if a.emit_sections:
        emit_sections(inv, a.emit_sections, a.from_doc)
    print(f"integration_map: {t['spikes']} spikes + game, {t['spike_class_names']} spike class_names "
          f"({t['spike_class_names_new']} new), {t['command_clashes']} command clashes "
          f"(+{t['command_overlaps']} overlaps), {t['class_name_clashes']} class_name clashes, "
          f"{t['save_formats']} save formats, {t['test_suites']} spike test scripts")
    if a.check:
        if not os.path.isfile(a.check):
            print(f"integration_map: no such doc {a.check}", file=sys.stderr)
            return 2
        problems, notes = check_doc(inv, a.check)
        for n in notes:
            print(f"note: {n}")
        for p in problems:
            print(f"MISSING: {p}" if p.startswith("missing") else f"ERROR: {p}")
        if problems:
            print(f"check: FAIL ({len(problems)} problems in {a.check})")
            return 1
        print(f"check: OK ({t['projects']} projects and {t['spike_class_names']} class_names mapped in {a.check})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
