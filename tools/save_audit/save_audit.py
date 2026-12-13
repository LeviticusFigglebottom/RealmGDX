#!/usr/bin/env python3
"""Save-format audit: every persistence entry point in game/ and spikes/ (and Chronicle's C++ saver),
what it writes, and the save-envelope chunk it maps to (OFFLOAD JOB-035, docs/SAVES.md).

An entry point is
  * a GDScript function named one of NAMES (save, load, to_dict, from_dict, save_json, load_json,
    save_snapshot, load_snapshot, save_bundle, load_bundle, load_prefs, snapshot, encode, decode,
    encode_delta, apply_delta), or
  * any GDScript function that writes outside memory: FileAccess.open/open_compressed/open_encrypted
    with a WRITE mode, ConfigFile .save(), ResourceSaver.save(), store_var(), or `return var_to_bytes(`, or
  * a C++ function in chronicle/src or chronicle/gdx/src named one of CPP_NAMES.
Paths with a `tests` or `.godot` component are skipped.

For each entry point the audit guesses: format, checksum, whether data is keyed by player slot, how
64-bit integers survive (hex64 tags, hex strings, native binary, or unguarded JSON numbers), and whether a
version field exists. "(file)" means the evidence is elsewhere in the same file, not in the function.

  --out FILE.md    Markdown report        --json FILE.json   JSON report
  --check DOC.md   exit 1 unless every entry point is mapped in DOC's table (between the save-audit:map
                   markers) to a known chunk, and every mapped row still matches an entry point

Read-only. Python 3.11+ standard library only.
Exit codes: 0 ok; 1 --check found problems; 2 bad arguments or unreadable input.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
from dataclasses import asdict, dataclass, field

sys.dont_write_bytecode = True                                     # keep the repo clean under python3 -I
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))   # works under python3 -I
import envelope  # noqa: E402

TOOL_VERSION = "1.0"
SCAN_ROOTS = ("game", "spikes")
CPP_ROOTS = ("chronicle/src", "chronicle/gdx/src")
SKIP_PARTS = {"tests", ".godot"}

NAMES = {
    "save", "load", "to_dict", "from_dict", "save_json", "load_json", "save_snapshot", "load_snapshot",
    "save_bundle", "load_bundle", "load_prefs", "snapshot", "encode", "decode", "encode_delta", "apply_delta",
}
CPP_NAMES = {"save", "load", "save_bytes", "load_bytes", "peek", "encode_delta", "apply_delta",
             "save_snapshot", "load_snapshot"}
WRITE_NAMES = {"save", "save_json", "to_dict", "save_snapshot", "save_bundle", "snapshot", "encode",
               "encode_delta", "save_bytes"}
READ_NAMES = {"load", "load_json", "from_dict", "load_snapshot", "load_bundle", "load_prefs", "decode",
              "apply_delta", "load_bytes", "peek"}

MAP_BEGIN = "<!-- save-audit:map:begin -->"
MAP_END = "<!-- save-audit:map:end -->"
NONE_REASONS = {
    "plan-cache": "regenerated from seed; SIM_CONTRACT 15.4 says the plan cache is never part of a save",
    "derived": "recomputed from Chronicle + seed on load; caching it would duplicate contract state",
    "client-prefs": "per-player client preferences live beside the save, not in it (MULTIPLAYER_READY rule 10)",
    "tooling": "dev/CI tool output (goldens, perf reports, captures), not game state",
    "debug-log": "debug log file",
    "data-loader": "reads shipped data/config files, not save state",
    "cache": "disposable render/region cache",
}

# --------------------------------------------------------------------------------------------- patterns
GD_FUNC = re.compile(r"^(?P<ind>[ \t]*)(?:static\s+)?func\s+(?P<name>\w+)\s*\(")
CPP_DEF = re.compile(r"^(?![ \t]|//|#|return\b)[^;{}]*?\b(?:(?P<cls>\w+)::)?(?P<name>\w+)\s*\(")
SINKS_GD = [
    ("FileAccess.write", re.compile(r"FileAccess\.open(?:_compressed|_encrypted\w*)?\s*\(.*FileAccess\.(?:WRITE|READ_WRITE|WRITE_READ)\b")),
    ("ConfigFile.save", re.compile(r"\b\w+\.save(?:_encrypted\w*)?\s*\(")),     # only with ConfigFile in the body
    ("ResourceSaver.save", re.compile(r"\bResourceSaver\.save\s*\(")),
    ("store_var", re.compile(r"\.store_var\s*\(")),
    ("var_to_bytes", re.compile(r"\breturn\s+var_to_bytes\s*\(")),
]
SINKS_CPP = [("fopen.write", re.compile(r"fopen\s*\([^;]*\"w")), ("ofstream", re.compile(r"\bofstream\b"))]

FMT_RULES = [   # (format, regex) checked in order against the function body
    ("json-text", re.compile(r"\bJSON\.(?:stringify|parse|parse_string|new)\b|\bJSON\.new\s*\(")),
    ("godot-variant-binary", re.compile(r"\b(?:var_to_bytes|bytes_to_var|store_var|get_var)\s*\(")),
    ("configfile", re.compile(r"\bConfigFile\b")),
    ("godot-resource", re.compile(r"\bResourceSaver\b")),
    ("text", re.compile(r"\.store_(?:string|line|csv_line)\s*\(")),
    ("binary", re.compile(r"\.store_(?:buffer|8|16|32|64)\s*\(|\bStreamPeerBuffer\b|\bencode_u(?:8|16|32|64)\b")),
]
BUNDLE_JSON = re.compile(r"\bJSON\b")
BUNDLE_BIN = re.compile(r"rlmsav|RLMSAVE|\.save_snapshot\s*\(")
PREFILTER_GD = re.compile(r"func\s+(?:" + "|".join(sorted(NAMES)) + r")\s*\(|FileAccess\.open|ConfigFile|ResourceSaver|"
                          r"store_var|var_to_bytes")
CPP_FMT_RULES = [
    ("dlt2-binary", re.compile(r"DLT2|0x32544C44|encode_delta|apply_delta|kRowTables")),
    ("rlmsave-binary", re.compile(r"kMagic|RLMSAVE|save_bytes|load_bytes|->save\s*\(|->load\w*\s*\(|ch_->")),
    ("json-text", re.compile(r"(?i)json|preset")),
]
CHECKSUM_RULES = [
    ("sha256", re.compile(r"(?i)sha256|HASH_SHA256")),
    ("crc32", re.compile(r"(?i)\bcrc32\b|\bcrc\b")),
    ("hash64", re.compile(r"state_hash|checksum|hash_variant|_hash_hex|_canonical_hash|hash_chunk")),
]
SLOT_RX = re.compile(r"\bplayer_slot\w*|\bp_slot\b|\bslots?\b|\b_slots\b|\bslot_\w+|\w+_slot\b|\bslot\s*\)")
INT64_RULES = [
    ("hex64-tag", re.compile(r"encode_json_lossless|decode_json_lossless|HEX64_TAG|\$i64")),
    ("i64-decimal-tag", re.compile(r"__i64__|I64_TAG")),
    ("hex64-string", re.compile(r"\bto_hex64\s*\(|\bfrom_hex64\s*\(|_hex\"\s*[\]:]")),
    ("decimal-string", re.compile(r"\bstr\(\s*(?:world_seed|seed|int\()")),
]
VERSION_RX = re.compile(r"\bversion\b|\bschema_version\b|\bFORMAT_VERSION\b|\bSCHEMA_VERSION\b|\bSTATE_VERSION\b|"
                        r"\bBUNDLE_VERSION\b|\bVERSION\b|\"v\"\s*:|\bv\s*=\s*VERSION|\bchunk_version\b|"
                        r"\bSAVE_FORMAT\b|\bDLT2\b|\bformat_version\b|\bCONTRACT_VERSION_\w+")


@dataclass
class EntryPoint:
    id: str
    path: str
    function: str
    line: int
    lang: str
    family: str
    triggers: list[str] = field(default_factory=list)
    direction: str = ""
    format: str = ""
    checksum: str = ""
    slot_keyed: str = ""
    int64: str = ""
    version: str = ""


# --------------------------------------------------------------------------------------------- scanning
def _strip_comment(line: str, marker: str) -> str:
    """Drop a trailing comment that starts outside string literals."""
    q = None
    i = 0
    while i < len(line):
        ch = line[i]
        if q:
            if ch == "\\":
                i += 2
                continue
            if ch == q:
                q = None
        elif ch in "\"'":
            q = ch
        elif line.startswith(marker, i):
            return line[:i]
        i += 1
    return line


def _family(rel: str) -> str:
    parts = rel.split("/")
    if parts[0] == "spikes" and len(parts) > 1:
        return "spikes/" + parts[1]
    return parts[0]


def _iter_files(root: str, rel_roots, exts):
    for rr in rel_roots:
        base = os.path.join(root, rr)
        if not os.path.isdir(base):
            continue
        for dp, dns, fns in os.walk(base):
            dns[:] = sorted(d for d in dns if d not in SKIP_PARTS)
            for fn in sorted(fns):
                if fn.endswith(exts):
                    full = os.path.join(dp, fn)
                    yield full, os.path.relpath(full, root).replace(os.sep, "/")


def _read(path: str) -> str:
    with open(path, "r", encoding="utf-8", errors="replace", newline="") as f:
        return f.read()


def gd_lines(text: str) -> list[tuple[str, bool]]:
    """Physical lines with comments removed, each flagged True when it starts inside an open string
    literal or bracket (a continuation line that must not end a function)."""
    out = []
    q = None            # current quote: '"', "'", '"""' or None
    depth = 0
    special = re.compile(r"[\"'#()\[\]{}]")
    for line in text.splitlines():
        cont = q is not None or depth > 0
        if not cont and not special.search(line):
            out.append((line, False))                    # fast path: nothing to track on this line
            continue
        buf = []
        i = 0
        while i < len(line):
            ch = line[i]
            if q:
                if ch == "\\":
                    buf.append(line[i:i + 2])
                    i += 2
                    continue
                if line.startswith(q, i):
                    buf.append(q)
                    i += len(q)
                    q = None
                    continue
                buf.append(ch)
                i += 1
                continue
            if line.startswith('"""', i):
                q = '"""'
                buf.append(q)
                i += 3
                continue
            if ch in "\"'":
                q = ch
            elif ch == "#":
                break
            elif ch in "([{":
                depth += 1
            elif ch in ")]}":
                depth = max(0, depth - 1)
            buf.append(ch)
            i += 1
        out.append(("".join(buf), cont))
    return out


def gd_functions(text: str, lines: list[tuple[str, bool]] | None = None):
    """Return ([(name, line_no, body_text)], top_level_text) for a GDScript file."""
    lines = gd_lines(text) if lines is None else lines
    funcs, top = [], []
    i = 0
    while i < len(lines):
        s, cont = lines[i]
        m = None if cont else GD_FUNC.match(s)
        if not m:
            top.append(s)
            i += 1
            continue
        ind = len(m.group("ind").expandtabs(4))
        start = i
        j = i + 1
        while j < len(lines):
            s2, c2 = lines[j]
            if s2.strip() and not c2:
                e = s2.expandtabs(4)
                if len(e) - len(e.lstrip()) <= ind:
                    break
            j += 1
        funcs.append((m.group("name"), start + 1, "\n".join(x for x, _ in lines[start:j])))
        i = j
    return funcs, "\n".join(top)


def cpp_functions(text: str):
    lines = [_strip_comment(l, "//") for l in text.splitlines()]
    out = []
    i = 0
    while i < len(lines):
        m = CPP_DEF.match(lines[i])
        if not m or m.group("name") not in CPP_NAMES or lines[i].rstrip().endswith(";"):
            i += 1
            continue
        depth, j, opened = 0, i, False
        while j < len(lines):
            depth += lines[j].count("{") - lines[j].count("}")
            opened = opened or "{" in lines[j]
            if lines[j].rstrip().endswith(";") and not opened:
                break                                    # multi-line declaration
            if opened and depth <= 0:
                break
            j += 1
        if opened:
            out.append((m.group("name"), i + 1, "\n".join(lines[i:j + 1])))
        i = j + 1
    return out


def _first(rules, text):
    for name, rx in rules:
        if rx.search(text):
            return name
    return ""


def _classify(ep: EntryPoint, body: str, ftext: str, ret_dict: bool) -> None:
    if ep.lang == "cpp":
        ep.format = _first(CPP_FMT_RULES, body) or _first(CPP_FMT_RULES, ftext) or "binary"
    else:
        if BUNDLE_JSON.search(body) and BUNDLE_BIN.search(body):
            ep.format = "json+rlmsave-bundle"
        else:
            ep.format = _first(FMT_RULES, body)
        if not ep.format:
            if ep.function in ("to_dict", "from_dict", "snapshot", "save_snapshot", "load_snapshot") or ret_dict:
                ep.format = "dict"
            else:
                ep.format = "unknown"
    ck = _first(CHECKSUM_RULES, body)
    ep.checksum = ck or ((_first(CHECKSUM_RULES, ftext) + " (file)") if _first(CHECKSUM_RULES, ftext) else "none")
    ep.slot_keyed = "yes" if SLOT_RX.search(body) else ("file" if SLOT_RX.search(ftext) else "no")
    i64 = _first(INT64_RULES, body)
    if i64:
        ep.int64 = i64
    elif ep.format in ("godot-variant-binary", "binary", "rlmsave-binary", "dlt2-binary"):
        ep.int64 = "native-binary"
    elif ep.format in ("configfile", "godot-resource", "text", "unknown"):
        ep.int64 = "n/a"
    elif _first(INT64_RULES, ftext):
        ep.int64 = _first(INT64_RULES, ftext) + " (file)"
    else:
        ep.int64 = "json-number (unsafe > 2^53)"
    ep.version = "yes" if VERSION_RX.search(body) else ("file" if VERSION_RX.search(ftext) else "no")
    if ep.function in WRITE_NAMES or (not ep.function in READ_NAMES and ep.triggers != ["name"]):
        ep.direction = "write"
    else:
        ep.direction = "read"


def scan(root: str, include_cpp: bool = True) -> list[EntryPoint]:
    eps: dict[str, EntryPoint] = {}
    for full, rel in _iter_files(root, SCAN_ROOTS, (".gd",)):
        text = _read(full)
        if not PREFILTER_GD.search(text):
            continue
        glines = gd_lines(text)
        funcs, top = gd_functions(text, glines)
        clean_all = "\n".join(x for x, _ in glines)
        for name, line, body in funcs + [("<top>", 1, top)]:
            trig = []
            if name in NAMES:
                trig.append("name")
            for sname, rx in SINKS_GD:
                if rx.search(body) and (sname != "ConfigFile.save" or "ConfigFile" in body):
                    trig.append(sname)
            if not trig:
                continue
            ep = EntryPoint(f"{rel}::{name}", rel, name, line, "gd", _family(rel), trig)
            first = body.splitlines()[0] if body else ""
            _classify(ep, body, clean_all, "-> Dictionary" in first)
            eps[ep.id] = ep
    if include_cpp:
        for full, rel in _iter_files(root, CPP_ROOTS, (".cpp",)):
            text = _read(full)
            clean_all = "\n".join(_strip_comment(l, "//") for l in text.splitlines())
            for name, line, body in cpp_functions(text):
                if f"{rel}::{name}" in eps:
                    continue                             # overloads: first definition wins
                trig = ["name"] + [s for s, rx in SINKS_CPP if rx.search(body)]
                ep = EntryPoint(f"{rel}::{name}", rel, name, line, "cpp", _family(rel), trig)
                _classify(ep, body, clean_all, False)
                eps[ep.id] = ep
    return sorted(eps.values(), key=lambda e: (e.path, e.line, e.function))


# --------------------------------------------------------------------------------------------- mapping
@dataclass
class MapRow:
    key: str
    chunk: str
    scope: str
    note: str
    line: int

    @property
    def path_pat(self) -> str:
        return self.key.split("::", 1)[0]

    @property
    def func_pat(self) -> str | None:
        return self.key.split("::", 1)[1] if "::" in self.key else None

    def specificity(self) -> tuple:
        fp = self.func_pat
        return (fp is not None and not _has_glob(fp), fp is not None, not _has_glob(self.path_pat),
                len(self.path_pat.replace("*", "")))


def _has_glob(s: str) -> bool:
    return any(c in s for c in "*?[")


def _glob_rx(pat: str) -> re.Pattern:
    out, i = [], 0
    while i < len(pat):
        if pat.startswith("**", i):
            out.append(".*")
            i += 2
        elif pat[i] == "*":
            out.append("[^/]*")
            i += 1
        elif pat[i] == "?":
            out.append("[^/]")
            i += 1
        else:
            out.append(re.escape(pat[i]))
            i += 1
    return re.compile("".join(out) + r"\Z")


def row_matches(row: MapRow, ep: EntryPoint) -> bool:
    if not _glob_rx(row.path_pat).match(ep.path):
        return False
    fp = row.func_pat
    return fp is None or bool(_glob_rx(fp).match(ep.function))


def parse_map(doc_text: str) -> tuple[list[MapRow], list[str]]:
    errs = []
    if MAP_BEGIN not in doc_text or MAP_END not in doc_text:
        return [], [f"mapping table markers {MAP_BEGIN} / {MAP_END} not found"]
    start = doc_text.index(MAP_BEGIN)
    end = doc_text.index(MAP_END)
    base_line = doc_text[:start].count("\n") + 1
    rows = []
    for k, raw in enumerate(doc_text[start:end].splitlines()):
        s = raw.strip()
        if not s.startswith("|"):
            continue
        cells = [c.strip() for c in s.strip("|").split("|")]
        if not cells or set(cells[0]) <= set("-: ") or cells[0].lower() in ("entry point", "entry"):
            continue
        if len(cells) < 3:
            errs.append(f"line {base_line + k}: mapping row needs at least 3 cells: {s}")
            continue
        key = cells[0].strip("`").strip()
        chunk = cells[1].strip("`").strip()
        scope = cells[2].strip("`").strip()
        rows.append(MapRow(key, chunk, scope, cells[3] if len(cells) > 3 else "", base_line + k))
    return rows, errs


def chunk_problem(row: MapRow) -> str:
    c = row.chunk
    if c == "ENVELOPE":
        return "" if row.scope == "-" else f"ENVELOPE rows use scope '-' (got {row.scope!r})"
    if c.startswith("none:"):
        reason = c[5:]
        if reason not in NONE_REASONS:
            return f"unknown none: reason {reason!r} (known: {', '.join(sorted(NONE_REASONS))})"
        return "" if row.scope == "-" else f"none: rows use scope '-' (got {row.scope!r})"
    tag, _, sect = c.partition("/")
    spec = envelope.REGISTRY.get(tag)
    if spec is None or tag == "END_":
        return f"unknown chunk {tag!r} (not in tools/save_audit/envelope.py REGISTRY)"
    if sect and sect not in spec.sections:
        return f"chunk {tag} has no section {sect!r} (sections: {', '.join(spec.sections) or 'none'})"
    if row.scope != spec.scope:
        return f"scope {row.scope!r} disagrees with the registry scope {spec.scope!r} of {tag}"
    return ""


def check_mapping(eps: list[EntryPoint], rows: list[MapRow]) -> tuple[dict, list[str]]:
    problems = []
    for r in rows:
        p = chunk_problem(r)
        if p:
            problems.append(f"line {r.line}: `{r.key}`: {p}")
    resolved: dict[str, MapRow] = {}
    used = set()
    for ep in eps:
        cands = [r for r in rows if row_matches(r, ep)]
        if not cands:
            problems.append(f"UNMAPPED entry point: {ep.id} (line {ep.line}, {ep.direction}, {ep.format})")
            continue
        best = max(r.specificity() for r in cands)
        top = [r for r in cands if r.specificity() == best]
        if len({r.chunk for r in top}) > 1:
            problems.append(f"AMBIGUOUS mapping for {ep.id}: " + ", ".join(f"`{r.key}` -> {r.chunk}" for r in top))
            continue
        resolved[ep.id] = top[0]
        for r in cands:
            used.add(id(r))
    for r in rows:
        if id(r) not in used:
            problems.append(f"STALE mapping row (line {r.line}): `{r.key}` matches no current entry point")
    return resolved, problems


# --------------------------------------------------------------------------------------------- reports
def summarize(eps: list[EntryPoint]) -> dict:
    def count(attr):
        d: dict[str, int] = {}
        for e in eps:
            v = getattr(e, attr)
            d[v] = d.get(v, 0) + 1
        return dict(sorted(d.items(), key=lambda kv: (-kv[1], kv[0])))
    return {
        "entry_points": len(eps),
        "files": len({e.path for e in eps}),
        "by_family": count("family"),
        "by_format": count("format"),
        "by_checksum": count("checksum"),
        "by_int64": count("int64"),
        "by_slot_keyed": count("slot_keyed"),
        "by_version": count("version"),
        "by_direction": count("direction"),
    }


def render_md(eps: list[EntryPoint], summ: dict, resolved: dict | None) -> str:
    out = ["# Save-format audit (tools/save_audit/save_audit.py)", "",
           f"{summ['entry_points']} persistence entry points in {summ['files']} files "
           f"(game/, spikes/, chronicle/src, chronicle/gdx/src; tests excluded).", ""]
    for key in ("by_family", "by_format", "by_checksum", "by_int64", "by_slot_keyed", "by_version"):
        out.append(f"**{key[3:].replace('_', ' ')}:** " + ", ".join(f"{k or '-'} {v}" for k, v in summ[key].items()))
        out.append("")
    out += ["| Entry point | Line | Dir | Format | Checksum | Slot-keyed | int64 | Version | Chunk |",
            "|---|---|---|---|---|---|---|---|---|"]
    for e in eps:
        ch = resolved[e.id].chunk if resolved and e.id in resolved else ""
        out.append(f"| `{e.id}` | {e.line} | {e.direction} | {e.format} | {e.checksum} | {e.slot_keyed} | "
                   f"{e.int64} | {e.version} | {ch} |")
    out.append("")
    return "\n".join(out)


def _write(path: str, text: str) -> None:
    d = os.path.dirname(os.path.abspath(path))
    os.makedirs(d, exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="") as f:
        f.write(text)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Audit every save/load entry point and check the SAVES.md mapping.")
    ap.add_argument("--root", default=".", help="repo root (default: .)")
    ap.add_argument("--out", help="write the Markdown report here")
    ap.add_argument("--json", help="write the JSON report here")
    ap.add_argument("--check", metavar="DOC", help="verify DOC's mapping table covers every entry point")
    ap.add_argument("--no-cpp", action="store_true", help="skip chronicle/src and chronicle/gdx/src")
    ap.add_argument("--quiet", action="store_true")
    a = ap.parse_args(argv)
    if not (a.out or a.json or a.check):
        ap.error("nothing to do: give --out, --json and/or --check")
    root = os.path.abspath(a.root)
    if not any(os.path.isdir(os.path.join(root, r)) for r in SCAN_ROOTS):
        print(f"error: {root} has no game/ or spikes/ directory", file=sys.stderr)
        return 2
    eps = scan(root, include_cpp=not a.no_cpp)
    summ = summarize(eps)
    resolved, problems, rows = None, [], []
    if a.check:
        doc_path = a.check if os.path.exists(a.check) else os.path.join(root, a.check)
        try:
            doc = _read(doc_path)
        except OSError as e:
            print(f"error: cannot read {a.check}: {e}", file=sys.stderr)
            return 2
        rows, perr = parse_map(doc)
        resolved, problems = check_mapping(eps, rows)
        problems = perr + problems
    if a.out:
        _write(a.out, render_md(eps, summ, resolved))
    if a.json:
        doc = {"tool": "save_audit", "tool_version": TOOL_VERSION, "summary": summ,
               "entry_points": [dict(asdict(e), chunk=(resolved[e.id].chunk if resolved and e.id in resolved
                                                       else None)) for e in eps]}
        if a.check:
            doc["check"] = {"rows": len(rows), "problems": problems}
        _write(a.json, json.dumps(doc, indent=2, sort_keys=True) + "\n")
    if not a.quiet:
        print(f"save_audit: {summ['entry_points']} entry points in {summ['files']} files; formats: "
              + ", ".join(f"{k} {v}" for k, v in summ["by_format"].items()))
    if a.check:
        for p in problems:
            print(p)
        if problems:
            print(f"--check FAILED: {len(problems)} problem(s) in {a.check}")
            return 1
        chunks = sorted({r.chunk for r in resolved.values()})
        print(f"--check OK: {len(resolved)} entry points mapped by {len(rows)} rows to {len(chunks)} targets")
    return 0


if __name__ == "__main__":
    sys.exit(main())
