#!/usr/bin/env python3
"""mod_lint: validate REALM data packs before the game loads them.

A pack is a folder `<id>/` with a `pack.json` manifest and a `data/` tree that mirrors the game's `data/`
(docs/prod/packs/DESIGN.md). This tool applies the same rules as the game's resolver (the two share
data/packs/registries.json) and then runs the existing datalint rules over the merged result.

Usage:
  python3 tools/mod_lint/mod_lint.py PACK_DIR [PACK_DIR ...] [--data data] [--theme fantasy]
         [--mods-dir DIR] [--contract docs/SIM_CONTRACT.md] [--no-datalint] [--strict]
         [--out report.txt] [--json report.json] [--emit-merged DIR]

  PACK_DIR        a pack folder; several are layered by priority, then id
  --mods-dir DIR  instead of PACK_DIRs: lint the packs enabled in DIR/enabled.json, as the game would
  --strict        warnings fail the run too
  --emit-merged   write the merged data tree to DIR (must not exist or be empty)

It checks: the manifest; that the pack holds data only (no scripts, scenes, resources, links or paths that
leave the folder); size, count and nesting limits; every JSON file parses; rows carry their id and required
keys; and what each pack adds, overrides and removes, with the layer that wins. Nothing in a pack is run.

Exit 0 = usable, 1 = errors (or warnings with --strict), 2 = bad usage.
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
sys.path.insert(1, os.path.join(REPO, "tools", "datalint"))

from packlib import errands, render, resolve  # noqa: E402
from packlib.spec import Spec  # noqa: E402


def datalint_new(resolver, data_root, contract):
    """Findings datalint reports on the merged tree that it does not report on core data alone."""
    from lintlib import runner
    schema = os.path.join(data_root, "config", "schema.json")
    contract = contract if contract and os.path.isfile(contract) else None
    base, _ = runner.run(data_root, contract, schema if os.path.isfile(schema) else None)
    known = {(f.key, f.severity) for f in base}
    with tempfile.TemporaryDirectory(prefix="mod_lint_") as tmp:
        merged = os.path.join(tmp, "data")
        resolver.materialize(merged)
        schema = os.path.join(merged, "config", "schema.json")
        after, _ = runner.run(merged, contract, schema if os.path.isfile(schema) else None)
    out = []
    for f in after:
        if (f.key, f.severity) in known or f.severity == "info":
            continue
        out.append({"rule": f.rule, "severity": f.severity, "file": f.file, "subject": f.subject,
                    "message": f.message})
    return out


def main(argv=None) -> int:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8", errors="replace")
            except Exception:
                pass
    ap = argparse.ArgumentParser(description="Validate REALM data packs.")
    ap.add_argument("packs", nargs="*", help="pack folders")
    ap.add_argument("--data", default=os.path.join(REPO, "data"), help="the game's data root")
    ap.add_argument("--theme", default=None, help="active theme (default: the spec's default)")
    ap.add_argument("--mods-dir", help="lint the packs enabled in this mods folder")
    ap.add_argument("--contract", default=os.path.join(REPO, "docs", "SIM_CONTRACT.md"))
    ap.add_argument("--no-datalint", action="store_true", help="skip the datalint pass over the merged data")
    ap.add_argument("--strict", action="store_true", help="warnings fail the run")
    ap.add_argument("--out", help="also write the text report here")
    ap.add_argument("--json", help="also write the report as JSON")
    ap.add_argument("--emit-merged", metavar="DIR", help="write the merged data tree here")
    a = ap.parse_args(argv)

    if not os.path.isdir(a.data) or not os.path.isfile(os.path.join(a.data, "packs", "registries.json")):
        print("mod_lint: data root not found or it has no packs/registries.json: %s" % a.data, file=sys.stderr)
        return 2
    spec = Spec.load(a.data)
    packs = list(a.packs)
    notes = []
    if a.mods_dir:
        if packs:
            print("mod_lint: give pack folders or --mods-dir, not both", file=sys.stderr)
            return 2
        if not os.path.isdir(a.mods_dir):
            print("mod_lint: mods folder not found: %s" % a.mods_dir, file=sys.stderr)
            return 2
        packs, notes = resolve.discover(a.mods_dir, spec)
    elif not packs:
        print("mod_lint: no pack folder given (see --help)", file=sys.stderr)
        return 2
    if a.emit_merged and os.path.isdir(a.emit_merged) and os.listdir(a.emit_merged):
        print("mod_lint: --emit-merged folder is not empty: %s" % a.emit_merged, file=sys.stderr)
        return 2

    resolver = resolve.Resolver(a.data, spec, a.theme, packs)
    for n in notes:
        resolver.setup.add("reject", "mods", reason=n)
    report = resolver.report()
    if resolver.has_overlay(errands.REL):         # an errand with steps the game would leave out
        for fault in errands.faults(resolver.load(errands.REL), errands.people(resolver.load("ai/belorgard_residents.json"))):
            report.add("reject", "merged", errands.REL, reason=fault)
    lint_new = None
    if not a.no_datalint and resolver.layers:
        lint_new = datalint_new(resolver, a.data, a.contract)
    if a.emit_merged:
        resolver.materialize(a.emit_merged)

    layers = resolver.describe_layers()
    lint_errors = sum(1 for f in (lint_new or []) if f["severity"] == "error")
    lint_warns = sum(1 for f in (lint_new or []) if f["severity"] == "warn")
    errors = report.count("error") + lint_errors
    warnings = report.count("warn") + lint_warns
    title = "mod_lint: %d pack folder(s), %d loaded, theme %s" % (len(packs), len(resolver.packs), resolver.theme)
    text = render.render_text(layers, report, lint_new, title)
    text += "\n\nmod_lint: %d errors, %d warnings, %d conflicts between packs" % (
        errors, warnings, len(render.conflicts(report.events)))
    print(text)
    if a.out:
        with open(a.out, "w", encoding="utf-8", newline="\n") as f:
            f.write(text + "\n")
    if a.json:
        with open(a.json, "w", encoding="utf-8", newline="\n") as f:
            json.dump(render.to_json(layers, report, lint_new, resolver.fingerprint()), f, indent=1)
            f.write("\n")
    if errors or (a.strict and warnings):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
