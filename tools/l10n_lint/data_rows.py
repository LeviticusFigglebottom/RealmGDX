#!/usr/bin/env python3
"""data_rows: the words of data files that New Journey and the settings show stand in the string table too, by their row's id.

The data file says what a row says in English; the table (game/ui/strings/en_ui.json) holds the same sentence under a key made of the
row's id, so that another tongue has a place for it. ScreenWords.row(key, own) shows the table's words only while both agree, so a row
changed in the file alone falls back to English in every tongue: this tool finds it.

  python3 -I -B tools/l10n_lint/data_rows.py            names what is missing, different or left over; exit 1 if anything is
  python3 -I -B tools/l10n_lint/data_rows.py --write    writes it into the table
"""
from __future__ import annotations

import glob
import json
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TABLE = "game/ui/strings/en_ui.json"
LADDER = "game/progression/faction_ledger.gd"
PREFIXES = ("new_game.rule.", "new_game.first.", "new_game.where.", "new_game.option.", "new_game.preset.", "new_game.start.",
            "new_game.town.", "new_game.theme.", "controls.preset.", "errands.word.", "matters.word.", "dialogue.ask.", "words.thing.")


def load(rel: str):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as f:
        return json.load(f)


def option_label(value: str) -> str:
    """M6SchemaConfig.option_label."""
    t = value.replace("_", " ").strip()
    return t[:1].upper() + t[1:]


def slug(own: str) -> str:
    """ScreenWords.slug."""
    return re.sub(r"[^a-z0-9]+", "_", own.lower()).strip("_")


def in_code(rel: str, pattern: str) -> list[str]:
    with open(os.path.join(ROOT, rel), encoding="utf-8") as f:
        return re.findall(pattern, f.read())


def things() -> list[str]:
    """The names of things a page shows by themselves or with what they are made of (ScreenWords.noun)."""
    gear = load("game/items/data/items.json")
    out = [r["name"] for k in ("wear", "things", "cuts") for r in gear[k].values() if "name" in r] + list(gear["words"]["kinds"].values())
    for rel, k in (("combat/weapons.json", "nouns"), ("combat/armour.json", "pieces"), ("crafting/materials.json", "nouns")):
        for r in load("data/themes/fantasy/" + rel)[k].values():
            out += [r.get("name", "")] + list(r.get("variants", {}).values())
    for k, group in load("data/themes/fantasy/crafting/processes.json").items():
        out += list(group.values()) if isinstance(group, dict) else []
    out += [r["name"] for r in load("data/themes/fantasy/crafting/quirks.json")["quirks"].values()]
    for p in sorted(glob.glob(os.path.join(ROOT, "data/themes/fantasy/cultures/*.json"))):
        d = load(os.path.relpath(p, ROOT))
        out += [d["display"][k] for k in ("name", "adjective", "plural") if isinstance(d.get("display", {}).get(k), str)]
    out += [r.get("economy", {}).get("good", "").replace("_", " ") for r in load("data/crafting/materials.json")["materials"]]
    out += [n for n in in_code("game/crafting/crafting_data.gd", r'"wpn\.[a-z_.]+": "([^"]+)"')]
    out += in_code("game/items/gear_catalog.gd", r'_row\("\w+", "([^"]+)"') + ["Shots a minute", "health", "degrees", "spell staff"]
    out += list(load("data/themes/fantasy/chronicle/tags.json")["labels"].values())
    out += in_code("game/scenes/valley/valley_landscape_builder.gd", r'return "([A-Z][^"]+ [^"]+)"') + in_code("game/scenes/valley/valley_landscape_builder.gd", r'"district": "([^"]+)"')
    out += [v for k, v in load(TABLE)["strings"].items() if k.startswith("screen.market.good_")]
    out += in_code(LADDER, r'"label": "([^"]+)"')
    return [n for n in out if n and "{" not in n and "%" not in n]


def rows() -> dict[str, str]:
    out: dict[str, str] = {}
    for n in things():
        out.setdefault("words.thing." + slug(n), n)
    words = load("data/config/journey_words.json")
    for key, r in words["rules"].items():
        for k in ("name", "line"):
            out["new_game.rule.%s.%s" % (key.lower(), k)] = r.get(k, "")
    for k, v in words["where"].items():
        out["new_game.where." + k] = v
    out["new_game.first.title"] = words["first_page_title"]
    out["new_game.first.under"] = words["first_page_under"]
    for r in words["first_page"]:
        out["new_game.first.%s.name" % r["key"].lower()] = r["name"]
        for i, c in enumerate(r["choices"]):
            out["new_game.first.%s.choice%d" % (r["key"].lower(), i)] = c["text"]
    for kd in load("data/config/schema.json")["knobs"]:
        for v in kd.get("options") or []:
            if isinstance(v, str) and re.fullmatch(r"[A-Za-z][A-Za-z0-9_]*", v):
                out["new_game.option." + v.lower()] = option_label(v)
    for p in sorted(glob.glob(os.path.join(ROOT, "data/config/presets/*.json"))):
        d = load(os.path.relpath(p, ROOT))
        out["new_game.preset.%s.label" % d["id"]] = d.get("label", "")
        out["new_game.preset.%s.pitch" % d["id"]] = d.get("pitch", "")
    starts = load("data/world/journey_starts.json")
    for e in starts["places"]:
        pre = "new_game.start.%s." % e["place"]
        for k in ("kind", "line", "arrive"):
            out[pre + k] = e.get(k, "")
        for k, v in e.get("lands", {}).items():
            out[pre + "land." + k] = v
        for i, s in enumerate(e.get("sights", [])):
            out[pre + "sight%d.title" % i] = s["title"]
            out[pre + "sight%d.text" % i] = s["text"]
    c = starts["country"]
    out["new_game.start.country.line"] = c["line"]
    out["new_game.start.country.arrive"] = c["arrive"]
    for i, v in enumerate(c["kind_by_tier"]):
        out["new_game.start.country.kind%d" % i] = v
    for k, v in load("data/themes/fantasy/towns/anyone.json")["words"].items():
        for i, one in enumerate(v if isinstance(v, list) else []):
            out["new_game.town.%s%d" % (k, i)] = one
        if isinstance(v, str):
            out["new_game.town." + k] = v
    out["new_game.theme.fantasy.name"] = "Fantasy"          # FantasyAdapter: the first setting has no file of its own
    for p in sorted(glob.glob(os.path.join(ROOT, "data/themes/*/theme.json"))):
        d = load(os.path.relpath(p, ROOT))
        out["new_game.theme.%s.name" % os.path.basename(os.path.dirname(p))] = str(d.get("name", "")).split(":")[0].strip()
    for p in sorted(glob.glob(os.path.join(ROOT, "data/input/presets/*.json"))):
        out["controls.preset." + os.path.splitext(os.path.basename(p))[0]] = load(os.path.relpath(p, ROOT)).get("label", "")
    for pre, rel in (("errands.word.", "data/quests/errands.json"), ("matters.word.", "data/matters/matters.json")):
        for k, v in load(rel)["words"].items():
            if isinstance(v, str) and not re.search(r"\{[A-Z]", v):      # ({Title}: the table has no such placeholder; it stays the file's)
                out[pre + k] = v
    out["dialogue.ask.trade"] = load("data/themes/fantasy/progression/household.json")["ask"]
    out["dialogue.ask.weather"] = load("data/themes/fantasy/realm/weather_words.json")["ask"]
    return {k: v for k, v in out.items() if v}


def main() -> int:
    path = os.path.join(ROOT, TABLE)
    with open(path, encoding="utf-8", newline="") as f:
        text = f.read()
    have = json.loads(text)["strings"]
    want = rows()
    off = sorted(k for k in want if have.get(k) != want[k])
    left = sorted(k for k in have if k.startswith(PREFIXES) and k not in want)
    if "--write" in sys.argv:
        nl = "\r\n" if "\r\n" in text else "\n"
        lines = text.split(nl)
        gone = set(off) | set(left)
        lines = [l for l in lines if not (m := re.match(r'\s*"([^"]+)": ', l)) or m[1] not in gone]
        end = max(i for i, l in enumerate(lines) if re.match(r"    \"", l) or re.match(r"    }", l))
        if not lines[end].rstrip().endswith(","):
            lines[end] += ","
        new = ["    %s: %s," % (json.dumps(k), json.dumps(want[k], ensure_ascii=False)) for k in off]
        if new:
            new[-1] = new[-1][:-1]
        else:
            lines[end] = lines[end].rstrip(",")
        lines[end + 1:end + 1] = new
        text = nl.join(lines)
        assert json.loads(text)["strings"] == {**{k: v for k, v in have.items() if k not in gone}, **{k: want[k] for k in off}}
        with open(path, "w", encoding="utf-8", newline="") as f:
            f.write(text)
        print("data_rows: %d written, %d taken out" % (len(off), len(left)))
        return 0
    for k in off:
        print("D001 %s: the table says %r, the file %r" % (k, have.get(k), want[k]))
    for k in left:
        print("D002 %s: in the table, and no row of a data file is called that" % k)
    print("data_rows: %d rows, %d faults" % (len(want), len(off) + len(left)))
    return 1 if off or left else 0


if __name__ == "__main__":
    sys.exit(main())
