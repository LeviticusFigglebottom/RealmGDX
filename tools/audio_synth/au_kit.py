"""What every maker of sound in lane AU shares: loudness, loops without a seam, writing the file, the listening sheet.

    import au_kit as k
    x = k.loop(render, seconds)            a loop whose end runs into its beginning
    k.level(x, lufs=-30.0, peak_db=-3.0)   to a loudness, never above a peak
    k.write(x, "game/audio/amb/x.ogg")     Ogg Vorbis: gapless, as an MP3 loop is not (the encoder pads it)
    k.sheet(rows, "docs/cloud/au/sheets/places", title)   the lead's two minutes: .ogg, .md with seconds and numbers

Randomness comes only from rng(name): the same name gives the same samples. Nobody here can hear: numbers are
measured, and no number says that a sound is good.
"""
from __future__ import annotations

import json
import math
import subprocess
from pathlib import Path
from typing import Callable

import numpy as np
from scipy import signal

import generate_sfx_pack as g

SR = g.SR
rng = g.make_rng


def db(x: float) -> float:
    return 20.0 * math.log10(max(1e-9, x))


def stereo(x: np.ndarray) -> np.ndarray:
    return x if x.ndim == 2 else np.column_stack((x, x)) * math.sqrt(0.5)


def lufs(x: np.ndarray) -> float:
    """Integrated loudness, BS.1770-4 with both gates (48 kHz weighting re-derived for 44.1 kHz)."""
    y = stereo(np.asarray(x, dtype=np.float64))
    y = signal.lfilter([1.5308412300503478, -2.6509799951547297, 1.169079079921587], [1.0, -1.6636551132560204, 0.7125954280732254], y, axis=0)
    y = signal.lfilter([1.0, -2.0, 1.0], [1.0, -1.9891696736297957, 0.9891990357870394], y, axis=0)
    n, hop = int(0.4 * SR), int(0.1 * SR)
    if y.shape[0] < n:
        return -0.691 + 10 * math.log10(max(1e-12, float(np.sum(np.mean(y ** 2, axis=0)))))
    c = np.vstack((np.zeros((1, 2)), np.cumsum(y ** 2, axis=0)))
    at = np.arange(0, y.shape[0] - n + 1, hop)
    p = np.sum((c[at + n] - c[at]) / n, axis=1)
    loud = -0.691 + 10 * np.log10(np.maximum(p, 1e-12))
    keep = loud > -70.0
    if not keep.any():
        return -70.0
    rel = -0.691 + 10 * math.log10(float(np.mean(p[keep]))) - 10.0
    keep &= loud > rel
    return -0.691 + 10 * math.log10(float(np.mean(p[keep])))


def peak_db(x: np.ndarray) -> float:
    """True peak: four times oversampled."""
    y = stereo(np.asarray(x, dtype=np.float64))
    return db(float(np.max(np.abs(signal.resample_poly(y, 4, 1, axis=0)))))


def level(x: np.ndarray, lufs_to: float, peak_to: float = -3.0) -> np.ndarray:
    """To a loudness; if a peak then stands above `peak_to`, the peaks are rounded off softly, not the whole turned down."""
    y = stereo(np.asarray(x, dtype=np.float64))
    y = y - np.mean(y, axis=0)
    for _ in range(4):
        y = y * 10 ** ((lufs_to - lufs(y)) / 20.0)
        top = 10 ** (peak_to / 20.0)
        knee = 0.6 * top
        a = np.abs(y)
        over = a > knee
        if not over.any():
            break
        y = np.where(over, np.sign(y) * (knee + (top - knee) * np.tanh((a - knee) / (top - knee))), y)
    return y


def loop(render: Callable[[int], np.ndarray], seconds: float, over: float = 2.0) -> np.ndarray:
    """`render(n)` makes n samples; the last `over` seconds are laid over the first, at equal power."""
    n, o = int(round(seconds * SR)), int(round(over * SR))
    y = stereo(render(n + o))
    u = np.linspace(0.0, 0.5 * math.pi, o)[:, None]
    out = y[:n].copy()
    out[:o] = y[:o] * np.sin(u) + y[n:n + o] * np.cos(u)
    return out


def seam(x: np.ndarray) -> dict:
    """Is the loop's joint heard? The step over the joint against the usual step, and the loudness of the half
    seconds on both sides against each other. A step above 6 or a jump above 3 dB is a fault (loop_ok)."""
    y = stereo(x)
    usual = float(np.percentile(np.abs(np.diff(y, axis=0)), 99.0)) + 1e-9
    h = SR // 2
    a, b = float(np.sqrt(np.mean(y[-h:] ** 2))), float(np.sqrt(np.mean(y[:h] ** 2)))
    return {"step": float(np.max(np.abs(y[0] - y[-1]))) / usual, "jump_db": abs(db(a) - db(b))}


def loop_ok(x: np.ndarray, step: float = 6.0, jump_db: float = 3.0) -> bool:
    s = seam(x)
    return s["step"] <= step and s["jump_db"] <= jump_db


def repeat_strength(x: np.ndarray, lo_s: float = 0.5) -> float:
    """0..1: how strongly the loudness contour repeats inside the loop (a short pattern a listener would notice)."""
    m = np.mean(stereo(x) ** 2, axis=1)
    n = m.size // 441
    e = np.log(np.mean(m[: n * 441].reshape(n, 441), axis=1) + 1e-9)
    e -= e.mean()
    ac = np.fft.irfft(np.abs(np.fft.rfft(e, 2 * n)) ** 2)[:n] / np.arange(n, 0, -1)
    a, b = int(lo_s * 100), int(n * 0.6)
    return float(np.max(ac[a:b]) / max(ac[0], 1e-12)) if b > a else 0.0


def bands(x: np.ndarray) -> dict:
    """Share of the energy, in dB below the whole, in six bands, and the spectral centre."""
    f, p = signal.welch(np.mean(stereo(x), axis=1), SR, nperseg=min(8192, x.shape[0]))
    tot = float(np.sum(p)) + 1e-20
    names = [("<120", 0, 120), ("120-400", 120, 400), ("400-1k5", 400, 1500), ("1k5-4k", 1500, 4000), ("4k-9k", 4000, 9000), (">9k", 9000, SR)]
    out = {n: round(10 * math.log10(float(np.sum(p[(f >= a) & (f < b)])) / tot + 1e-9), 1) for n, a, b in names}
    out["centre_hz"] = round(float(np.sum(f * p)) / tot)
    return out


def measure(x: np.ndarray, is_loop: bool = False) -> dict:
    out = {"s": round(x.shape[0] / SR, 2), "lufs": round(lufs(x), 1), "peak_db": round(peak_db(x), 1), "bands": bands(x)}
    if is_loop:
        out |= {k_: round(v, 2) for k_, v in seam(x).items()} | {"repeat": round(repeat_strength(x), 2)}
    return out


def write(x: np.ndarray, path: str | Path, quality: float = 3.0, mono: bool = False) -> int:
    """Ogg Vorbis (or .wav). Returns the bytes. `mono` for what is placed in the world: half the memory."""
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    y = np.mean(stereo(x), axis=1)[:, None] * math.sqrt(2.0) if mono else stereo(x)
    if float(np.max(np.abs(y))) >= 1.0:
        raise ValueError(f"{path.name}: clips ({peak_db(y):.1f} dB)")
    pcm = np.round(y * 32767.0).astype("<i2").tobytes()
    enc = ["-c:a", "pcm_s16le"] if path.suffix == ".wav" else ["-c:a", "libvorbis", "-q:a", str(quality), "-serial_offset", "7"]
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", str(y.shape[1]), "-i", "-", "-map_metadata", "-1",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", *enc, str(path)], input=pcm, check=True)
    return path.stat().st_size


def read(path: str | Path) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(path), "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)


def picture(x: np.ndarray, path: str | Path, marks: list[tuple[float, str]] = ()) -> None:
    """The spectrogram with its seconds, for the sheet."""
    from PIL import Image, ImageDraw
    mono_ = np.mean(stereo(x), axis=1)
    hop = max(256, mono_.size // 1500)
    f, _, s = signal.spectrogram(mono_, SR, nperseg=2048, noverlap=2048 - min(hop, 2048), window="hann")
    edges = np.geomspace(40, 16000, 241)
    rows = np.stack([s[max(1, np.searchsorted(f, a)): max(2, np.searchsorted(f, a) + 1, np.searchsorted(f, b))].mean(axis=0) for a, b in zip(edges, edges[1:])])
    d = 10 * np.log10(rows + 1e-14)
    v = np.clip((d - d.max() + 70) / 70, 0, 1)
    rgb = np.stack([v ** 0.8 * 255, v ** 1.6 * 225, v ** 3 * 160 + v * 60], -1).clip(0, 255).astype(np.uint8)
    im = Image.new("RGB", (1500, 300), (12, 12, 14))
    im.paste(Image.fromarray(rgb[::-1]).resize((1500, 260), Image.BILINEAR), (0, 0))
    dr = ImageDraw.Draw(im)
    dur = mono_.size / SR
    for t, name in marks:
        px = int(1500 * t / dur)
        dr.line([(px, 0), (px, 264)], fill=(90, 200, 255))
        dr.text((px + 2, 264 + 11 * (int(t) % 3)), name[:26], fill=(230, 230, 230))
    im.save(path)


def sheet(rows: list[dict], out: str | Path, title: str, note: str = "") -> dict:
    """The listening sheet. A row: {"x": samples, "say": what is to be heard, "at": second (else after the last), "gap": s}.
    Writes <out>.ogg, <out>.png and <out>.md: at which second, what, and its numbers."""
    out = Path(out)
    out.parent.mkdir(parents=True, exist_ok=True)
    t, places = 0.5, []
    for r in rows:
        at = float(r.get("at", t))
        places.append((at, r))
        t = max(t, at + stereo(r["x"]).shape[0] / SR + float(r.get("gap", 0.6)))
    mix = np.zeros((int((t + 0.5) * SR), 2))
    for at, r in places:
        g.add_stereo(mix, stereo(r["x"]), at, float(r.get("gain", 1.0)))
    top = float(np.max(np.abs(mix)))
    turned = min(1.0, 10 ** (-1.0 / 20) / max(top, 1e-9))
    mix *= turned
    write(mix, out.with_suffix(".ogg"), 4.0)
    picture(mix, out.with_suffix(".png"), [(at, r["say"].split(",")[0]) for at, r in places])
    L = [f"# {title}", "", note, "", f"File `{out.name}.ogg`, {mix.shape[0] / SR:.0f} s, whole {lufs(mix):.1f} LUFS, true peak {peak_db(mix):.1f} dB"
         + (f" (turned down {db(turned):.1f} dB for the sheet)" if turned < 0.999 else "") + ". Measured, not heard.", "",
         "| Second | What is to be heard | LUFS | Peak dB | Centre Hz |", "| --- | --- | --- | --- | --- |"]
    for at, r in places:
        m = measure(stereo(r["x"]))
        L.append(f"| {int(at // 60)}:{at % 60:04.1f} | {r['say']} | {m['lufs']} | {m['peak_db']} | {m['bands']['centre_hz']} |")
    out.with_suffix(".md").write_text("\n".join(L) + "\n", encoding="utf-8")
    return {"seconds": mix.shape[0] / SR, "lufs": lufs(mix), "peak_db": peak_db(mix)}


def manifest(path: str | Path, doc: str, rows: list[dict]) -> None:
    """The cues beside sounds.json: name, kind, seconds, prompt (what it is), category, covers, ext, generator."""
    Path(path).write_text(json.dumps({"_doc": doc, "sounds": rows}, indent=1, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
