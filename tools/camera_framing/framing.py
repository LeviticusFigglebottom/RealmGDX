#!/usr/bin/env python3
"""Camera framing calculator for the overhaul's camera spec (docs/COMBAT_CONTROLS_AUDIT_SPEC.md section 2, PR #31).

Works out where the hero lands in the frame for each third-person profile, today's valley camera and
the spec's, checks the spec's own framing claims, and draws side-by-side frames so the numbers can be
judged before anyone changes PlayerController.

    python3 -I -B tools/camera_framing/framing.py check
    python3 -I -B tools/camera_framing/framing.py report --out docs/camera-framing
    python3 -I -B tools/camera_framing/framing.py solve --head-pct 46        # pitch/pivot/distance for a target

Exit 1 only on a structural error in camera_spec.json (F01). A spec claim the numbers don't bear out is a
warning (F02); everything else is information.
"""
from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SPEC = HERE / "camera_spec.json"
NEEDED = ("pivot", "distance", "shoulder", "pitch", "vfov", "hero")


def load(path: Path = SPEC) -> dict:
    return json.loads(path.read_text())


def hero_dims(spec: dict, kind: str) -> dict:
    h = dict(spec["hero"]["scale_1"])
    if kind == "stretched":
        sx, sy = spec["hero"]["valley_stretch"]
        for k in ("head_top", "eye", "neck", "hip"):
            h[k] *= sy
        h["width"] *= sx
        h["head_width"] *= sx
    return h


def profiles(spec: dict) -> dict:
    out = {}
    for group in ("today", "spec"):
        for name, p in spec[group].items():
            out[name] = dict(p, group=group)
    return out


def hfov(vfov: float, aspect: float) -> float:
    return math.degrees(2 * math.atan(math.tan(math.radians(vfov) / 2) * aspect))


def camera_pos(p: dict) -> tuple[float, float]:
    """(height above feet, horizontal distance behind the hero) of the camera."""
    return p["pivot"] - p["distance"] * math.sin(p["pitch"]), p["distance"] * math.cos(p["pitch"])


def screen_y(p: dict, y: float, depth: float | None = None) -> float:
    """Percent up from the bottom of the frame for a point at height y on the hero's plane."""
    ch, back = camera_pos(p)
    d = back if depth is None else depth
    ang = math.atan2(y - ch, d) - p["pitch"] - p.get("tilt", 0.0)
    return 100 * (0.5 + math.tan(ang) / (2 * math.tan(math.radians(p["vfov"]) / 2)))


def screen_x(p: dict, x: float, aspect: float = 16 / 9) -> float:
    """Percent from the left for a point x metres right of the hero's centre line (shoulder moves the camera right)."""
    ch, back = camera_pos(p)
    tx = math.tan(math.radians(hfov(p["vfov"], aspect)) / 2)
    return 100 * (0.5 + ((x - p["shoulder"]) / back) / (2 * tx))


def frame(p: dict, spec: dict) -> dict:
    h = hero_dims(spec, p["hero"])
    ch, back = camera_pos(p)
    feet, head, eye = screen_y(p, 0.0), screen_y(p, h["head_top"]), screen_y(p, h["eye"])
    near = dict(p, distance=p["distance"] + 0.2)
    span_far = screen_y(near, h["head_top"]) - screen_y(near, 0.0)
    ang_h = -p["pitch"] - p.get("tilt", 0.0)
    horizon = 100 * (0.5 + math.tan(ang_h) / (2 * math.tan(math.radians(p["vfov"]) / 2)))
    return {
        "cam_height": ch, "cam_back": back, "cam_above_head": ch - h["head_top"],
        "feet_pct": feet, "head_pct": head, "eye_pct": eye, "span_pct": head - feet,
        "span_change_per_0_2m": (head - feet) - span_far,
        "crosshair_above_head": 50 > head, "crosshair_on": crosshair_on(feet, eye, head, h, p),
        "horizon_pct": horizon,
        "hero_x_pct": screen_x(p, 0.0), "hfov_16_9": hfov(p["vfov"], 16 / 9),
        "hfov": {a: hfov(p["vfov"], r) for a, r in spec["aspects"].items()},
        "hero": h,
    }


def crosshair_on(feet, eye, head, h, p) -> str:
    if 50 > head:
        return "above the head"
    if 50 < feet:
        return "below the feet"
    # height on the hero at screen centre: invert by bisection
    lo, hi = 0.0, h["head_top"]
    for _ in range(40):
        mid = (lo + hi) / 2
        if screen_y(p, mid) < 50:
            lo = mid
        else:
            hi = mid
    y = lo
    part = "head" if y >= h["neck"] else ("torso" if y >= h["hip"] else "legs")
    return f"the hero's {part}, {y:.2f} m up"


def ceiling_pitch(pivot: float, distance: float, ceiling: float, margin: float = 0.25) -> float | None:
    """Most negative pitch (looking down, camera rising) before the camera reaches ceiling - margin."""
    room = ceiling - margin - pivot
    if room <= 0:
        return None
    s = room / distance
    return -math.asin(s) if s < 1 else -math.pi / 2


def solve(spec: dict, base: str, head_pct: float) -> dict:
    p = dict(profiles(spec)[base])
    h = hero_dims(spec, p["hero"])
    out = {}
    def bis(key, lo, hi):
        f = lambda v: screen_y(dict(p, **{key: v}), h["head_top"]) - head_pct
        a, b = lo, hi
        if f(a) * f(b) > 0:
            return None
        for _ in range(60):
            m = (a + b) / 2
            if f(a) * f(m) <= 0:
                b = m
            else:
                a = m
        return (a + b) / 2
    out["tilt"] = bis("tilt", 0.0, 0.5)
    out["pivot"] = bis("pivot", 0.8, 2.4)
    out["distance"] = bis("distance", 1.0, 8.0)
    out["pitch"] = bis("pitch", -1.0, 0.3)
    return out


def structural(spec: dict) -> list[str]:
    errs = []
    for k in ("hero", "aspects", "today", "spec", "first_person", "limits", "openings", "claims"):
        if k not in spec:
            errs.append(f"missing top-level `{k}`")
    if errs:
        return errs
    for name, p in profiles(spec).items():
        for k in NEEDED:
            if k not in p:
                errs.append(f"profile {name} lacks `{k}`")
        if p.get("hero") not in ("scale_1", "stretched"):
            errs.append(f"profile {name} hero must be scale_1 or stretched")
        if not 10 <= p.get("vfov", 0) <= 120:
            errs.append(f"profile {name} vfov {p.get('vfov')} out of 10-120")
        lim = spec["limits"]
        if not lim["pitch_min"] <= p.get("pitch", 0) <= lim["pitch_max"] and p.get("group") == "spec":
            errs.append(f"profile {name} pitch outside the spec limits")
    names = profiles(spec)
    for c in spec["claims"]:
        if c.get("profile") not in names:
            errs.append(f"claim {c.get('id')} names unknown profile {c.get('profile')}")
    return errs


def findings(spec: dict) -> list[tuple[str, str]]:
    out: list[tuple[str, str]] = []
    pf = profiles(spec)
    frames = {n: frame(p, spec) for n, p in pf.items()}
    for c in spec["claims"]:
        got = frames[c["profile"]][c["value"]]
        if isinstance(c["claimed"], bool):
            ok = got == c["claimed"]
            shown = "yes" if got else f"no, it sits on {frames[c['profile']]['crosshair_on']}"
        else:
            ok = abs(got - c["claimed"]) <= c["tol"]
            shown = f"{got:.2f}"
        code = "INFO   " if ok else "WARNING"
        out.append((code, f"{'' if ok else 'F02 '}{c['id']} ({c['where']}): claimed {c['claimed']}, computed {shown}"))
    lim, fp = spec["limits"], spec["first_person"]
    ex = pf["explore"]
    for ceil in spec["ceiling_sweep"]:
        cp = ceiling_pitch(ex["pivot"], lim["interior_distance_cap"], ceil)
        if cp is None:
            out.append(("INFO   ", f"ceiling {ceil} m: no room above the pivot; the camera lives pulled in"))
        elif cp > lim["pitch_min"]:
            out.append(("INFO   ", f"ceiling {ceil} m: at the 2.4 m interior cap the boom meets the ceiling below pitch {cp:.2f} rad "
                                   f"({math.degrees(cp):.0f} deg); the spec lets pitch go to {lim['pitch_min']} indoors, so looking down pulls the boom in"))
    for name, o in spec["openings"].items():
        clear = o["width"] - 2 * lim["probe_radius"]
        out.append(("INFO   ", f"{name}: {o['width']} m wide leaves {clear:.2f} m beside the 0.40 m probe"))
    for a, r in spec["aspects"].items():
        out.append(("INFO   ", f"first person {fp['vfov_default']} deg vertical is {hfov(fp['vfov_default'], r):.0f} deg across at {a}; "
                               f"aim zoom gives {hfov(fp['vfov_default'] + fp['aim_zoom_deg'], r):.0f}"))
    return out


# ---------------------------------------------------------------- drawing
def draw_frames(spec: dict, out: Path, names=("valley", "explore", "locked", "aim", "tight", "explore_max_zoom")) -> Path:
    from PIL import Image, ImageDraw
    W, H, pad, lab = 480, 270, 16, 26
    cols = 3
    rows = math.ceil(len(names) / cols)
    img = Image.new("RGB", (cols * (W + pad) + pad, rows * (H + pad + lab) + pad), (24, 22, 28))
    d = ImageDraw.Draw(img)
    pf = profiles(spec)
    for i, n in enumerate(names):
        p = pf[n]
        f = frame(p, spec)
        h = f["hero"]
        ox = pad + (i % cols) * (W + pad)
        oy = pad + (i // cols) * (H + pad + lab) + lab
        d.text((ox, oy - lab + 6), f"{n}: pivot {p['pivot']} dist {p['distance']} fov {p['vfov']}", fill=(230, 220, 200))
        hy = oy + H * (1 - min(max(f["horizon_pct"], 0), 100) / 100)
        d.rectangle([ox, oy, ox + W, oy + H], fill=(70, 86, 110))
        d.rectangle([ox, hy, ox + W, oy + H], fill=(74, 92, 58))
        def X(x): return ox + W * screen_x(p, x) / 100
        def Y(y): return oy + H * (1 - screen_y(p, y) / 100)
        w2, hw2 = h["width"] / 2, h["head_width"] / 2
        d.rectangle([X(-w2), Y(h["neck"]), X(w2), Y(0)], fill=(150, 72, 52))
        d.rectangle([X(-hw2), Y(h["head_top"]), X(hw2), Y(h["neck"])], fill=(214, 170, 130))
        cx, cy = ox + W / 2, oy + H / 2
        d.line([cx - 8, cy, cx + 8, cy], fill=(255, 255, 255), width=2)
        d.line([cx, cy - 8, cx, cy + 8], fill=(255, 255, 255), width=2)
        d.rectangle([ox, oy, ox + W, oy + H], outline=(200, 170, 90) if p["group"] == "spec" else (170, 80, 80), width=2)
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    return out


def draw_side(spec: dict, out: Path, names=("valley", "explore", "locked", "aim", "tight")) -> Path:
    from PIL import Image, ImageDraw
    W, H, m = 960, 360, 60
    s = 70  # px per metre
    img = Image.new("RGB", (W, H), (24, 22, 28))
    d = ImageDraw.Draw(img)
    gx, gy = W - 220, H - 50
    d.line([20, gy, W - 20, gy], fill=(110, 120, 90), width=2)
    colours = [(200, 90, 90), (220, 190, 110), (120, 190, 220), (170, 220, 140), (210, 140, 220)]
    pf = profiles(spec)
    for k, n in enumerate(names):
        p = pf[n]
        f = frame(p, spec)
        h = f["hero"]
        c = colours[k % len(colours)]
        cx, cyy = gx - f["cam_back"] * s, gy - f["cam_height"] * s
        px, py = gx, gy - p["pivot"] * s
        d.line([cx, cyy, px, py], fill=c, width=2)
        half = math.radians(p["vfov"]) / 2
        for sgn in (-1, 1):
            a = p["pitch"] + sgn * half
            d.line([cx, cyy, cx + 6 * s * math.cos(a), cyy - 6 * s * math.sin(a)], fill=tuple(v // 2 for v in c))
        d.ellipse([cx - 5, cyy - 5, cx + 5, cyy + 5], fill=c)
        d.text((cx - 40, cyy - 18 - 12 * (k % 2)), n, fill=c)
    h = hero_dims(spec, "scale_1")
    d.rectangle([gx - 14, gy - h["head_top"] * s, gx + 14, gy], outline=(230, 220, 200), width=2)
    hs = hero_dims(spec, "stretched")
    d.rectangle([gx - 18, gy - hs["head_top"] * s, gx + 18, gy], outline=(170, 80, 80))
    d.text((gx + 24, gy - hs["head_top"] * s), "stretched valley hero (today)", fill=(170, 80, 80))
    d.text((gx + 24, gy - h["head_top"] * s), "scale 1.0 hero (spec)", fill=(230, 220, 200))
    d.text((20, 12), "Side view, 1 m = 70 px. Lines: boom from camera to pivot, and the top and bottom of the view.", fill=(230, 220, 200))
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    return out


def report_md(spec: dict) -> str:
    pf = profiles(spec)
    L = ["# Camera framing", "",
         "Generated by `tools/camera_framing/framing.py report`. Do not edit by hand.", "",
         "Where the hero lands in the frame for today's camera and each profile in the camera spec "
         "(`docs/COMBAT_CONTROLS_AUDIT_SPEC.md` section 2). Percentages count up from the bottom of a 16:9 frame; "
         "the hero stands at the pivot. `frames.png` draws each frame, `side.png` the camera positions.", "",
         "| Profile | Camera height | Behind | Feet | Head top | Span | Crosshair on | Hero across | Across at 16:9 |",
         "|---|---|---|---|---|---|---|---|---|"]
    for n, p in pf.items():
        f = frame(p, spec)
        L.append(f"| {n}{' (today)' if p['group'] == 'today' else ''} | {f['cam_height']:.2f} m | {f['cam_back']:.2f} m | "
                 f"{f['feet_pct']:.0f}% | {f['head_pct']:.0f}% | {f['span_pct']:.0f}% | {f['crosshair_on']} | "
                 f"{f['hero_x_pct']:.0f}% | {f['hfov_16_9']:.0f} deg |")
    L += ["", "## Checks against the spec's own claims", ""]
    L += [f"- {'**' if c.startswith('WARN') else ''}{m}{'**' if c.startswith('WARN') else ''}" for c, m in findings(spec)]
    s = solve(spec, "explore", 46)
    L += ["", "## To lift the crosshair clear of the head", "",
          "With no shoulder offset the screen centre is always the pivot, so in every centred profile the crosshair "
          "(shown in both views, spec 5.1) sits on the back of the hero's head. Pitch and distance can't move it off. "
          "Each line changes one number from the Explore profile so the head top lands at 46%, just under the centre:", ""]
    units = {"tilt": " rad (camera tilted up from the boom, a look-above offset)", "pivot": " m", "distance": " m", "pitch": " rad"}
    for k, v in s.items():
        L.append(f"- {k}: " + ("no value does it" if v is None else f"{v:.3f}{units[k]}"))
    L.append("")
    L.append("The other ways are to hide the crosshair in third person until Aim (whose shoulder offset puts the hero at 30% "
             "across), or to accept it as Souls-style framing. That's a decision for the Camera and combat track.")
    L.append("")
    return "\n".join(L)


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--spec", type=Path, default=SPEC)
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("check")
    r = sub.add_parser("report"); r.add_argument("--out", type=Path)
    sv = sub.add_parser("solve"); sv.add_argument("--head-pct", type=float, default=46); sv.add_argument("--profile", default="explore")
    args = ap.parse_args(argv)
    spec = load(args.spec)
    errs = structural(spec)
    for e in errs:
        print(f"ERROR   F01 {e}")
    if errs:
        return 1
    if args.cmd == "solve":
        for k, v in solve(spec, args.profile, args.head_pct).items():
            print(f"{k}: {'none in range' if v is None else round(v, 3)}")
        return 0
    if args.cmd == "report":
        md = report_md(spec)
        if args.out:
            args.out.mkdir(parents=True, exist_ok=True)
            (args.out / "FRAMING.md").write_text(md)
            draw_frames(spec, args.out / "frames.png")
            draw_side(spec, args.out / "side.png")
        else:
            print(md)
        return 0
    fs = findings(spec)
    for c, m in fs:
        print(f"{c} {m}")
    w = sum(1 for c, _ in fs if c.startswith("WARN"))
    print(f"0 errors, {w} warnings, {len(fs) - w} info")
    return 0


if __name__ == "__main__":
    sys.exit(main())
