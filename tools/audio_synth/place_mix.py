"""The mixing rule of the places in Python: the same data (data/audio/places.json) and the same sums as
game/audio/world/places_rule.gd, for the listening sheets and the gauges. places_agree.json holds both to one set of numbers.

    python tools/audio_synth/place_mix.py agree        writes game/audio/world/tests/places_agree.json
    python tools/audio_synth/place_mix.py report       how far apart the biomes and the dungeon kinds are
"""
from __future__ import annotations

import json
import math
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np

import au_kit as k

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "data" / "audio" / "places.json"
AUDIO = ROOT / "game" / "audio"
AGREE = AUDIO / "world" / "tests" / "places_agree.json"
NAMES = ["hour", "night", "wind", "gust", "rain", "lightning", "temp", "woods", "shut", "town", "people", "market", "siege", "hearth", "room",
         "hush", "level", "swell", "ebb", "mouth", "asleep", "sun"]
MOMENTS = {"spring dawn": {"hour": 5.5, "season": "spring"}, "summer noon": {"hour": 13.0, "season": "summer"},
           "autumn dusk": {"hour": 19.5, "season": "autumn"}, "summer night": {"hour": 1.0, "season": "summer"}, "winter day": {"hour": 11.0, "season": "winter"}}


def load() -> dict:
    return json.loads(DATA.read_text(encoding="utf-8"))


def curve(c: list[float], x: float) -> float:
    if x <= c[0]:
        return c[1]
    for i in range(2, len(c), 2):
        if x <= c[i]:
            return c[i - 1] + (c[i + 1] - c[i - 1]) * (x - c[i - 2]) / (c[i] - c[i - 2])
    return c[-1]


def _waves(rows: list, t: float) -> float:
    return sum(a * math.sin(2.0 * math.pi * t / p + ph) for p, a, ph in rows)


def _smooth(a: float, b: float, x: float) -> float:
    u = min(1.0, max(0.0, (x - a) / (b - a)))
    return u * u * (3.0 - 2.0 * u)


def night_of(h: float) -> float:                      # SoundFacts.night_of
    h %= 24.0
    return 1.0 - _smooth(4.5, 6.5, h) if h < 12.0 else _smooth(19.0, 21.5, h)


def facts(d: dict, f: dict, t: float = 0.0) -> dict:
    """The numbers the curves read. `f`: hour, wind, rain, temp, woods, roof, walls, town, people ... (what is left out is calm)."""
    r = d["rule"]
    x = {n: 0.0 for n in NAMES} | {"hour": 12.0, "wind": 0.2, "temp": 14.0, "woods": 0.35, "room": 14.0} | {n: float(v) for n, v in f.items() if n in NAMES}
    x["night"] = night_of(x["hour"])
    x["sun"] = x["hour"] % 24.0                       # a moment here has no day of the year (DayLight.sun_hour without one)
    x["shut"] = float(f.get("shut", f.get("roof", 0.0) * (r["shut"][0] + r["shut"][1] * f.get("walls", 0.0))))
    x["gust"] = min(1.3, max(0.0, x["wind"] * (1.0 + r["gust"]["depth"] * _waves(r["gust"]["waves"], t))))
    x["swell"] = min(1.0, max(0.0, 0.5 + _waves(r["swell"], t)))
    x["ebb"] = min(1.0, max(0.0, 0.5 + _waves(r["ebb"], t)))
    return x


def _by(row: dict, x: dict, season: str, weather: str) -> float:
    g = 1.0
    for name, c in row.get("by", []):
        g *= curve(c, x[name])
    for key, val in (("season", season), ("weather", weather)):
        if key in row:
            g *= row[key].get(val, row[key].get("*", 1.0))
    return g


def recipe(d: dict, place: str) -> tuple[dict, bool]:
    """`place`: a biome's id, or "under:<kind>"."""
    if place.startswith("under:"):
        return d["dungeons"].get(place, d["dungeons"]["under:cave"]), True
    row = d["biomes"].get(place, d["biomes"]["temperate_meadow"])
    return row, bool(row.get("under", False))


def turn(row: dict, key: str, season: str, night: float) -> float:
    """What the year and the night do to one layer or call of this biome alone."""
    t = row.get("turn")
    return 1.0 if t is None else t.get(season, {}).get(key, 1.0) * (1.0 + (t.get("night", {}).get(key, 1.0) - 1.0) * night)


def air_of(d: dict, place: str, room: list[str]) -> str:
    """The row of `airs` a room has: the first in the order of the data whose name is among what the room is known by."""
    if not recipe(d, place)[1]:
        return ""
    return next((key for key in d.get("airs", {}) if key in room), "")


def layers(d: dict, place: str, air: str = "") -> dict:
    row, under = recipe(d, place)
    out = {} if under else {n: [float(w), 1.0] for n, w in d["sky"].items()}
    for n, w in row["layers"].items():
        out[n] = [float(w[0]), float(w[1])] if isinstance(w, list) else [float(w), 1.0]
    a = d.get("airs", {}).get(air)
    if a:
        out = {n: [w[0] * a.get("bed", 1.0), w[1]] for n, w in out.items()}
        for n, w in a.get("layers", {}).items():
            out[n] = [float(w[0]), float(w[1])] if isinstance(w, list) else [float(w), out[n][1] if n in out else 1.0]
    return {n: w for n, w in out.items() if w[0] > 0.0}


def calls_of(d: dict, place: str, air: str = "") -> dict:
    out = dict(recipe(d, place)[0]["calls"])
    a = d.get("airs", {}).get(air)
    if a:
        out = {n: w * a.get("say", 1.0) for n, w in out.items()} | a.get("calls", {})
    return {n: float(w) for n, w in out.items() if w > 0.0}


def gains(d: dict, place: str, x: dict, season: str = "summer", weather: str = "clear", air: str = "") -> dict:
    """layer -> amplitude, before the loudest `max_loops` are chosen."""
    own, under = recipe(d, place)
    r = d["rule"]
    out = {}
    for n, (w, _p) in layers(d, place, air).items():
        row = d["layers"][n]
        g = w * _by(row, x, season, weather) * 10.0 ** (row.get("db", 0) / 20.0) * turn(own, n, season, x["night"])
        if under:
            g *= curve(r["under_ebb"], x["ebb"])
        elif row.get("side", "out") == "out":
            g *= curve(r["shut_gain"], x["shut"])
        if g >= r["floor"]:
            out[n] = g
    return out


def heard(d: dict, g: dict, town: float = 0.0) -> dict:
    r = d["rule"]
    most = min(r["max_loops"], r["town_loops"]) if town >= r["town_from"] else r["max_loops"]
    return dict(sorted(g.items(), key=lambda kv: (-kv[1], kv[0]))[:most])


def calls(d: dict, place: str, x: dict, season: str = "summer", weather: str = "clear", air: str = "") -> dict:
    row, _ = recipe(d, place)
    out = {}
    for n, w in calls_of(d, place, air).items():
        c = d["calls"][n]
        g = float(w) * turn(row, n, season, x["night"]) * _by(c, x, season, weather) * _by(d["rule"]["kinds"][c["kind"]], x, season, weather)
        if g > 0.0:
            out[n] = g
    return out


# ------------------------------------------------------------------------------------------------ how far apart
@lru_cache(None)
def sound(cue: str) -> np.ndarray:
    for folder in ("amb", "sfx"):
        for ext in (".ogg", ".mp3"):
            p = AUDIO / folder / (cue + ext)
            if p.exists():
                return k.read(p)
    raise FileNotFoundError(cue)


EDGES = np.geomspace(40.0, 16000.0, 25)


@lru_cache(None)
def spectrum(cue: str) -> tuple:
    """Power in 24 third-octave-like bands, of the file as it ships."""
    from scipy import signal
    f, p = signal.welch(np.mean(sound(cue), axis=1), k.SR, nperseg=8192)
    return tuple(float(np.sum(p[(f >= a) & (f < b)])) * float(f[1]) for a, b in zip(EDGES, EDGES[1:]))


def bed(d: dict, place: str, x: dict, season: str, weather: str = "clear", air: str = "") -> np.ndarray:
    """The bed's bands in dB: the layers' powers added (they do not know of each other), each at its pitch."""
    at = np.arange(24.0)
    tot = np.full(24, 1e-9)
    w = layers(d, place, air)
    for n, g in heard(d, gains(d, place, x, season, weather, air), x["town"]).items():
        s = np.array(spectrum(d["layers"][n]["cue"]))
        shift = 24.0 * math.log(w[n][1]) / math.log(EDGES[-1] / EDGES[0])
        tot += g * g * np.interp(at - shift, at, s)
    return 10.0 * np.log10(tot)


def _place_facts(d: dict, place: str, m: dict) -> dict:
    """A biome's own warmth and wind at a moment (data/biomes), so that a gauge compares what is really heard there."""
    if place.startswith("under:"):
        return facts(d, m, 20.0)
    own = ROOT / "data" / "biomes" / f"{place}.json"                 # else one of the country's own lands (data_root.gd reads both the same way)
    b = json.loads((own if own.exists() else ROOT / "data" / "world" / "region_biomes" / own.name).read_text(encoding="utf-8"))
    c = b["matter"]["ambient_c"] if isinstance(b["matter"]["ambient_c"], dict) else {"day": 15, "night": 6, "season_swing": 8}
    n = night_of(m["hour"])
    t = c["day"] * (1 - n) + c["night"] * n + {"summer": 0.5, "winter": -1.0, "spring": -0.2, "autumn": -0.3}[m["season"]] * c["season_swing"]
    woods = {"temperate": 0.5, "highland": 0.35, "tropical": 0.8, "cold": 0.3, "dark": 0.4, "arcane": 0.4}.get(b["family"], 0.15)
    return facts(d, m | {"temp": t, "wind": min(1.0, 0.22 * float(b["weather"].get("wind_mult", 1.0) or 0.0)), "woods": woods}, 20.0)


def likeness(d: dict, places: list[str]) -> dict:
    """For each pair: the bed's difference (dB, mean over bands within 45 dB of the loudest, over the moments) and the share
    of the calls they do not have in common (weights, 0 the same .. 1 nothing shared)."""
    moments = MOMENTS if not places[0].startswith("under:") else {f"at {i}": {"hour": 12.0, "season": "summer"} for i in range(1)}
    beds, evs = {}, {}
    for p in places:
        xs = [(_place_facts(d, p, m), m["season"]) for m in moments.values()]
        beds[p] = [bed(d, p, x, s) for x, s in xs]
        ev: dict[str, float] = {}
        for x, s in xs:
            for n, g in calls(d, p, x, s).items():
                ev[n] = ev.get(n, 0.0) + g
        tot = sum(ev.values()) or 1.0
        evs[p] = {n: g / tot for n, g in ev.items()}
    out = {}
    for i, a in enumerate(places):
        for b in places[i + 1:]:
            dist = []
            for u, v in zip(beds[a], beds[b]):
                use = np.maximum(u, v) > max(u.max(), v.max()) - 45.0
                dist.append(float(np.mean(np.abs(u - v)[use])))
            same = sum(min(evs[a].get(n, 0.0), evs[b].get(n, 0.0)) for n in evs[a])
            out[(a, b)] = (float(np.mean(dist)), 1.0 - same)
    return out


SEASONS = ("spring", "summer", "autumn", "winter")
HOURS = {"dawn": 5.5, "noon": 13.0, "dusk": 19.5, "night": 1.0}


def changed(a: list[dict], b: list[dict]) -> float:
    """How much of what sounds is not the same: 0 nothing changed, 1 nothing shared. Beds and calls apart, the greater."""
    out = 0.0
    for p, q in zip(a, b):
        whole = sum(p.values()) + sum(q.values())
        if whole > 0:
            out = max(out, sum(abs(p.get(n, 0.0) - q.get(n, 0.0)) for n in set(p) | set(q)) / whole)
    return out


def year(d: dict, place: str) -> dict:
    """Is a land heard to have hours and seasons? `season`: the two seasons most alike, at the hour that tells them best;
    `night`: noon against night, in the season that tells them best."""
    at = {}
    for s in SEASONS:
        for h, hour in HOURS.items():
            x = _place_facts(d, place, {"hour": hour, "season": s})
            at[s, h] = [heard(d, gains(d, place, x, s), x["town"]), calls(d, place, x, s)]
    return {"season": min(max(changed(at[a, h], at[b, h]) for h in HOURS) for i, a in enumerate(SEASONS) for b in SEASONS[i + 1:]),
            "night": max(changed(at[s, "noon"], at[s, "night"]) for s in SEASONS), "at": at}


def year_table(d: dict) -> str:
    out = ["# What each land sounds like through the day and the year", "",
           "From `data/audio/places.json` by `python3 -B tools/audio_synth/place_mix.py year`, in calm clear weather at each land's own warmth. The share that is not the same: 0 nothing, 1 all.",
           "`seasons`: the two seasons most alike. `night`: noon against night. A test holds every land to at least 0.08 and 0.10.", "",
           "| Land | seasons | night | bed at a summer noon | bed in a winter night | calls of spring's dawn |", "| --- | --- | --- | --- | --- | --- |"]
    top = lambda g, n: ", ".join(q.replace("_", " ") for q in sorted(g, key=lambda q: -g[q])[:n]) or "-"
    for b in d["biomes"]:
        y = year(d, b)
        out.append(f"| {b.replace('_', ' ')} | {y['season']:.2f} | {y['night']:.2f} | {top(y['at']['summer', 'noon'][0], 3)} | {top(y['at']['winter', 'night'][0], 3)} | {top(y['at']['spring', 'dawn'][1], 4)} |")
    return "\n".join(out) + "\n"


def apart(row: tuple) -> float:
    """One number for a pair: 6 dB of difference in the bed count as much as calls with nothing in common."""
    return row[0] / 6.0 + row[1]


# ------------------------------------------------------------------------------------------------ the two readers agree
def agree_rows(d: dict) -> list[dict]:
    r = k.rng("agree")
    places = list(d["biomes"]) + list(d["dungeons"]) + ["no_such_biome", "under:no_such_kind"]
    out = []
    for i, p in enumerate(places * 3):
        f = {"hour": round(float(r.uniform(0, 24)), 2), "wind": round(float(r.uniform(0, 1)), 3), "rain": round(float(r.uniform(0, 1)), 3), "temp": round(float(r.uniform(-15, 38)), 1),
             "woods": round(float(r.uniform(0, 1)), 2), "roof": float(r.choice([0, 0, 0.33, 1])), "walls": float(r.choice([0, 0.25, 1])), "town": float(r.choice([0, 0.5, 1])),
             "people": int(r.integers(0, 300)), "market": int(r.integers(0, 2)), "siege": int(r.random() < 0.15), "hearth": int(r.integers(0, 2)),
             "hush": float(r.choice([0, 0, 0.1, 1])), "level": int(r.integers(0, 4)), "mouth": float(r.choice([0, 0, 0.5, 1]))}
        s = ["spring", "summer", "autumn", "winter"][int(r.integers(0, 4))]
        w = ["clear", "overcast", "fog", "rain", "storm", "snow", "blizzard", "sandstorm", "heatwave"][i % 9]
        t = round(float(r.uniform(0, 400)), 2)
        x = facts(d, f, t)
        out.append({"place": p, "facts": f, "season": s, "weather": w, "t": t, "gust": round(x["gust"], 5),
                    "loops": {n: round(g, 5) for n, g in heard(d, gains(d, p, x, s, w), x["town"]).items()}, "calls": {n: round(g, 5) for n, g in calls(d, p, x, s, w).items()}})
    kinds = list(d["dungeons"])
    for i, key in enumerate([*d.get("airs", {}), "no_such_room"]):                  # a room's own air over a kind's bed, each in two kinds
        for p in (kinds[i % len(kinds)], kinds[(i * 7 + 3) % len(kinds)]):
            f = {"hush": float(r.choice([0, 0, 0.1, 1])), "level": int(r.integers(0, 4)), "asleep": round(float(r.uniform(0, 1)), 2)}
            t, room = round(float(r.uniform(0, 400)), 2), ["what_nobody_wrote_down", key]
            x, a = facts(d, f, t), air_of(d, p, room)
            out.append({"place": p, "room": room, "facts": f, "season": "summer", "weather": "clear", "t": t, "gust": round(x["gust"], 5),
                        "loops": {n: round(g, 5) for n, g in heard(d, gains(d, p, x, air=a)).items()}, "calls": {n: round(g, 5) for n, g in calls(d, p, x, air=a).items()}})
    return out


def main() -> int:
    d = load()
    if sys.argv[1:] == ["agree"]:
        rows = agree_rows(d)
        AGREE.write_text(json.dumps({"_doc": f"What place_mix.py makes of data/audio/places.json at {len(rows)} made-up moments; places_rule.gd must say the same (test_places_voice.gd). Rewritten by: python tools/audio_synth/place_mix.py agree",
                                     "rows": rows}, separators=(",", ":")) + "\n", encoding="utf-8")
        return 0
    if sys.argv[1:] == ["year"]:
        (ROOT / "docs/cloud/au/BEDS.md").write_text(year_table(d), encoding="utf-8")
        return 0
    for places in (list(d["biomes"]), list(d["dungeons"])):
        rows = sorted((apart(v), a, b, v) for (a, b), v in likeness(d, places).items())
        print(f"{len(places)} places, {len(rows)} pairs; the nearest:")
        for s, a, b, v in rows[:8]:
            print(f"  {s:.2f}  {a} / {b}: bed {v[0]:.1f} dB, calls {v[1]:.2f}")
        print(f"  median {rows[len(rows) // 2][0]:.2f}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
