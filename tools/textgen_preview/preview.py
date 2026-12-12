#!/usr/bin/env python3
"""textgen-preview: name and dialogue variety preview (pillar P4, "nobody is the same").

    python3 tools/textgen_preview/preview.py --data data --seed 1 --names 1000 --lines 200 --out /tmp/textgen_report.md

Writes a Markdown report to --out and a JSON summary next to it (same name, .json),
or to --json. Exit code 0 unless the tool itself fails; data findings are reported,
not fatal (use --strict to exit 1 when there are error-level findings).
See docs/TEXTGEN_PREVIEW.md.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from tgp.analysis import DEFAULT_TOPICS, load_context, load_profiles, run_dialogue, run_names, theme_name_of  # noqa: E402
from tgp.report import ranked_issues, render  # noqa: E402


def build_summary(data: str, seed: int, names: int, lines: int, theme: str | None = None, profiles_path: str | None = None,
                  topics=None, transforms: bool = True, do_names: bool = True, do_dialogue: bool = True,
                  context_path: str | None = None, context_stubs: bool = True, state_transforms: bool = False) -> dict:
    theme = theme or theme_name_of(data)
    profiles = load_profiles(profiles_path)
    context = load_context(context_path, context_stubs)
    topics = topics or list(DEFAULT_TOPICS)
    summary = {"meta": {"tool": "textgen-preview", "version": 1, "seed": seed, "names_per_rule": names,
                        "lines_per_topic": lines, "theme": theme, "topics": topics, "transforms": transforms,
                        "state_transforms": transforms and state_transforms,
                        "context_stubs": {k: [v[0] for v in vals] for k, vals in sorted(context.items())}}}
    if do_names:
        summary["names"] = run_names(data, seed, names, theme, context)
    if do_dialogue:
        summary["dialogue"] = run_dialogue(data, seed, lines, theme, profiles, topics, transforms, state_transforms)
    issues = ranked_issues(summary)
    summary["meta"]["errors"] = sum(1 for i in issues if i["severity"] == "error")
    summary["meta"]["warnings"] = sum(1 for i in issues if i["severity"] == "warning")
    return summary


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--data", default="data", help="data folder (default: data)")
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--names", type=int, default=1000, help="names generated per culture and rule")
    ap.add_argument("--lines", type=int, default=200, help="lines generated per topic and profile")
    ap.add_argument("--out", default="textgen_report.md", help="Markdown report path")
    ap.add_argument("--json", default=None, help="JSON summary path (default: --out with .json)")
    ap.add_argument("--theme", default=None, help="theme folder under data/themes (default: fantasy)")
    ap.add_argument("--profiles", default=None, help="JSON list of {id, traits[8], mood, opinion, doc, role?} (default: 6 built-in)")
    ap.add_argument("--topics", default=None, help="comma list of dialogue topic files (default: " + ",".join(DEFAULT_TOPICS) + ")")
    ap.add_argument("--context", default=None,
                    help="JSON {key: [[value, weight], ...]} of stub values for sim-supplied name context variables "
                         "such as ordinal_f; merged over the built-in table")
    ap.add_argument("--no-context", action="store_true", help="leave sim-supplied context variables as {key} gaps")
    ap.add_argument("--no-transforms", action="store_true", help="skip voice transforms (hedges, oaths, ellipses...)")
    ap.add_argument("--state-transforms", action="store_true",
                    help="also sample slur and quirk_interject, which need speaker state (drunk, quirks) that the "
                         "sampler would set on about a quarter of lines")
    ap.add_argument("--only", choices=["names", "dialogue"], default=None)
    ap.add_argument("--top", type=int, default=25, help="issues listed in the Markdown report")
    ap.add_argument("--strict", action="store_true", help="exit 1 if there are error-level findings")
    args = ap.parse_args(argv)

    if not os.path.isdir(args.data):
        print(f"error: data folder not found: {args.data}", file=sys.stderr)
        return 2
    t0 = time.time()
    summary = build_summary(args.data, args.seed, args.names, args.lines, args.theme, args.profiles,
                            args.topics.split(",") if args.topics else None, not args.no_transforms,
                            args.only in (None, "names"), args.only in (None, "dialogue"),
                            args.context, not args.no_context, args.state_transforms)
    md = render(summary, top=args.top)
    out_dir = os.path.dirname(os.path.abspath(args.out))
    os.makedirs(out_dir, exist_ok=True)
    with open(args.out, "w", encoding="utf-8", newline="\n") as f:
        f.write(md)
    json_path = args.json or os.path.splitext(args.out)[0] + ".json"
    with open(json_path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(summary, f, ensure_ascii=False, indent=1, sort_keys=False)
        f.write("\n")
    m = summary["meta"]
    print(f"textgen-preview: {m['errors']} errors, {m['warnings']} warnings in {time.time() - t0:.1f}s")
    print(f"  report: {args.out}\n  json:   {json_path}")
    return 1 if (args.strict and m["errors"]) else 0


if __name__ == "__main__":
    sys.exit(main())
