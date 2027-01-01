"""The listening sheets of the places: mixed in Python by the recipes and the rule of data/audio/places.json (place_mix.py), as the
game mixes them, with the same files. What the game's own engine adds (a call's direction, the bus reverb) is drawn simply.

    python tools/audio_synth/place_sheets.py OUT_DIR [weather biomes dungeons day year]
"""
from __future__ import annotations

import math
import sys
from functools import lru_cache
from pathlib import Path
from typing import Callable

import numpy as np
from scipy import signal

import au_kit as k
import generate_sfx_pack as g
import place_loops as L
import place_mix as m

SR = k.SR
STEP = 0.1


def _pitched(x: np.ndarray, p: float) -> np.ndarray:
    """Played `p` times as fast (as pitch_scale does)."""
    if abs(p - 1.0) < 1e-3:
        return x
    at = np.arange(int(x.shape[0] / p)) * p
    return np.column_stack([np.interp(at, np.arange(x.shape[0]), x[:, c]) for c in range(x.shape[1])])


@lru_cache(None)
def _variants(cue: str) -> tuple:
    return tuple(f"{cue}_{i}" for i in range(1, 9) if any((m.AUDIO / "sfx" / f"{cue}_{i}{e}").exists() for e in (".ogg", ".mp3"))) or (cue,)


def _between(a: list, r: np.random.Generator) -> float:
    return float(r.uniform(a[0], a[1]))


def render(d: dict, place: str, seconds: float, now: Callable[[float], dict], season: str = "summer", weather: str = "clear", seed: str = "sheet", t0: float = 0.0,
           warm: float = 5.0, thunder: list | None = None, log: list | None = None) -> np.ndarray:
    """`now(t)`: the facts at second t. `thunder`: [(second of the flash, km)], else by the rule's own chance. `warm`: seconds before
    the first, so that a piece begins in the middle of things. `log` takes (second, cue) of every call."""
    r = k.rng("sheet_" + place + seed)
    rule = d["rule"]
    n = int(seconds * SR)
    steps = int((seconds + warm) / STEP) + 2
    own = m.layers(d, place)
    under = m.recipe(d, place)[1]
    lines: dict[str, np.ndarray] = {}
    shut = np.zeros(steps)
    acts = []
    for i in range(steps):
        t = i * STEP - warm
        x = m.facts(d, now(max(t, 0.0)), t0 + t)
        shut[i] = x["shut"]
        for name, a in m.heard(d, m.gains(d, place, x, season, weather), x["town"]).items():
            lines.setdefault(name, np.zeros(steps))[i] = a
        acts.append((m.calls(d, place, x, season, weather), x))
    k1 = 1.0 - math.exp(-STEP / rule["follow_s"])
    out, inn = np.zeros((n, 2)), np.zeros((n, 2))
    at = (np.arange(n) / SR + warm) / STEP
    for name, line in lines.items():
        a = signal.lfilter([k1], [1.0, k1 - 1.0], line)
        y = _pitched(m.sound(d["layers"][name]["cue"]), own[name][1])
        y = np.roll(y, int(r.integers(0, y.shape[0])), axis=0)
        y = np.tile(y, (n // y.shape[0] + 1, 1))[:n] * np.interp(at, np.arange(steps), a)[:, None]
        if d["layers"][name].get("side") == "in":
            inn += y
        else:
            out += y

    def say(cue: str, t: float, db: float, dist: float, pan: float, pitch: float) -> None:
        if 0.0 <= t < seconds:
            v = str(r.choice(_variants(cue)))
            y = np.mean(_pitched(m.sound(v), pitch), axis=1) * math.sqrt(2.0)      # k.read lays a mono file on both sides
            g.add_mono(out, y, t, pan * 0.8, 10.0 ** ((db + rule["call_db"] - 20.0 * math.log10(max(dist / 2.5, 0.35))) / 20.0))
            if log is not None:
                log.append((round(t, 1), v))

    rest = {"life": float(r.uniform(0.5, 4)), "land": float(r.uniform(2, 12))}
    singers: list[dict] = []
    for i in range(steps):                                                     # who sings: places_voice.gd _sing and _choose
        t = i * STEP - warm
        here, x = acts[i]
        for s in singers[:]:
            s["wait"] -= STEP
            if s["wait"] > 0:
                continue
            if s["left"] <= 0 or s["call"] not in here:
                singers.remove(s)
                continue
            s["left"] -= 1
            c = d["calls"][s["call"]]
            s["wait"] = 2.5 + _between(c.get("gap", [2, 5]), r)
            say(c["cue"], t, c["db"] + float(r.uniform(-3, 0)) + k.db(m.curve(rule["shut_gain"], x["shut"])), s["dist"], s["pan"], s["pitch"])
        for choir in ("life", "land"):
            mine = {c: a for c, a in here.items() if (d["calls"][c]["kind"] == "land") == (choir == "land")}
            a = sum(mine.values())
            if a <= 0 or sum(s["choir"] == choir for s in singers) >= (int(m.curve(rule["singers"], a)) if choir == "life" else 1):
                continue
            rest[choir] -= STEP * min(a, rule["activity_max"])
            if rest[choir] > 0:
                continue
            rest[choir] = _between(rule[choir + "_rest_s"], r)
            names = list(mine)
            c = str(r.choice(names, p=np.array([mine[q] for q in names]) / a))
            spec = d["calls"][c]
            singers.append({"call": c, "choir": choir, "wait": 0.0, "left": round(_between(spec.get("phrases", [1, 1]), r)), "pan": float(r.uniform(-1, 1)),
                            "dist": _between(spec["dist"], r), "pitch": float(r.uniform(0.93, 1.08))})
    if not under:
        th = rule["thunder"]
        if thunder is None:
            thunder, wait = [], float(r.exponential(1.0))
            for i in range(steps):
                x = acts[i][1]
                wait -= STEP / 60.0 * m.curve(th["a_minute"], x["lightning"]) * th["weather"].get(weather, th["weather"]["*"])
                if wait <= 0:
                    wait = float(r.exponential(1.0))
                    thunder.append((i * STEP - warm, th["km"][0] + (th["km"][1] - th["km"][0]) * float(r.uniform()) ** m.curve(th["skew"], x["lightning"])))
        for t, km in thunder:
            say("pl_thunder_" + ("near" if km < th["near_km"] else "mid" if km < th["mid_km"] else "far"), t + km / th["sound_km_s"], th["db"] - 0.9 * km, 3.4, float(r.uniform(-0.6, 0.6)), 1.0)
    k2 = STEP / rule["shut_s"] / 1.2                                            # the wall, and the echo of the land or the hall
    line = np.interp(at, np.arange(steps), signal.lfilter([k2], [1.0, k2 - 1.0], shut))
    if float(line.max()) > 0.02:
        kept = [out, *(g.sos_filter(out, None, 10 ** m.curve(rule["shut_cut_log"], q), 2) for q in (0.35, 0.7, 1.0))]
        u = np.interp(line, [0, 0.35, 0.7, 1.0], [0, 1, 2, 3])[:, None]
        out = sum(s * np.clip(1 - np.abs(u - i), 0, 1) for i, s in enumerate(kept))
    wet, size = m.recipe(d, place)[0].get("echo", [0.05, 0.2])
    if wet > 0.04:
        out = out + (L.hall(out, 0.4 + 2.6 * size, 1.0, k.rng("room"), 3800.0, 0.02) - 0.4 * out) * wet * 0.8
    return out + inn


def _edge(x: np.ndarray, s: float = 0.35) -> np.ndarray:
    e = int(s * SR)
    y = x.copy()
    y[:e] *= np.linspace(0, 1, e)[:, None]
    y[-e:] *= np.linspace(1, 0, e)[:, None]
    return y


def _calls(log: list) -> str:
    return "calls: " + " ".join(sorted({n.removeprefix("pl_").rsplit("_", 1)[0] for _, n in log})) if log else "the bed alone"


def _piece(d: dict, place: str, f: dict, seed: str, s: float, of: float, season: str = "summer") -> tuple[np.ndarray, str]:
    """The `s` seconds, of `of` rendered, in which most different calls begin; and how many calls a minute there are in all."""
    log: list = []
    y = render(d, place, of, lambda t: f, season, "clear", seed=seed, warm=20.0, t0=40.0, log=log)
    at = max(np.arange(0.0, of - s, 0.5), key=lambda a: (len({n.rsplit("_", 1)[0] for t, n in log if a + 0.2 <= t < a + s - 1.2}), -a))
    here = [(t, n) for t, n in log if at <= t < at + s]
    return y[int(at * SR):int((at + s) * SR)], f"{_calls(here)}; {60.0 * len(log) / of:.0f} calls a minute"


NOTE = ("Mixed in Python from the game's own files by data/audio/places.json, the rule the game uses (tests hold both to the same numbers). "
        "The numbers are measured; nobody has listened.")


PICKED = " Each piece is that stretch of a longer one (45 or 60 s) in which most different calls are heard; between them it is emptier, as the calls a minute say."


def weather(d: dict, out: Path) -> None:
    def a(**q):
        return lambda t: q
    rows = [("calm meadow, a morning in June", "temperate_meadow", 9, a(hour=8.5, wind=0.15, temp=16), "summer", "clear", None),
            ("the same, wind that rises in gusts", "temperate_meadow", 12, lambda t: {"hour": 12, "wind": 0.25 + 0.04 * t, "temp": 16}, "summer", "overcast", None),
            ("wind in pines", "pine_upland", 9, a(hour=12, wind=0.5, woods=0.8), "summer", "overcast", None),
            ("wind in a canyon", "redrock_canyon", 9, a(hour=12, wind=0.45, woods=0.05), "summer", "clear", None),
            ("light rain on a meadow", "temperate_meadow", 8, a(hour=12, rain=0.25, wind=0.2, woods=0.1), "summer", "rain", None),
            ("steady rain in a wood", "mixed_forest", 9, a(hour=12, rain=0.6, wind=0.25, woods=0.9), "summer", "rain", None),
            ("rain on a lake", "lakeland", 8, a(hour=12, rain=0.6, wind=0.2, woods=0.2), "summer", "rain", None),
            ("heavy rain, a flash at 2 s with its thunder at 5 s; a near one at 11 s", "temperate_meadow", 17, a(hour=15, rain=0.94, wind=0.6), "summer", "storm", [(2.0, 1.02), (10.0, 0.4)]),
            ("the storm, and at 4 s through the door into the house: rain on the roof and the hearth", "temperate_meadow", 12,
             lambda t: {"hour": 15, "rain": 0.94, "wind": 0.6} | ({"roof": 1.0, "walls": 1.0, "hearth": 1} if t > 4 else {}), "summer", "storm", [(0.5, 2.6)]),
            ("snow: the hush", "taiga", 9, a(hour=12, rain=0.5, wind=0.15, temp=-6, woods=0.6), "winter", "snow", None),
            ("a blizzard on the tundra", "tundra", 10, a(hour=12, rain=0.9, wind=0.8, temp=-15), "winter", "blizzard", None),
            ("a sandstorm in the dunes", "desert_dunes", 10, a(hour=14, wind=0.8, temp=35, woods=0), "summer", "sandstorm", None)]
    k.sheet([{"x": _edge(render(d, p, s, f, se, w, seed=say, thunder=th or [])), "say": say, "gap": 0.5} for say, p, s, f, se, w, th in rows], out / "1_weather", "Weathers and winds", NOTE)


def biomes(d: dict, out: Path) -> None:
    names = list(d["biomes"])
    for part in range(0, len(names), 14):
        rows = []
        for b in names[part:part + 14]:
            for hour, s in ((9.0, "day"), (0.5, "night")):
                x = m._place_facts(d, b, {"hour": hour, "season": "summer"})
                f = {n: x[n] for n in ("hour", "wind", "temp", "woods")}
                y, say = _piece(d, b, f, "b" + s, 5.0, 45.0)
                rows.append({"x": _edge(y, 0.25), "say": f"{b.replace('_', ' ')} {s}, {say}", "gap": 0.1 if s == "day" else 0.5})
        k.sheet(rows, out / f"{2 + part // 14}_biomes", f"The biomes, sheet {1 + part // 14} of 3: each five seconds of day, five of night, in summer", NOTE + PICKED)


def dungeons(d: dict, out: Path) -> None:
    names = list(d["dungeons"])
    for part in range(0, len(names), 15):
        rows = []
        for q in names[part:part + 15]:
            y, say = _piece(d, q, {"hour": 12.0}, "d", 8.5, 60.0)
            rows.append({"x": _edge(y), "say": f"{q[6:].replace('_', ' ')}, {say}", "gap": 0.4})
        k.sheet(rows, out / f"{5 + part // 15}_dungeons", f"The dungeon kinds, sheet {1 + part // 15} of 2: eight seconds each", NOTE + PICKED)


def day(d: dict, out: Path) -> None:
    """From midnight to midnight, an hour in five seconds."""
    for i, (say, town) in enumerate((("a town on a market day in May", True), ("a meadow in June", False))):
        def f(t, town=town):
            return {"hour": min(23.99, t / 5.0), "wind": 0.2, "temp": 13 + 7 * math.sin((t / 5.0 - 9) / 24 * 2 * math.pi), "woods": 0.1 if town else 0.3} | (
                {"town": 1.0, "people": 180, "market": 1} if town else {})
        y = render(d, "temperate_meadow", 120.0, f, "spring" if town else "summer", "clear", seed="day" + str(i))
        rows = [{"x": y[int(a * SR):int(b * SR)], "say": w, "at": 0.5 + a} for a, b, w in
                ((0, 20, "midnight to four"), (20, 35, "four to seven: dawn"), (35, 60, "seven to noon"), (60, 85, "noon to five"), (85, 110, "five to ten: dusk"), (110, 120, "ten to midnight"))]
        k.sheet(rows, out / f"{7 + i}_day_{'town' if town else 'meadow'}", f"A day, midnight to midnight, an hour in five seconds: {say}", NOTE)


def year(d: dict, out: Path) -> None:
    """The four seasons in lands where the year was not heard before `turn`: five seconds each."""
    rows = []
    for b, hour in (("glacier", 13.0), ("desert_dunes", 1.0), ("coastal_cliffs", 13.0), ("fungal_forest", 13.0), ("tundra", 13.0)):
        for s in ("spring", "summer", "autumn", "winter"):
            x = m._place_facts(d, b, {"hour": hour, "season": s})
            f = {n: x[n] for n in ("hour", "wind", "temp", "woods")}
            y, say = _piece(d, b, f, "y" + s, 5.0, 40.0, s)
            rows.append({"x": _edge(y, 0.25), "say": f"{b.replace('_', ' ')} in {s}, {'night' if hour < 5 else 'noon'}; {say}", "gap": 0.1 if s != "winter" else 0.6})
    k.sheet(rows, out / "9_year", "The year in five lands: spring, summer, autumn, winter, five seconds each", NOTE + PICKED)


def late(d: dict, out: Path) -> None:
    """The places that got a recipe of their own on 29 December, each after the one it was heard as before."""
    rows = []
    for b, hour in ((b, h) for b in ("temperate_meadow", "olive_terraces", "laurel_forest", "cactus_scrub") for h in (9.0, 0.5)):
        x = m._place_facts(d, b, {"hour": hour, "season": "summer"})
        y, say = _piece(d, b, {n: x[n] for n in ("hour", "wind", "temp", "woods")}, "late", 7.0, 45.0)
        rows.append({"x": _edge(y, 0.25), "say": f"{b.replace('_', ' ')} {'day' if hour > 5 else 'night'}, {say}", "gap": 0.3})
    for q in ("under:cave", "under:geode", "under:ziggurat", "under:blight"):
        y, say = _piece(d, q, {"hour": 12.0}, "d", 9.0, 60.0)
        rows.append({"x": _edge(y), "say": f"{q[6:]}, {say}", "gap": 0.4})
    k.sheet(rows, out / "10_late_places", "Six places that had no sound of their own: first the meadow and the cave they sounded like, for comparison", NOTE + PICKED)


def main() -> int:
    out = Path(sys.argv[1])
    d = m.load()
    for name in sys.argv[2:] or ["weather", "biomes", "dungeons", "day", "year", "late"]:
        {"weather": weather, "biomes": biomes, "dungeons": dungeons, "day": day, "year": year, "late": late}[name](d, out)
        print(name, flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
