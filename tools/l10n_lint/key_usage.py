#!/usr/bin/env python3
"""key_usage: every key of en_ui.json is used by the game, or is allow-listed with a reason (B9, cloud T).

l10n_lint checks that literal keys in the panel models exist. This is the other direction: a key nobody can reach is
dead text a translator would still be asked to translate, and a key the code builds at run time
("ledger.page.%s.title" % id, "event." + kind) must be counted as used without being spelled out anywhere.

A key counts as used when one of these holds:
  U1  it appears as a whole string literal in a scanned file (game/**/*.gd, *.tscn, *.tres, data/**/*.json,
      mods/**/*.json; the string tables themselves are not scanned);
  U2  it matches a key built at run time in GDScript: a literal holding %s / %d ("panel.%s.title" % id), a literal
      prefix joined with + ("event." + kind), or a literal passed to keys_with_prefix();
  U3  it is listed in tools/l10n_lint/key_usage_allow.json under "keys" or under a "prefixes" entry, with a reason.

Findings (all errors):
  K001  unused key: not U1, U2 or U3
  K003  a key asked of ScreenWords (w("...") / wp("...") / raw("...")) that the table lacks
  K002  stale allow-list entry: the key is used after all (U1/U2) or no longer exists, or a prefix matches nothing

Usage:
  python3 -I -B tools/l10n_lint/key_usage.py [--root REPO] [--table game/ui/strings/en_ui.json]
          [--allow tools/l10n_lint/key_usage_allow.json] [--json OUT] [--list-unused]
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys

SCAN_ROOTS = ("game", "data", "mods")
SCAN_EXT = (".gd", ".tscn", ".tres", ".json")
SKIP_DIRS = {".godot", "__pycache__", ".git", "tests"}   # a key read only by a test is not reached by a player
STR_RE = re.compile(r'"((?:[^"\\\n]|\\.)*)"')
KEYISH_RE = re.compile(r"^[a-z][a-z0-9_]*(\.[a-z0-9_{}%]+)*[._]?$")
FMT_RE = re.compile(r"%[sd]")
CONCAT_PREFIX_RE = re.compile(r'"([a-z][a-z0-9_]*(?:\.[a-z0-9_]+)*[._])"\s*\+')
KEYS_WITH_PREFIX_RE = re.compile(r'keys_with_prefix\(\s*"([a-z][a-z0-9_.]*)"')
# A dotted literal handed to a helper with more arguments after it: _key_or_title("court.astro.phase", phase).
PREFIX_ARG_RE = re.compile(r'\(\s*"([a-z][a-z0-9_]*(?:\.[a-z0-9_]+)+)"\s*,')
# The prefix a raw error code is looked up under: error_message(code, "error.spell").
ERROR_PREFIX_RE = re.compile(r'error_message\([^\n]*,\s*"([a-z][a-z0-9_]*(?:\.[a-z0-9_]+)+)"\)')
ID_PART = r"[A-Za-z0-9_:\-]+(?:\.[A-Za-z0-9_:\-]+)*"


def _iter_files(root: str):
    for top in SCAN_ROOTS:
        base = os.path.join(root, top)
        for dp, dn, fn in os.walk(base):
            dn[:] = [d for d in dn if d not in SKIP_DIRS]
            for f in fn:
                if not f.endswith(SCAN_EXT) or f.endswith("_ui.json"):
                    continue
                yield os.path.join(dp, f)


def collect(root: str) -> tuple[set[str], list[re.Pattern], list[str]]:
    """Return (literals, dynamic key patterns, their sources)."""
    literals: set[str] = set()
    patterns: dict[str, re.Pattern] = {}
    for path in _iter_files(root):
        try:
            with open(path, encoding="utf-8") as fh:
                text = fh.read()
        except (OSError, UnicodeDecodeError):
            continue
        for m in STR_RE.finditer(text):
            literals.add(m.group(1))
        if not path.endswith(".gd"):
            continue
        for m in STR_RE.finditer(text):
            s = m.group(1)
            if "%" in s and FMT_RE.search(s) and KEYISH_RE.match(s) and "." in s:
                parts = FMT_RE.split(s)
                rx = ID_PART.join(re.escape(p) for p in parts)
                patterns.setdefault(s, re.compile("^" + rx + "$"))
        for m in CONCAT_PREFIX_RE.finditer(text):
            p = m.group(1)
            if "." in p:
                patterns.setdefault(p + "+", re.compile("^" + re.escape(p) + ".+$"))
        for m in ERROR_PREFIX_RE.finditer(text):
            patterns.setdefault(m.group(1) + ".", re.compile("^" + re.escape(m.group(1) + ".") + ID_PART + "$"))
        for m in KEYS_WITH_PREFIX_RE.finditer(text):
            p = m.group(1)
            patterns.setdefault("keys_with_prefix:" + p, re.compile("^" + re.escape(p) + ".*$"))
        for m in PREFIX_ARG_RE.finditer(text):
            p = m.group(1)
            patterns.setdefault("prefix_arg:" + p, re.compile("^" + re.escape(p) + r"\." + ID_PART + "$"))
    srcs = sorted(patterns.keys())
    return literals, [patterns[s] for s in srcs], srcs


ASKED_RE = re.compile(r'\b\w*Words\w*\.(?:wp?|raw)\(\s*"([a-z][a-z0-9_]*(?:\.[a-z0-9_]+)+)"\s*[,)]')


def asked(root: str) -> dict:
    """{key: file} of every whole key a script asks of ScreenWords."""
    out: dict[str, str] = {}
    for path in _iter_files(root):
        if path.endswith(".gd"):
            with open(path, encoding="utf-8", errors="replace") as fh:
                for m in ASKED_RE.finditer(fh.read()):
                    out.setdefault(m.group(1), os.path.relpath(path, root).replace(os.sep, "/"))
    return out


def audit(root: str, table: str, allow_path: str) -> tuple[dict, list[dict]]:
    with open(os.path.join(root, table), encoding="utf-8") as fh:
        keys = list(json.load(fh)["strings"].keys())
    allow = {"keys": {}, "prefixes": {}}
    ap = os.path.join(root, allow_path)
    if os.path.exists(ap):
        with open(ap, encoding="utf-8") as fh:
            raw = json.load(fh)
        allow["keys"] = dict(raw.get("keys", {}))
        allow["prefixes"] = dict(raw.get("prefixes", {}))
    literals, pats, _srcs = collect(root)
    keyset = set(keys)

    def used(k: str) -> str:
        if k in literals:
            return "literal"
        for p in pats:
            if p.match(k):
                return "dynamic"
        return ""

    findings: list[dict] = []
    n_lit = n_dyn = n_allow = 0
    for k in keys:
        how = used(k)
        if how == "literal":
            n_lit += 1
            continue
        if how == "dynamic":
            n_dyn += 1
            continue
        if k in allow["keys"] or any(k.startswith(p) for p in allow["prefixes"]):
            n_allow += 1
            continue
        findings.append({"rule": "K001", "subject": k, "message": "unused key: no literal, no run-time pattern, not allow-listed"})
    for k, why in sorted(allow["keys"].items()):
        if not str(why).strip():
            findings.append({"rule": "K002", "subject": k, "message": "allow-list entry without a reason"})
        elif k not in keyset:
            findings.append({"rule": "K002", "subject": k, "message": "allow-listed key is not in the table any more"})
        elif used(k):
            findings.append({"rule": "K002", "subject": k, "message": "allow-listed key is used (%s): drop it from the list" % used(k)})
    for p, why in sorted(allow["prefixes"].items()):
        hits = [k for k in keys if k.startswith(p)]
        if not str(why).strip():
            findings.append({"rule": "K002", "subject": p, "message": "allow-list prefix without a reason"})
        elif not hits:
            findings.append({"rule": "K002", "subject": p, "message": "allow-listed prefix matches no key"})
    for k, where in sorted(asked(root).items()):
        if k not in keyset:
            findings.append({"rule": "K003", "subject": k, "message": "asked for in %s, but the table lacks it" % where})
    summary = {"keys": len(keys), "literal": n_lit, "dynamic": n_dyn, "allowed": n_allow, "patterns": len(pats),
               "errors": len(findings)}
    return summary, findings


def main(argv: list[str] | None = None) -> int:
    repo = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    ap = argparse.ArgumentParser(description="Every en_ui.json key is used or allow-listed.")
    ap.add_argument("--root", default=repo)
    ap.add_argument("--table", default="game/ui/strings/en_ui.json")
    ap.add_argument("--allow", default="tools/l10n_lint/key_usage_allow.json")
    ap.add_argument("--json", dest="json_out")
    args = ap.parse_args(argv)
    summary, findings = audit(args.root, args.table, args.allow)
    if args.json_out:
        with open(args.json_out, "w", encoding="utf-8", newline="\n") as fh:
            json.dump({"summary": summary, "findings": findings}, fh, indent=2)
    for f in findings:
        print(f"ERROR   {f['rule']} [{f['subject']}]: {f['message']}")
    print("key_usage: keys={keys} literal={literal} dynamic={dynamic} allowed={allowed} patterns={patterns} "
          "errors={errors}".format(**summary))
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main())
