#!/usr/bin/env python3
"""Theme lint: hardcoded fantasy nouns, rules, palettes and theme branches in core code, planners and UI.

Milestone B5 (GAME_PLAN 4.12, M10) asks for a second theme pack that boots on unchanged core engine and
planners, with no `if theme == ...` branch in core logic. The audit (docs/prod/theme/AUDIT.md) lists what
core code still hardcodes. This lint holds today's count per file and category in a baseline and fails
when a file gains one, so the count can only go down.

    python3 -I -B tools/theme_lint/theme_lint.py check
    python3 -I -B tools/theme_lint/theme_lint.py report --out docs/prod/theme/FINDINGS.md
    python3 -I -B tools/theme_lint/theme_lint.py shrink
    python3 -I -B tools/theme_lint/theme_lint.py json --out findings.json
    python3 -I -B tools/theme_lint/theme_lint.py init      (rebaseline: only when a scope or term group is added)

Categories:
  noun     a fantasy noun from terms.json (structure, role, item, species) inside a string literal
  rule     a fantasy rule word from terms.json (currency, feudal, tech) inside a string literal
  palette  a colour literal: Color(r, g, b), Color8(), Color.html(), Color.from_hsv(), or a "#rrggbb[aa]" string
           (material ramps of any model kind: voxel, box, low-poly or shader; skin colours). Greys are skipped: they carry no theme look. Each Color("#hex")
           counts once (as hex).
  path     a hardcoded theme folder or id: a literal holding "themes/fantasy" or exactly "fantasy"
  branch   code that compares a theme id: theme == ..., theme_id != ..., or == "fantasy" / "prehistoric" ...

Words match whole: '_', '-', '/', '.', digits and spaces separate them, case does not matter. `res://` paths
are only checked for the path category. A line holding `theme-lint: ok` is skipped (say why next to it).

Codes: T01 error, a file has more findings in a category than its baseline (each new line is named as
file:line with what to do instead); T02 error, fewer: run shrink so the count can only go down.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
BASELINE = HERE / "baseline.json"
TERMS = HERE / "terms.json"
CATEGORIES = ("noun", "rule", "palette", "path", "branch")
SKIP_DIRS = {".godot", "bin", "results", ".git", "__pycache__", "tests", "tools", "build"}
SUFFIXES = {".gd", ".cpp", ".h", ".hpp", ".cc"}
PRAGMA = "theme-lint: ok"
STRING_TABLE = "game/ui/strings/en_ui.json"   # its keys are no words: a theme answers them in words/ui.json
THEME_IDS = ("fantasy", "prehistoric", "steampunk", "scifi", "sci_fi")

PALETTE = re.compile(
    r"\bColor8\s*\(|\bColor\s*\.\s*(?:html|from_hsv|from_ok_hsl|from_rgba8|hex|hex64)\s*\(\s*[\d.]"
    r"|\bColor\s*\(\s*(?:[-+]?\d|\.\d)")
HEX_LIT = re.compile(r"#?(?:[0-9a-fA-F]{6}|[0-9a-fA-F]{8})")
COLOR_ARGS = re.compile(r"\bColor\s*\(\s*([-+\d.\s,]+)\)")
_THEME_VAR = r"\b(?:theme|theme_id|theme_name|active_theme_id|theme_pack|pack_id)\b"
BRANCH = re.compile(
    _THEME_VAR + r"\s*(?:==|!=)\s*&?\"[^\"]+\"|&?\"[^\"]+\"\s*(?:==|!=)\s*" + _THEME_VAR
    + r"|\bmatch\s+(?:theme|theme_id|active_theme_id)\b")
BRANCH_LIT = re.compile(r"(?:==|!=)\s*&?\"(" + "|".join(THEME_IDS) + r")\"|&?\"(" + "|".join(THEME_IDS) + r")\"\s*(?:==|!=)")


def load_terms(path: Path = TERMS) -> dict:
    """{'groups': {name: (category, compiled regex)}, 'scopes': {...}, 'report_only': {...}, 'other_senses': [regex]}"""
    doc = json.loads(path.read_text(encoding="utf-8"))
    groups = {}
    for name, g in doc["groups"].items():
        words = sorted({t.lower() for t in g["terms"]}, key=lambda s: (-len(s), s))
        rx = re.compile(r"(?<![a-z])(" + "|".join(re.escape(w) for w in words) + r")(?![a-z])")
        groups[name] = (g["category"], rx)
    senses = [re.compile(s) for s in doc.get("other_senses", {}).get("patterns", [])]
    return {"groups": groups, "scopes": doc.get("scopes", {}), "report_only": doc.get("report_only", {}),
            "other_senses": senses}


def split_line_gd(line: str, state: dict) -> tuple[str, list[str]]:
    """Code with literal bodies blanked (quotes kept), plus the literals on this line. `state` carries an
    open triple-quoted string across lines."""
    code, lits, i, n = [], [], 0, len(line)
    if state.get("triple"):
        q = state["triple"]
        end = line.find(q)
        if end < 0:
            state["buf"].append(line)
            return "", []
        state["buf"].append(line[:end])
        lits.append("\n".join(state["buf"]))
        state["triple"], state["buf"] = None, []
        code.append(" " * (end + 3))
        i = end + 3
    while i < n:
        ch = line[i]
        if ch == "#":
            break
        if ch in "\"'":
            if line.startswith(ch * 3, i):
                q = ch * 3
                end = line.find(q, i + 3)
                if end < 0:
                    state["triple"], state["buf"] = q, [line[i + 3:]]
                    code.append(q)
                    return "".join(code), lits
                lits.append(line[i + 3:end])
                code.append(q + " " * (end - i - 3) + q)
                i = end + 3
                continue
            j, buf = i + 1, []
            while j < n and line[j] != ch:
                if line[j] == "\\" and j + 1 < n:
                    buf.append(line[j:j + 2])
                    j += 2
                    continue
                buf.append(line[j])
                j += 1
            lits.append("".join(buf))
            code.append(ch + " " * (j - i - 1) + (ch if j < n else ""))
            i = j + 1
            continue
        code.append(ch)
        i += 1
    return "".join(code), lits


def split_line_cpp(line: str, state: dict) -> tuple[str, list[str]]:
    code, lits, i, n = [], [], 0, len(line)
    if state.get("block"):
        end = line.find("*/")
        if end < 0:
            return "", []
        state["block"] = False
        i = end + 2
    while i < n:
        ch = line[i]
        if line.startswith("//", i):
            break
        if line.startswith("/*", i):
            end = line.find("*/", i + 2)
            if end < 0:
                state["block"] = True
                break
            i = end + 2
            continue
        if ch in "\"'":
            j, buf = i + 1, []
            while j < n and line[j] != ch:
                if line[j] == "\\" and j + 1 < n:
                    buf.append(line[j:j + 2])
                    j += 2
                    continue
                buf.append(line[j])
                j += 1
            if ch == '"':
                lits.append("".join(buf))
            code.append(ch + " " * (j - i - 1) + (ch if j < n else ""))
            i = j + 1
            continue
        code.append(ch)
        i += 1
    return "".join(code), lits


def _grey(args: str) -> bool:
    try:
        vals = [float(v) for v in args.split(",") if v.strip()]
    except ValueError:
        return False
    return len(vals) >= 3 and vals[0] == vals[1] == vals[2]


def _grey_hex(lit: str) -> bool:
    h = lit.lstrip("#")[:6].lower()
    return h[0:2] == h[2:4] == h[4:6]


def scan_text(text: str, suffix: str = ".gd", terms: dict | None = None) -> list[tuple[int, str, str, str]]:
    """(line, category, group, snippet) for each finding."""
    terms = terms or load_terms()
    split = split_line_gd if suffix == ".gd" else split_line_cpp
    state: dict = {}
    hits = []
    for n, raw in enumerate(text.splitlines(), 1):
        code, lits = split(raw, state)
        if PRAGMA in raw:
            continue
        for lit in lits:
            if lit in terms.get("string_keys", ()):
                continue    # a key of the interface's string table: the word stands there, and a theme says its own
            low = lit.lower()
            if "themes/fantasy" in low or low.strip() in THEME_IDS[:1]:
                hits.append((n, "path", "theme_path", lit.strip()[:60]))
            if low.startswith("res://") or low.startswith("user://"):
                continue
            if lit.startswith("#") and HEX_LIT.fullmatch(lit) and not _grey_hex(lit):
                hits.append((n, "palette", "hex", lit))
                continue
            for rx in terms.get("other_senses", ()):
                low = rx.sub(" ", low)   # a listed word in another sense ("lower-case letters") is not the theme's word
            seen = set()
            for gname, (cat, rx) in terms["groups"].items():
                for m in rx.finditer(low):
                    key = (cat, m.group(1))
                    if key in seen:
                        continue
                    seen.add(key)
                    hits.append((n, cat, gname, m.group(1)))
        if suffix == ".gd":
            for m in PALETTE.finditer(code):
                a = COLOR_ARGS.match(code, m.start())
                if a and _grey(a.group(1)):
                    continue
                snippet = raw[m.start():m.start() + 40].split(")")[0] + ")"
                hits.append((n, "palette", "colour", snippet.strip()))
        bare = raw.split("#")[0] if suffix == ".gd" else raw.split("//")[0]
        if BRANCH.search(bare) or BRANCH_LIT.search(bare):
            hits.append((n, "branch", "theme_branch", bare.strip()[:80]))
    return hits


def is_test(rel: str) -> bool:
    parts = rel.split("/")
    return parts[-1].startswith("test_")


def iter_scope(root: Path, spec: dict) -> list[str]:
    """spec: {'include': [paths], 'exclude': [paths]} relative to root; files or folders."""
    out = set()
    excl = [e.rstrip("/") for e in spec.get("exclude", [])]
    for inc in spec.get("include", []):
        p = root / inc
        if p.is_file():
            cands = [p]
        elif p.is_dir():
            cands = sorted(x for x in p.rglob("*") if x.is_file()) if not spec.get("shallow") else sorted(
                x for x in p.iterdir() if x.is_file())
        else:
            continue
        for f in cands:
            if f.suffix not in SUFFIXES:
                continue
            rel = f.relative_to(root).as_posix()
            if SKIP_DIRS.intersection(f.relative_to(root).parts[:-1]) or is_test(rel):
                continue
            if any(rel == e or rel.startswith(e + "/") for e in excl):
                continue
            out.add(rel)
    return sorted(out)


def scan(root: Path = ROOT, terms: dict | None = None, report_only: bool = False) -> dict:
    """{scope: {rel: hits}}. report_only adds the audit-only scopes (not gated)."""
    terms = dict(terms or load_terms())
    table = root / STRING_TABLE
    if table.is_file():
        terms["string_keys"] = {k for k in json.loads(table.read_text(encoding="utf-8"))["strings"] if "." in k}
    scopes = dict(terms["scopes"])
    if report_only:
        scopes.update(terms["report_only"])
    out: dict[str, dict] = {}
    claimed: set[str] = set()
    for scope, specs in scopes.items():
        found = {}
        for spec in specs:
            for rel in iter_scope(root, spec):
                if rel in claimed:
                    continue
                claimed.add(rel)
                p = root / rel
                hits = scan_text(p.read_text(encoding="utf-8", errors="replace"), p.suffix, terms)
                if hits:
                    found[rel] = hits
        out[scope] = found
    return out


def counts(found: dict) -> dict:
    """{rel: {category: n}} over the gated scopes."""
    res = {}
    for scope_found in found.values():
        for rel, hits in scope_found.items():
            c: dict[str, int] = {}
            for _, cat, _, _ in hits:
                c[cat] = c.get(cat, 0) + 1
            if c:
                res[rel] = c
    return res


def compare(now: dict, base: dict):
    grew, shrank = [], []
    for rel in sorted(set(now) | set(base)):
        for k in CATEGORIES:
            n, b = now.get(rel, {}).get(k, 0), base.get(rel, {}).get(k, 0)
            if n > b:
                grew.append((rel, k, b, n))
            elif n < b:
                shrank.append((rel, k, b, n))
    return grew, shrank


def total(c: dict) -> int:
    return sum(sum(v.values()) for v in c.values())


def area(rel: str) -> str:
    parts = rel.split("/")
    return "/".join(parts[:2]) if parts[0] in ("chronicle", "gdx") else "/".join(parts[:2] if len(parts) <= 3 else parts[:3])


def summary(found: dict) -> dict:
    by_cat = {k: 0 for k in CATEGORIES}
    by_group: dict[str, int] = {}
    by_scope: dict[str, dict[str, int]] = {}
    by_area: dict[str, dict[str, int]] = {}
    terms_freq: dict[str, int] = {}
    for scope, sf in found.items():
        s = by_scope.setdefault(scope, {k: 0 for k in CATEGORIES})
        for rel, hits in sf.items():
            a = by_area.setdefault(area(rel), {k: 0 for k in CATEGORIES})
            for _, cat, grp, snip in hits:
                by_cat[cat] += 1
                s[cat] += 1
                a[cat] += 1
                by_group[grp] = by_group.get(grp, 0) + 1
                if cat in ("noun", "rule"):
                    terms_freq[snip] = terms_freq.get(snip, 0) + 1
    return {"by_category": by_cat, "by_group": by_group, "by_scope": by_scope, "by_area": by_area,
            "terms": terms_freq, "files": sum(len(sf) for sf in found.values())}


def report_md(found: dict, gated: set[str]) -> str:
    s = summary(found)
    tot = sum(s["by_category"].values())
    L = ["# Theme lint findings", "",
         "Generated by `tools/theme_lint/theme_lint.py report`. Do not edit by hand. Ranked analysis: "
         "`docs/prod/theme/AUDIT.md`.", "",
         f"{tot} findings in {s['files']} files. Scopes marked *report only* are audited but not gated.", "",
         "## By scope", "", "| Scope | Gated | " + " | ".join(CATEGORIES) + " | Total |",
         "|---|---|" + "---|" * (len(CATEGORIES) + 1)]
    for sc, c in s["by_scope"].items():
        L.append(f"| {sc} | {'yes' if sc in gated else 'report only'} | " + " | ".join(str(c[k]) for k in CATEGORIES)
                 + f" | {sum(c.values())} |")
    L += ["", "## By group", "", "| Group | Findings |", "|---|---|"]
    for g, n in sorted(s["by_group"].items(), key=lambda kv: -kv[1]):
        L.append(f"| {g} | {n} |")
    L += ["", "## Most frequent words", "", "| Word | Findings |", "|---|---|"]
    for w, n in sorted(s["terms"].items(), key=lambda kv: (-kv[1], kv[0]))[:60]:
        L.append(f"| `{w}` | {n} |")
    L += ["", "## By directory", "", "| Directory | " + " | ".join(CATEGORIES) + " | Total |",
          "|---|" + "---|" * (len(CATEGORIES) + 1)]
    for a, c in sorted(s["by_area"].items(), key=lambda kv: -sum(kv[1].values())):
        L.append(f"| `{a}` | " + " | ".join(str(c[k]) for k in CATEGORIES) + f" | {sum(c.values())} |")
    L += ["", "## Per file", "", "| File | " + " | ".join(CATEGORIES) + " | Total |",
          "|---|" + "---|" * (len(CATEGORIES) + 1)]
    rows = []
    for sf in found.values():
        for rel, hits in sf.items():
            c = {k: 0 for k in CATEGORIES}
            for h in hits:
                c[h[1]] += 1
            rows.append((rel, c))
    for rel, c in sorted(rows, key=lambda r: -sum(r[1].values())):
        L.append(f"| `{rel}` | " + " | ".join(str(c[k]) for k in CATEGORIES) + f" | {sum(c.values())} |")
    L += ["", "## Every path and branch finding", "", "| File | Line | Category | Text |", "|---|---|---|---|"]
    for sf in found.values():
        for rel, hits in sf.items():
            for n, cat, _, snip in hits:
                if cat in ("path", "branch"):
                    L.append(f"| `{rel}` | {n} | {cat} | `{snip.replace('|', '/')}` |")
    L.append("")
    return "\n".join(L)


ADVICE = {
    "noun": "a fantasy noun in code: put the word in the theme's data (data/themes/fantasy/<domain>/<file>.json) "
            "and read it through ThemeData.table() (game/themes/theme_data.gd), so another theme can name it",
    "rule": "a fantasy rule (coin, metal, feudal rank, wheel...) in code: make it a theme data entry read through "
            "ThemeData.table() (game/themes/theme_data.gd), or key the code off a neutral role id",
    "palette": "a colour in code: take it from the theme's palette or skin data (data/themes/<theme>/...), "
               "not a literal, so a reskin needs no code edit",
    "path": "a theme folder in code: ask ThemeData.load_json(\"<domain>/<file>.json\") or ThemeData.resolve_rel() "
            "(game/themes/theme_data.gd); never spell themes/fantasy/",
    "branch": "a theme branch in core code: put the difference in the theme's data instead of `if theme == ...`",
}


def hit_key(cat: str, snip: str) -> str:
    return f"{cat}:{snip.strip().lower()}"


def term_counts(found: dict) -> dict:
    """{rel: {"<category>:<word or literal>": n}} over the gated scopes: lets T01 name the new lines."""
    res: dict[str, dict[str, int]] = {}
    for scope_found in found.values():
        for rel, hits in scope_found.items():
            c = res.setdefault(rel, {})
            for _, cat, _, snip in hits:
                k = hit_key(cat, snip)
                c[k] = c.get(k, 0) + 1
    return res


def t01_lines(found: dict, grew: list, base_terms: dict) -> list[str]:
    """One ERROR line per new finding, as file:line, with what to do instead."""
    hits_by_rel = {rel: hits for sf in found.values() for rel, hits in sf.items()}
    out = []
    for rel, k, b, n in grew:
        hits = [h for h in hits_by_rel.get(rel, []) if h[1] == k]
        now_k: dict[str, int] = {}
        for h in hits:
            now_k[hit_key(k, h[3])] = now_k.get(hit_key(k, h[3]), 0) + 1
        old = base_terms.get(rel, {})
        new_keys = {key for key, c in now_k.items() if c > old.get(key, 0)}
        shown = [h for h in hits if hit_key(k, h[3]) in new_keys] or hits
        head = f"{n} {k} findings, baseline {b}"
        for ln, _, _, snip in shown[:20]:
            had = old.get(hit_key(k, snip), 0)
            was = f"; '{snip}' was already here {had}x, one of its lines is new" if had else ""
            out.append(f"ERROR   T01 {rel}:{ln}: {k} '{snip}' ({head}{was}). {ADVICE[k]}. A false positive (save key, "
                       f"compiled token): end the line with '# {PRAGMA} (<reason>)'")
        if len(shown) > 20:
            out.append(f"ERROR   T01 {rel}: ... and {len(shown) - 20} more {k} lines")
    return out


def write_baseline(path: Path, data: dict) -> None:
    """Category counts one per line; per-file word counts one file per line (keeps the file short)."""
    terms = data.pop("terms", {})
    text = json.dumps(data, indent=2, sort_keys=True)
    data["terms"] = terms
    body = ",\n".join(f"    {json.dumps(rel)}: {json.dumps(terms[rel], sort_keys=True)}" for rel in sorted(terms))
    text = text[:-2] + ',\n  "terms": {\n' + body + "\n  }\n}\n"
    path.write_text(text, encoding="utf-8", newline="\n")


def theme_named(text: str, suffix: str = ".gd") -> list[tuple[int, str]]:
    """(line, snippet) for each string literal that is exactly a theme id other than the default one ("prehistoric",
    "steampunk", ...): core naming a theme. Lines carrying the pragma are skipped, as in scan_text."""
    split = split_line_gd if suffix == ".gd" else split_line_cpp
    state: dict = {}
    out = []
    for n, raw in enumerate(text.splitlines(), 1):
        _, lits = split(raw, state)
        if PRAGMA in raw:
            continue
        for lit in lits:
            if lit.strip().lower() in THEME_IDS[1:]:
                out.append((n, raw.strip()[:80]))
                break
    return out


def branches(root: Path = ROOT, terms: dict | None = None) -> list[str]:
    """B5 hard gate (T03): every theme branch (`theme == "x"`, `match theme_id`, `== "fantasy"`) and every literal
    naming a non-default theme, in every scope the lint knows, gated or report-only (boot and PC model code too).
    Absolute: no baseline, the answer must be none."""
    terms = terms or load_terms()
    scopes = dict(terms["scopes"])
    scopes.update(terms["report_only"])
    errs, seen = [], set()
    for specs in scopes.values():
        for spec in specs:
            for rel in iter_scope(root, spec):
                if rel in seen:
                    continue
                seen.add(rel)
                p = root / rel
                text = p.read_text(encoding="utf-8", errors="replace")
                for n, cat, _, snip in scan_text(text, p.suffix, terms):
                    if cat == "branch":
                        errs.append(f"ERROR   T03 {rel}:{n}: theme branch `{snip}`. Put the difference in the theme's "
                                    f"data (data/themes/<theme>/...) and read it, never `if theme == ...`")
                for n, snip in theme_named(text, p.suffix):
                    errs.append(f"ERROR   T03 {rel}:{n}: a theme named in core `{snip}`. Discover themes from data "
                                f"(ThemeRegistry.build_default) and compare with ThemeData.DEFAULT_ID only")
    return errs


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--root", type=Path, default=ROOT)
    ap.add_argument("--baseline", type=Path, default=BASELINE)
    ap.add_argument("--terms", type=Path, default=TERMS)
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    r = sub.add_parser("report")
    r.add_argument("--out", type=Path)
    j = sub.add_parser("json")
    j.add_argument("--out", type=Path)
    sub.add_parser("shrink")
    sub.add_parser("init", help="write today's counts as the baseline (only when adding a scope or term group)")
    sub.add_parser("branches", help="B5 hard gate: no theme branch and no non-default theme named, in any scope")
    args = ap.parse_args(argv)
    terms = load_terms(args.terms)
    if args.cmd == "branches":
        errs = branches(args.root, terms)
        for e in errs:
            print(e)
        print(f"{len(errs)} T03 errors (theme branches or themes named in core)")
        return 1 if errs else 0
    if args.cmd in ("report", "json"):
        found = scan(args.root, terms, report_only=True)
        if args.cmd == "report":
            text = report_md(found, set(terms["scopes"]))
        else:
            text = json.dumps({sc: {rel: [list(h) for h in hits] for rel, hits in sf.items()}
                               for sc, sf in found.items()}, indent=1) + "\n"
        if args.out:
            args.out.parent.mkdir(parents=True, exist_ok=True)
            args.out.write_text(text, encoding="utf-8", newline="\n")
        else:
            print(text)
        return 0
    found = scan(args.root, terms)
    now = counts(found)
    now_terms = term_counts(found)
    data = json.loads(args.baseline.read_text(encoding="utf-8"))
    grew, shrank = compare(now, data["files"])
    if args.cmd == "init":
        grew = []
    if args.cmd in ("shrink", "init"):
        if grew:
            for line in t01_lines(found, grew, data.get("terms", {})):
                print(line)
            print("refusing to shrink: fix the T01 errors first")
            return 1
        data["files"] = now
        data["terms"] = now_terms
        data["total"] = total(now)
        write_baseline(args.baseline, data)
        print(f"baseline now {total(now)} findings in {len(now)} files")
        return 0
    for line in t01_lines(found, grew, data.get("terms", {})):
        print(line)
    for rel, k, b, n in shrank:
        print(f"ERROR   T02 {rel}: {n} {k} findings, baseline {b}. Good: the count went down. Lower the baseline "
              f"so it cannot come back (the count can only go down): run `python3 -I -B tools/theme_lint/theme_lint.py "
              f"shrink` and commit tools/theme_lint/baseline.json")
    base_total = total(data["files"])
    print(f"{len(grew)} T01 errors, {len(shrank)} T02 errors; {total(now)} findings in {len(now)} files "
          f"(baseline {base_total})")
    return 1 if grew or shrank else 0


if __name__ == "__main__":
    sys.exit(main())
