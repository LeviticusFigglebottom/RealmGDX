#!/usr/bin/env python3
"""datalint: cross-reference and schema linter for REALM design data.

Usage:
  python3 tools/datalint/datalint.py data --contract docs/SIM_CONTRACT.md --schema data/config/schema.json
         [--baseline tools/datalint/baseline.json] [--write-baseline PATH] [--json PATH]
         [--rules R101,K302] [--no-info]

Exit 0 = no errors (warnings and info allowed), 1 = errors, 2 = bad usage. See docs/DATALINT.md.
"""
import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from lintlib import runner  # noqa: E402


def main(argv=None):
    ap = argparse.ArgumentParser(description="Lint REALM design data across areas.")
    ap.add_argument("data", help="data root, e.g. data")
    ap.add_argument("--contract", help="docs/SIM_CONTRACT.md (enables kind and stream-constant rules)")
    ap.add_argument("--schema", help="data/config/schema.json (enables knob and rng registry rules)")
    ap.add_argument("--baseline", help="JSON file of known error keys to tolerate")
    ap.add_argument("--write-baseline", metavar="PATH", help="write the current errors as the new baseline and exit 0")
    ap.add_argument("--json", metavar="PATH", help="also write the full report as JSON")
    ap.add_argument("--rules", help="comma-separated rule ids to run (default: all)")
    ap.add_argument("--no-info", action="store_true", help="hide info findings")
    a = ap.parse_args(argv)

    if not os.path.isdir(a.data):
        print(f"datalint: data root not found: {a.data}", file=sys.stderr)
        return 2
    for p in (a.contract, a.schema):
        if p and not os.path.isfile(p):
            print(f"datalint: file not found: {p}", file=sys.stderr)
            return 2
    schema = a.schema
    if schema is None and os.path.isfile(os.path.join(a.data, "config", "schema.json")):
        schema = os.path.join(a.data, "config", "schema.json")
    only = set(x.strip() for x in a.rules.split(",")) if a.rules else None

    findings, stats = runner.run(a.data, a.contract, schema, only)
    if a.write_baseline:
        runner.write_baseline(a.write_baseline, findings)
        print(f"datalint: wrote {a.write_baseline}")
        return 0
    known = runner.load_baseline(a.baseline)
    shown, hidden = [], 0
    present = set()
    for f in findings:
        present.add(f.key)
        if f.severity == "error" and f.key in known:
            hidden += 1
            continue
        if a.no_info and f.severity == "info":
            continue
        shown.append(f)
    stale = sorted(known - present)
    print(runner.render_text(shown, stats, hidden, stale))
    if a.json:
        with open(a.json, "w", encoding="utf-8") as fh:
            json.dump(runner.to_json(findings, stats), fh, indent=1)
    return 1 if any(f.severity == "error" for f in shown) else 0


if __name__ == "__main__":
    sys.exit(main())
