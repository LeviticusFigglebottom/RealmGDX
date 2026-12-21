#!/usr/bin/env python3
"""l10n_lint: static localisation & UI string-table verifier for RealmGDX (G-35).

Validates every `*_ui.json` table under `game/ui/strings` (plus optional extra locale
directories) and cross-checks literal `t("...")` / `tp("...")` / `tr_key("...")` /
`tr_plural("...")` call sites in `game/ui/models/*.gd` against the canonical `en_ui.json`.

Rules:
  L001  UTF-8 without BOM
  L002  Valid JSON with no duplicate object keys
  L003  Valid realm-ui-strings/1 header (format, schema_version, locale, direction, strings)
  L004  Balanced `{named}` placeholders (honoring `{{` / `}}` escapes) & non-empty values
  L005  Valid plural objects (require `one` & `other`, valid CLDR forms, matching placeholders)
  L006  No developer-jargon leaks (`TODO`, `FIXME`, `TBD`, `PLACEHOLDER`, `Opened ... overlay`)
  L007  Non-English locale parity (no stray keys unknown to `en`; identical `{placeholder}` sets)
  L008  Every literal key referenced by `game/ui/models/*.gd` exists in `en_ui.json`

Usage:
  python3 -I -B tools/l10n_lint/l10n_lint.py [--strings-dir game/ui/strings]
          [--scan-gd game/ui/models --scan-gd game/ui/ledger] [--strict] [--json OUT]
"""
from __future__ import annotations

import argparse
import glob
import json
import os
import re
import sys
from dataclasses import dataclass, asdict
from typing import Any

FORMAT_ID = "realm-ui-strings/1"
VALID_DIRECTIONS = ("ltr", "rtl")
VALID_PLURAL_FORMS = ("zero", "one", "two", "few", "many", "other")
PLACEHOLDER_NAME_RE = re.compile(r"^[a-z][a-z0-9_]*$")
KEY_NAME_RE = re.compile(r"^[a-z][a-z0-9_.]*$")
JARGON_PATTERNS = (
    re.compile(r"\bTODO\b"),
    re.compile(r"\bFIXME\b"),
    re.compile(r"\bTBD\b"),
    re.compile(r"\bPLACEHOLDER\b"),
    re.compile(r"\bOpened\s+\S+\s+overlay\b", re.IGNORECASE),
)
GD_CALL_RE = re.compile(
    r"""(?<![A-Za-z0-9_.])(?:\b(?:strings\.)?(tr_key|tr_plural)|\b(t|tp))\(\s*"([a-z][a-z0-9_.]*)"\s*(?:,|\))"""
)


@dataclass
class Finding:
    rule: str
    severity: str  # "error" | "warning"
    file: str
    subject: str
    message: str


def _parse_json_no_dups(raw_text: str) -> tuple[Any, list[str]]:
    dups: list[str] = []

    def hook(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
        obj: dict[str, Any] = {}
        for k, v in pairs:
            if k in obj:
                dups.append(k)
            obj[k] = v
        return obj

    data = json.loads(raw_text, object_pairs_hook=hook)
    return data, dups


def extract_placeholders(text: str) -> tuple[set[str], list[str]]:
    """Return (placeholder_names, errors) using UiStrings single-pass brace rules."""
    names: set[str] = set()
    errs: list[str] = []
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        if ch == "{":
            if i + 1 < n and text[i + 1] == "{":
                i += 2
                continue
            end = text.find("}", i + 1)
            if end < 0:
                errs.append("unclosed '{' brace")
                break
            inner = text[i + 1 : end]
            if "{" in inner:
                errs.append(f"nested '{{' inside '{{{inner}}}'")
            elif not PLACEHOLDER_NAME_RE.match(inner):
                errs.append(f"invalid placeholder name '{{{inner}}}'")
            else:
                names.add(inner)
            i = end + 1
        elif ch == "}":
            if i + 1 < n and text[i + 1] == "}":
                i += 2
                continue
            errs.append("stray closing '}' brace")
            i += 1
        else:
            i += 1
    return names, errs


def _check_jargon(text: str) -> list[str]:
    hits = []
    for pat in JARGON_PATTERNS:
        m = pat.search(text)
        if m:
            hits.append(m.group(0))
    return hits


def load_and_audit_table(path: str, rel_label: str) -> tuple[dict[str, Any] | None, dict[str, set[str]], list[Finding]]:
    findings: list[Finding] = []
    ph_map: dict[str, set[str]] = {}

    raw_bytes = open(path, "rb").read()
    if raw_bytes.startswith(b"\xef\xbb\xbf"):
        findings.append(Finding("L001", "error", rel_label, "file", "UTF-8 BOM is forbidden"))
        raw_bytes = raw_bytes[3:]
    try:
        raw_text = raw_bytes.decode("utf-8")
    except UnicodeDecodeError as exc:
        findings.append(Finding("L001", "error", rel_label, "file", f"invalid UTF-8: {exc}"))
        return None, ph_map, findings

    try:
        data, dups = _parse_json_no_dups(raw_text)
    except json.JSONDecodeError as exc:
        findings.append(Finding("L002", "error", rel_label, "file", f"JSON parse error: {exc}"))
        return None, ph_map, findings

    for dk in dups:
        findings.append(Finding("L002", "error", rel_label, dk, f"duplicate JSON key '{dk}'"))

    if not isinstance(data, dict):
        findings.append(Finding("L003", "error", rel_label, "root", "root JSON value must be an object"))
        return None, ph_map, findings

    if data.get("format") != FORMAT_ID:
        findings.append(Finding("L003", "error", rel_label, "format", f"expected '{FORMAT_ID}', got {data.get('format')!r}"))
    if data.get("schema_version") != 1:
        findings.append(Finding("L003", "error", rel_label, "schema_version", f"expected 1, got {data.get('schema_version')!r}"))
    locale = data.get("locale")
    if not isinstance(locale, str) or not locale.strip():
        findings.append(Finding("L003", "error", rel_label, "locale", "missing or empty 'locale'"))
    direction = data.get("direction")
    if direction not in VALID_DIRECTIONS:
        findings.append(Finding("L003", "error", rel_label, "direction", f"invalid direction {direction!r}"))
    strings = data.get("strings")
    if not isinstance(strings, dict):
        findings.append(Finding("L003", "error", rel_label, "strings", "'strings' must be an object"))
        return data, ph_map, findings

    for key, val in strings.items():
        if not KEY_NAME_RE.match(key):
            findings.append(Finding("L004", "error", rel_label, key, f"invalid key format '{key}'"))
        if isinstance(val, str):
            if val.strip() == "":
                findings.append(Finding("L004", "error", rel_label, key, "empty string value"))
            phs, errs = extract_placeholders(val)
            for err in errs:
                findings.append(Finding("L004", "error", rel_label, key, err))
            for hit in _check_jargon(val):
                findings.append(Finding("L006", "error", rel_label, key, f"dev jargon '{hit}' in player string"))
            ph_map[key] = phs
        elif isinstance(val, dict):
            if "one" not in val or "other" not in val:
                findings.append(Finding("L005", "error", rel_label, key, "plural object must define both 'one' and 'other'"))
            union_phs: set[str] = set()
            form_phs: dict[str, set[str]] = {}
            for form, fval in val.items():
                if form not in VALID_PLURAL_FORMS:
                    findings.append(Finding("L005", "error", rel_label, key, f"unknown plural form '{form}'"))
                if not isinstance(fval, str) or fval.strip() == "":
                    findings.append(Finding("L005", "error", rel_label, key, f"plural form '{form}' must be a non-empty string"))
                    continue
                phs, errs = extract_placeholders(fval)
                for err in errs:
                    findings.append(Finding("L004", "error", rel_label, f"{key}.{form}", err))
                for hit in _check_jargon(fval):
                    findings.append(Finding("L006", "error", rel_label, f"{key}.{form}", f"dev jargon '{hit}' in plural string"))
                form_phs[form] = phs
                union_phs |= phs
            if "one" in form_phs and "other" in form_phs and form_phs["one"] != form_phs["other"]:
                findings.append(
                    Finding(
                        "L005",
                        "warning",
                        rel_label,
                        key,
                        f"plural placeholder mismatch: one={sorted(form_phs['one'])} vs other={sorted(form_phs['other'])}",
                    )
                )
            ph_map[key] = union_phs
        else:
            findings.append(Finding("L004", "error", rel_label, key, f"entry must be string or plural object, got {type(val).__name__}"))

    return data, ph_map, findings


def scan_gd_callsites(scan_dirs: list[str], root: str, en_strings: dict[str, Any]) -> tuple[int, list[Finding]]:
    findings: list[Finding] = []
    checked = 0
    for d in scan_dirs:
        abs_d = d if os.path.isabs(d) else os.path.join(root, d)
        if not os.path.isdir(abs_d):
            continue
        for dirpath, dirnames, filenames in os.walk(abs_d):
            dirnames[:] = sorted(x for x in dirnames if x != "tests")
            for fn in sorted(filenames):
                if not fn.endswith(".gd"):
                    continue
                full = os.path.join(dirpath, fn)
                rel = os.path.relpath(full, root).replace("\\", "/")
                text = open(full, encoding="utf-8", errors="replace").read()
                for m in GD_CALL_RE.finditer(text):
                    func_name = m.group(1) or m.group(2)
                    key = m.group(3)
                    checked += 1
                    if key not in en_strings:
                        findings.append(Finding("L008", "error", rel, key, f"{func_name}('{key}') missing from en_ui.json"))
                    elif func_name in ("tp", "tr_plural") and not isinstance(en_strings[key], dict):
                        findings.append(Finding("L008", "error", rel, key, f"{func_name}('{key}') expects a plural object in en_ui.json"))
    return checked, findings


def audit(
    root: str,
    strings_dirs: list[str],
    scan_gd: list[str],
) -> tuple[dict[str, Any], list[Finding]]:
    findings: list[Finding] = []
    tables: dict[str, tuple[str, dict[str, Any], dict[str, set[str]]]] = {}

    for sdir in strings_dirs:
        abs_dir = sdir if os.path.isabs(sdir) else os.path.join(root, sdir)
        if not os.path.isdir(abs_dir):
            findings.append(Finding("L003", "error", sdir, "dir", f"strings directory does not exist: {abs_dir}"))
            continue
        for path in sorted(glob.glob(os.path.join(abs_dir, "*_ui.json"))):
            rel = os.path.relpath(path, root).replace("\\", "/")
            data, ph_map, tf = load_and_audit_table(path, rel)
            findings.extend(tf)
            if data and isinstance(data.get("locale"), str):
                loc = data["locale"]
                tables[loc] = (rel, data, ph_map)

    if "en" not in tables:
        findings.append(Finding("L003", "error", "en_ui.json", "locale", "canonical 'en' string table missing"))
        en_strings: dict[str, Any] = {}
        en_phs: dict[str, set[str]] = {}
    else:
        _, en_data, en_phs = tables["en"]
        en_strings = en_data.get("strings", {})

    # Parity check for all non-English locales against en_ui.json
    for loc, (rel, data, ph_map) in sorted(tables.items()):
        if loc == "en":
            continue
        loc_strings = data.get("strings", {})
        for k, val in loc_strings.items():
            if k not in en_strings:
                findings.append(Finding("L007", "error", rel, k, f"key '{k}' in locale '{loc}' does not exist in en_ui.json"))
                continue
            if isinstance(en_strings[k], dict) != isinstance(val, dict):
                findings.append(Finding("L007", "error", rel, k, f"type mismatch (string vs plural) vs en_ui.json for '{k}'"))
                continue
            if ph_map.get(k, set()) != en_phs.get(k, set()):
                findings.append(
                    Finding(
                        "L007",
                        "error",
                        rel,
                        k,
                        f"placeholder mismatch vs en: got {sorted(ph_map.get(k, set()))}, expected {sorted(en_phs.get(k, set()))}",
                    )
                )

    callsites_checked, gd_findings = scan_gd_callsites(scan_gd, root, en_strings)
    findings.extend(gd_findings)

    errors = [f for f in findings if f.severity == "error"]
    warnings = [f for f in findings if f.severity == "warning"]
    summary = {
        "locales": sorted(tables.keys()),
        "en_keys": len(en_strings),
        "callsites_checked": callsites_checked,
        "errors": len(errors),
        "warnings": len(warnings),
    }
    return summary, findings


def main(argv: list[str] | None = None) -> int:
    repo = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    ap = argparse.ArgumentParser(description="Lint RealmGDX G-35 UI string tables and GDScript key references.")
    ap.add_argument("--root", default=repo, help="repo root")
    ap.add_argument("--strings-dir", action="append", default=None, help="directory containing *_ui.json files (repeatable)")
    ap.add_argument("--scan-gd", action="append", default=None, help="GDScript directory to scan for literal key calls (repeatable)")
    ap.add_argument("--strict", action="store_true", help="treat warnings as errors")
    ap.add_argument("--json", dest="json_out", help="write JSON report to this path")
    args = ap.parse_args(argv)

    strings_dirs = args.strings_dir if args.strings_dir else ["game/ui/strings"]
    scan_gd = args.scan_gd if args.scan_gd is not None else ["game/ui/models", "game/ui/ledger"]
    summary, findings = audit(args.root, strings_dirs, scan_gd)

    if args.json_out:
        with open(args.json_out, "w", encoding="utf-8", newline="\n") as fh:
            json.dump({"summary": summary, "findings": [asdict(f) for f in findings]}, fh, indent=2)

    for f in findings:
        print(f"{f.severity.upper():7s} {f.rule} {f.file} [{f.subject}]: {f.message}")
    print(
        f"l10n_lint: locales={','.join(summary['locales']) or 'none'} "
        f"en_keys={summary['en_keys']} callsites={summary['callsites_checked']} "
        f"errors={summary['errors']} warnings={summary['warnings']}"
    )
    if summary["errors"] > 0 or (args.strict and summary["warnings"] > 0):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
