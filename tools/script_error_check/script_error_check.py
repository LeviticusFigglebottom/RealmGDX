"""Script-error rule for the headless CI runners (tools/ci/run_godot_headless_ci.sh and .ps1).

A Godot suite that exits 0 can still be broken: a script that fails to compile makes the suite skip the checks that
needed it, and a runtime script error aborts the function it happened in. Godot prints such things as

    SCRIPT ERROR: Parse Error: Expected parameter name.
              at: GDScript::reload (res://x.gd:3)
    ERROR: Failed to load script "res://x.gd" with error "Parse error".

This tool finds those lines in a suite's log and drops the ones the allow-list grants to that suite. Both runners
call it, so the rule has one implementation.

Usage:
    python3 -I -B tools/script_error_check/script_error_check.py --suite NAME --log FILE [--allowlist FILE]
        Prints every error the allow-list does not grant (one per line), exits 1 if there is any, else 0.
    python3 -I -B tools/script_error_check/script_error_check.py --validate [--allowlist FILE]
        Exits 2 (with the reason) if the allow-list is malformed, else 0.

An error is one matching line plus, when the next line is Godot's "at: ..." location line, that location:
"SCRIPT ERROR: msg  at: func (res://path.gd:28)". Allow-list rows match against that whole text, so a row can pin
both the message and the place. Rows (tools/ci/script_error_allowlist.txt): three TAB-separated fields,
    suite <TAB> Python regex (re.search, case-sensitive) <TAB> reason
A row applies to its own suite only; there is no wildcard suite. Empty lines and lines starting with # are skipped.
"""
from __future__ import annotations

import argparse
import os
import re
import sys

# Case-sensitive on purpose: these are Godot's own spellings. "Compile Error" mostly arrives inside a SCRIPT ERROR
# line already; it is listed for the forms that do not.
ERROR_RE = re.compile(r"SCRIPT ERROR|Parse Error|Failed to load script|Compile Error")
AT_RE = re.compile(r"^\s+at: ")

DEFAULT_ALLOWLIST = os.path.join(
    os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),
    "tools", "ci", "script_error_allowlist.txt")


class AllowlistError(Exception):
    pass


def load_allowlist(path: str) -> list[tuple[str, re.Pattern, str]]:
    rows = []
    if not os.path.exists(path):
        return rows
    with open(path, encoding="utf-8") as f:
        for n, raw in enumerate(f, 1):
            line = raw.rstrip("\r\n")
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) != 3 or not all(p.strip() for p in parts):
                raise AllowlistError(f"{path}:{n}: need exactly three TAB-separated fields (suite, regex, reason)")
            suite, pattern, reason = (p.strip() for p in parts)
            if suite in ("*", "all", "ALL"):
                raise AllowlistError(f"{path}:{n}: a row names one suite; no wildcard")
            try:
                rx = re.compile(pattern)
            except re.error as e:
                raise AllowlistError(f"{path}:{n}: bad regex: {e}") from e
            rows.append((suite, rx, reason))
    return rows


def find_errors(lines: list[str]) -> list[str]:
    """Error records in a log: the matching line, joined with its "at:" line when one follows."""
    out = []
    for i, raw in enumerate(lines):
        line = raw.rstrip("\r\n")
        if not ERROR_RE.search(line):
            continue
        rec = line.strip()
        if i + 1 < len(lines) and AT_RE.match(lines[i + 1]):
            rec += "  " + lines[i + 1].strip()
        out.append(rec)
    return out


def disallowed(errors: list[str], suite: str, rows) -> list[str]:
    return [e for e in errors if not any(s == suite and rx.search(e) for s, rx, _ in rows)]


def read_log(path: str) -> list[str]:
    with open(path, "rb") as f:
        return f.read().decode("utf-8", "replace").splitlines(keepends=True)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--suite")
    ap.add_argument("--log")
    ap.add_argument("--allowlist", default=DEFAULT_ALLOWLIST)
    ap.add_argument("--validate", action="store_true")
    a = ap.parse_args(argv)
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(errors="replace")  # a Windows console code page must not crash on a log's UTF-8
    try:
        rows = load_allowlist(a.allowlist)
    except AllowlistError as e:
        print(f"script_error_check: {e}", file=sys.stderr)
        return 2
    if a.validate:
        return 0
    if not a.suite or not a.log:
        ap.error("--suite and --log are required (or --validate)")
    if not os.path.exists(a.log):
        return 0  # no log, nothing printed; the runner judges the exit code on its own
    bad = disallowed(find_errors(read_log(a.log)), a.suite, rows)
    for e in bad:
        print(e)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
