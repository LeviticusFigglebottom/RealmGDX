#!/usr/bin/env python3
"""Check a folder of contact-sheet captures and build the sheet.

The shot list lives in shots.json beside this file (the 12 shots from
docs/CLAUDE_VISUAL_AUDIT_BRIEF.md section 4). capture_contact_sheet.gd saves
one PNG per shot, part and resolution; this tool never renders anything.

  python3 tools/visual_audit/contact_sheet.py check  CAPTURES_DIR
  python3 tools/visual_audit/contact_sheet.py sheet  CAPTURES_DIR --out sheet.html [--before BASELINE_DIR]
  python3 tools/visual_audit/contact_sheet.py table  CAPTURES_DIR [--link-prefix PATH]

check  lists missing files, wrong sizes and files that are not PNGs (exit 1),
       and warns about likely-blank or duplicated captures (exit 0).
sheet  writes one HTML page with every shot, its criteria, and empty pass/fail
       boxes; with --before it puts the baseline beside each new capture.
table  prints the markdown contact-sheet table for docs/visual-audit/*.md.

Standard library only. Paths in the HTML are relative to the output file.
"""
from __future__ import annotations

import argparse
import hashlib
import html
import json
import os
import struct
import sys
from dataclasses import dataclass, field

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_MANIFEST = os.path.join(HERE, "shots.json")
PNG_SIG = b"\x89PNG\r\n\x1a\n"
# A real 1080p capture is hundreds of KB. A flat or empty frame compresses
# to a few KB, so anything under this is worth a look.
DEFAULT_MIN_BYTES = 20_000


@dataclass
class Expected:
    shot_id: str
    part: str
    slug: str
    width: int
    height: int
    name: str


@dataclass
class Report:
    missing: list = field(default_factory=list)
    wrong_size: list = field(default_factory=list)
    not_png: list = field(default_factory=list)
    small: list = field(default_factory=list)
    duplicates: list = field(default_factory=list)
    unexpected: list = field(default_factory=list)
    found: int = 0

    @property
    def ok(self) -> bool:
        return not (self.missing or self.wrong_size or self.not_png)


def load_manifest(path: str = DEFAULT_MANIFEST) -> dict:
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    ids = [s["id"] for s in data["shots"]]
    if len(ids) != len(set(ids)):
        raise ValueError("shots.json has a repeated shot id")
    return data


def _part_names(shot: dict) -> list:
    return shot.get("parts") or [""]


def expected_files(manifest: dict) -> list:
    out = []
    pattern = manifest.get("file_pattern", "{id}{part}_{slug}_{w}x{h}.png")
    base_res = [tuple(r) for r in manifest["resolutions"]]
    for shot in manifest["shots"]:
        res = base_res + [tuple(r) for r in shot.get("extra_resolutions", []) if tuple(r) not in base_res]
        for full_part in _part_names(shot):
            letter = full_part.split("_", 1)[0] if full_part else ""
            slug = shot["slug"] + (("_" + full_part.split("_", 1)[1]) if "_" in full_part else "")
            for w, h in res:
                name = pattern.format(id=shot["id"], part=letter, slug=slug, w=w, h=h)
                out.append(Expected(shot["id"], full_part, slug, w, h, name))
    return out


def png_size(path: str):
    """(width, height) from the IHDR chunk, or None if the file is not a PNG."""
    with open(path, "rb") as f:
        head = f.read(24)
    if len(head) < 24 or head[:8] != PNG_SIG or head[12:16] != b"IHDR":
        return None
    return struct.unpack(">II", head[16:24])


def check(folder: str, manifest: dict, min_bytes: int = DEFAULT_MIN_BYTES) -> Report:
    rep = Report()
    hashes = {}
    wanted = expected_files(manifest)
    wanted_names = {e.name for e in wanted}
    for e in wanted:
        path = os.path.join(folder, e.name)
        if not os.path.isfile(path):
            rep.missing.append(e.name)
            continue
        rep.found += 1
        size = png_size(path)
        if size is None:
            rep.not_png.append(e.name)
            continue
        if size != (e.width, e.height):
            rep.wrong_size.append(f"{e.name}: {size[0]}x{size[1]}, expected {e.width}x{e.height}")
        nbytes = os.path.getsize(path)
        if nbytes < min_bytes:
            rep.small.append(f"{e.name}: {nbytes} bytes")
        with open(path, "rb") as f:
            digest = hashlib.sha256(f.read()).hexdigest()
        hashes.setdefault(digest, []).append(e.name)
    for names in hashes.values():
        if len(names) > 1:
            rep.duplicates.append(" = ".join(sorted(names)))
    if os.path.isdir(folder):
        for name in sorted(os.listdir(folder)):
            if name.lower().endswith(".png") and name not in wanted_names:
                rep.unexpected.append(name)
    return rep


def format_report(rep: Report, total: int) -> str:
    lines = [f"{rep.found} of {total} captures present."]
    for title, items in (
        ("Missing", rep.missing),
        ("Wrong size", rep.wrong_size),
        ("Not a PNG", rep.not_png),
        ("Warning, small file (blank frame?)", rep.small),
        ("Warning, identical files (stale capture?)", rep.duplicates),
        ("Note, PNGs not in shots.json", rep.unexpected),
    ):
        if items:
            lines.append(f"{title} ({len(items)}):")
            lines.extend(f"  {i}" for i in items)
    lines.append("OK" if rep.ok else "FAIL")
    return "\n".join(lines)


def _rel(target: str, out_file: str) -> str:
    return os.path.relpath(target, os.path.dirname(os.path.abspath(out_file)) or ".").replace(os.sep, "/")


def build_sheet(folder: str, manifest: dict, out_file: str, before: str | None = None) -> str:
    wanted = expected_files(manifest)
    by_shot = {}
    for e in wanted:
        by_shot.setdefault(e.shot_id, []).append(e)
    esc = html.escape
    rows = []
    for shot in manifest["shots"]:
        cells = []
        for e in by_shot[shot["id"]]:
            label = f"{e.part.split('_', 1)[-1] if e.part else 'shot'} · {e.width}×{e.height}"
            imgs = []
            for tag, base in (("before", before), ("now", folder)):
                if base is None:
                    continue
                path = os.path.join(base, e.name)
                if os.path.isfile(path):
                    src = esc(_rel(os.path.abspath(path), out_file))
                    imgs.append(f'<figure><a href="{src}"><img src="{src}" loading="lazy" alt=""></a>'
                                f'<figcaption>{tag if before else ""}</figcaption></figure>')
                else:
                    imgs.append(f'<figure class="gap"><div>missing</div><figcaption>{tag if before else ""}</figcaption></figure>')
            cells.append(f'<div class="cap"><h4>{esc(label)}</h4><div class="pair">{"".join(imgs)}</div></div>')
        gates = ", ".join(shot.get("gates", []))
        rows.append(
            f'<section><header><span class="id">{esc(shot["id"])}</span><h3>{esc(shot["title"])}</h3>'
            f'<span class="verdict">pass ☐ fail ☐</span></header>'
            f'<p class="frame">{esc(shot["frame"])}</p><p class="crit">{esc(shot["criteria"])}</p>'
            f'<p class="gates">Gates: {esc(gates)}</p><div class="caps">{"".join(cells)}</div></section>'
        )
    title = "Contact sheet" + (" (before and after)" if before else "")
    page = f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{title}</title>
<style>
body{{font:15px/1.45 system-ui,sans-serif;margin:24px;background:#1b1916;color:#e9e2d4}}
h1{{font-weight:600}} section{{border-top:1px solid #4a4238;padding:16px 0}}
header{{display:flex;gap:12px;align-items:baseline}} .id{{font:600 20px monospace;color:#c9a35a}}
h3{{margin:0;flex:1}} .verdict{{font-family:monospace;color:#bfb6a5}}
.frame{{color:#bfb6a5;margin:4px 0}} .crit{{margin:4px 0}} .gates{{font-size:13px;color:#8f8676;margin:4px 0}}
.caps{{display:flex;flex-wrap:wrap;gap:12px}} .cap h4{{margin:6px 0;font-weight:500;font-size:13px;color:#bfb6a5}}
.pair{{display:flex;gap:6px}} figure{{margin:0}} img{{width:360px;display:block;border:1px solid #4a4238}}
figcaption{{font-size:12px;color:#8f8676}} .gap div{{width:360px;height:180px;display:grid;place-items:center;border:1px dashed #6b5f50;color:#c96a5a}}
</style></head><body><h1>{title}</h1>
<p>Captures: {esc(os.path.abspath(folder))}{(" · baseline: " + esc(os.path.abspath(before))) if before else ""}</p>
{"".join(rows)}
</body></html>
"""
    with open(out_file, "w", encoding="utf-8") as f:
        f.write(page)
    return out_file


def markdown_table(folder: str, manifest: dict, link_prefix: str = "") -> str:
    wanted = expected_files(manifest)
    res = [tuple(r) for r in manifest["resolutions"]]
    head = "| Shot | What it must show | Gates | " + " | ".join(f"{w}×{h}" for w, h in res) + " | Result | Notes |"
    sep = "|---|---|---|" + "---|" * len(res) + "---|---|"
    lines = [head, sep]
    for shot in manifest["shots"]:
        links = []
        for w, h in res:
            names = [e.name for e in wanted if e.shot_id == shot["id"] and (e.width, e.height) == (w, h)]
            have = [n for n in names if os.path.isfile(os.path.join(folder, n))]
            if not have:
                links.append("missing")
            else:
                links.append(" ".join(f"[{(n.split('_', 1)[0])}]({link_prefix}{n})" for n in have)
                             + ("" if len(have) == len(names) else f" ({len(names) - len(have)} missing)"))
        crit = shot["criteria"].replace("|", "/")
        lines.append(f"| {shot['id']} {shot['title']} | {crit} | {', '.join(shot.get('gates', []))} | "
                     + " | ".join(links) + " | | |")
    return "\n".join(lines)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--manifest", default=DEFAULT_MANIFEST)
    sub = ap.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("check")
    c.add_argument("folder")
    c.add_argument("--min-bytes", type=int, default=DEFAULT_MIN_BYTES)
    s = sub.add_parser("sheet")
    s.add_argument("folder")
    s.add_argument("--out", required=True)
    s.add_argument("--before")
    t = sub.add_parser("table")
    t.add_argument("folder")
    t.add_argument("--link-prefix", default="")
    sub.add_parser("list")
    args = ap.parse_args(argv)
    manifest = load_manifest(args.manifest)
    if args.cmd == "list":
        for e in expected_files(manifest):
            print(e.name)
        return 0
    if args.cmd == "check":
        rep = check(args.folder, manifest, args.min_bytes)
        print(format_report(rep, len(expected_files(manifest))))
        return 0 if rep.ok else 1
    if args.cmd == "sheet":
        print(build_sheet(args.folder, manifest, args.out, args.before))
        return 0
    if args.cmd == "table":
        print(markdown_table(args.folder, manifest, args.link_prefix))
        return 0
    return 2


if __name__ == "__main__":
    sys.exit(main())
