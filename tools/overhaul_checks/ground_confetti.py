#!/usr/bin/env python3
"""Ground confetti check (overhaul gate: "0 single-voxel islands in the terrain and ground-cover layer").

Reads voxel dumps written on the PC by game/tests/overhaul_checks/terrain_dump_probe.gd (one file per
world: the preset hamlet, the region, the valley, and the overhaul's new overworld) and measures:
  - single islands:  a solid voxel above the terrain surface with no solid voxel among its 26 neighbours,
                     whose base is within near_ground_vox of the ground (a lone 1/16 m cube on the ground)
  - tiny clusters:   26-connected above-surface clusters of 2..tiny_cluster_max_voxels voxels near the ground
                     (pebble/flower/tuft specks). Reported per 100 m2, worst 128 m tile gated
  - terrain bumps:   terrain columns standing 1+ voxel above all four neighbours, or sunk 1+ below them
                     (single-column noise in the ground itself)
  - fine-step share: of all neighbouring terrain columns that differ in height, the share that differ by
                     less than macro_step_vox (0.25 m). Report-only: the brief wants deliberate 0.25-0.5 m
                     terraces, so this should fall as the new terrain lands
Architecture, trees and props are large connected components, so they are never counted. Clusters high in
the air (loose leaves, sparks) are reported separately and not gated.

Dump format (".rvxd", optionally gzip-compressed): one UTF-8 JSON header line, then the terrain height
per column as little-endian int32 (index x + nx*z, the top solid terrain voxel), then the volume bytes
(index x + nx*(z + nz*y), 0 = air) exactly as VoxelVolume.get_data() returns them. Header keys: format
"rvxd/1", target, nx, ny, nz, voxel_m, groups {palette group: [ids]}, optional terrain_kind.
A header-only file with terrain_kind "heightfield" records a world that has no voxel terrain yet.

Usage:  python3 tools/overhaul_checks/ground_confetti.py DUMP [DUMP ...] [--json out.json]
"""
from __future__ import annotations

import argparse
import gzip
import json
import os
import sys
import zlib
from collections import Counter, deque

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import overhaul_common as oc  # noqa: E402

CHECK = "ground_confetti"
NEAR_GROUND_VOX = 8      # a cluster whose lowest voxel is within 0.5 m of the terrain counts as "on the ground"
TILE_M = 128.0


# ------------------------------------------------------------------------------------------- I/O
def _decompress(raw: bytes) -> bytes:
    if raw[:2] == b"\x1f\x8b":
        return gzip.decompress(raw)
    if raw[:4] == b"GCPF":
        raise ValueError("file was written with FileAccess.open_compressed (Godot container); "
                         "write it with PackedByteArray.compress(FileAccess.COMPRESSION_GZIP) instead")
    if raw[:1] == b"{":
        return raw
    return zlib.decompress(raw, 47)


def write_dump(path: str, header: dict, ground: np.ndarray | None, vol: np.ndarray | None, compress: bool = True) -> None:
    """Writes a dump (used by the tests; the probe writes the same layout from GDScript).
    `vol` is indexed [y, z, x]; `ground` [z, x]."""
    h = dict(header)
    h.setdefault("format", "rvxd/1")
    body = (json.dumps(h) + "\n").encode()
    if ground is not None and vol is not None:
        body += ground.astype("<i4").tobytes() + vol.astype(np.uint8).tobytes()
    with open(path, "wb") as f:
        f.write(gzip.compress(body) if compress else body)


def read_dump(path: str) -> tuple[dict, np.ndarray | None, np.ndarray | None]:
    with open(path, "rb") as f:
        data = _decompress(f.read())
    nl = data.index(b"\n")
    header = json.loads(data[:nl].decode("utf-8"))
    if header.get("format") != "rvxd/1":
        raise ValueError(f"{path}: unknown format {header.get('format')!r}")
    nx, ny, nz = int(header.get("nx", 0)), int(header.get("ny", 0)), int(header.get("nz", 0))
    rest = memoryview(data)[nl + 1:]
    if header.get("terrain_kind", "voxel") != "voxel" or not len(rest):
        return header, None, None
    gl = nx * nz * 4
    if len(rest) != gl + nx * ny * nz:
        raise ValueError(f"{path}: expected {gl + nx * ny * nz} payload bytes for {nx}x{ny}x{nz}, got {len(rest)}")
    ground = np.frombuffer(rest[:gl], dtype="<i4").reshape(nz, nx)
    vol = np.frombuffer(rest[gl:], dtype=np.uint8).reshape(ny, nz, nx)
    return header, ground, vol


# ------------------------------------------------------------------------------------------- analysis
def _neighbour_count(mask: np.ndarray) -> np.ndarray:
    """26-neighbour solid count for every cell of a [y, z, x] boolean mask (uint8 result)."""
    p = np.pad(mask.astype(np.uint8), 1)
    out = np.zeros(mask.shape, dtype=np.uint8)
    Y, Z, X = mask.shape
    for dy in (-1, 0, 1):
        for dz in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dy == dz == dx == 0:
                    continue
                out += p[1 + dy:1 + dy + Y, 1 + dz:1 + dz + Z, 1 + dx:1 + dx + X]
    return out


def _small_component(mask: np.ndarray, start: tuple[int, int, int], cap: int) -> list[tuple[int, int, int]] | None:
    """The 26-connected component holding `start`, or None as soon as it grows past `cap` voxels."""
    Y, Z, X = mask.shape
    seen = {start}
    q = deque([start])
    while q:
        y, z, x = q.popleft()
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    n = (y + dy, z + dz, x + dx)
                    if n in seen or not (0 <= n[0] < Y and 0 <= n[1] < Z and 0 <= n[2] < X):
                        continue
                    if mask[n]:
                        seen.add(n)
                        if len(seen) > cap:
                            return None
                        q.append(n)
    return sorted(seen)


def analyse(header: dict, ground: np.ndarray, vol: np.ndarray, cfg: dict) -> dict:
    gc = cfg["ground_confetti"]
    cap = int(gc["tiny_cluster_max_voxels"])
    macro = int(gc["macro_step_vox"])
    vm = float(header.get("voxel_m", 1.0 / 16.0))
    ny, nz, nx = vol.shape
    ys = np.arange(ny, dtype=np.int32)[:, None, None]
    mask = (vol != 0) & (ys > ground[None, :, :])
    # Crop to the occupied y range to keep the neighbour pass cheap.
    occ = np.nonzero(mask.any(axis=(1, 2)))[0]
    id_group = {}
    for g, ids in (header.get("groups") or {}).items():
        for i in ids:
            id_group.setdefault(int(i), g)
    singles = []
    clusters = []
    airborne = 0
    if occ.size:
        y0, y1 = int(occ[0]), int(occ[-1]) + 1
        sub = mask[y0:y1]
        nb = _neighbour_count(sub)
        cand = np.argwhere(sub & (nb <= cap - 1))
        done: set[tuple[int, int, int]] = set()
        for c in cand:
            key = (int(c[0]), int(c[1]), int(c[2]))
            if key in done:
                continue
            comp = _small_component(sub, key, cap)
            if comp is None:
                done.add(key)
                continue
            done.update(comp)
            base = min(comp, key=lambda v: v[0])
            gy = int(ground[base[1], base[2]])
            lift = base[0] + y0 - gy
            groups = Counter(id_group.get(int(vol[v[0] + y0, v[1], v[2]]), "?") for v in comp)
            rec = {"x": base[2], "y": base[0] + y0, "z": base[1], "size": len(comp), "groups": dict(groups)}
            if lift > NEAR_GROUND_VOX:
                airborne += 1
                continue
            (singles if len(comp) == 1 else clusters).append(rec)
    # Terrain bumps and step sizes.
    g = ground.astype(np.int64)
    pad = np.pad(g, 1, mode="edge")
    nbrs = np.stack([pad[:-2, 1:-1], pad[2:, 1:-1], pad[1:-1, :-2], pad[1:-1, 2:]])
    spikes = (g - nbrs.max(axis=0)) >= 1
    pits = (nbrs.min(axis=0) - g) >= 1
    inner = np.zeros_like(spikes)
    inner[1:-1, 1:-1] = True       # edge columns compare against themselves (mode="edge"); skip them
    bumps = int(((spikes | pits) & inner).sum())
    dz = np.abs(np.diff(g, axis=0)).ravel()
    dx = np.abs(np.diff(g, axis=1)).ravel()
    steps = np.concatenate([dz, dx])
    steps = steps[steps > 0]
    fine_share = float((steps < macro).mean()) if steps.size else 0.0
    area_100 = nx * nz * vm * vm / 100.0
    # Worst tile density for tiny clusters.
    tile_vox = max(1, int(round(TILE_M / vm)))
    tiles = Counter((c["x"] // tile_vox, c["z"] // tile_vox) for c in clusters)
    tile_area_100 = min(tile_vox * vm, nx * vm) * min(tile_vox * vm, nz * vm) / 100.0
    worst_tile = max(tiles.values(), default=0) / tile_area_100 if tile_area_100 else 0.0
    grp = Counter()
    for c in singles + clusters:
        grp.update(c["groups"])
    return {
        "target": header.get("target", "?"), "size_vox": [nx, ny, nz], "area_m2": round(area_100 * 100.0, 1),
        "single_islands": len(singles), "tiny_clusters": len(clusters),
        "tiny_clusters_per_100m2": round(len(clusters) / area_100, 3) if area_100 else 0.0,
        "worst_tile_tiny_per_100m2": round(worst_tile, 3), "airborne_specks": airborne,
        "terrain_bumps": bumps, "fine_step_share": round(fine_share, 3),
        "top_groups": grp.most_common(8),
        "examples": [f"({c['x']},{c['y']},{c['z']}) {c['size']} vox {','.join(c['groups'])}" for c in (singles + clusters)[:8]],
    }


def evaluate(dumps: list[str], cfg: dict) -> oc.CheckResult:
    gc = cfg["ground_confetti"]
    if not dumps:
        return oc.needs_pc(CHECK, "no terrain dumps",
                           "on the PC: godot --headless --path game --script res://tests/overhaul_checks/terrain_dump_probe.gd "
                           "-- out=<dir> (see tools/overhaul_checks/README.md)")
    rows, findings, notes = [], [], []
    for p in dumps:
        header, ground, vol = read_dump(p)
        if ground is None:
            rows.append({"target": header.get("target", os.path.basename(p)),
                         "terrain_kind": header.get("terrain_kind", "?"), "pass": False})
            findings.append(f"{header.get('target')}: terrain is a {header.get('terrain_kind')}, not voxels "
                            f"(the overhaul requires voxel terrain here)")
            continue
        r = analyse(header, ground, vol, cfg)
        bad = []
        if r["single_islands"] > gc["max_single_islands"]:
            bad.append(f"{r['single_islands']} single-voxel islands (limit {gc['max_single_islands']})")
        if r["worst_tile_tiny_per_100m2"] > gc["max_tiny_clusters_per_100m2"]:
            bad.append(f"{r['worst_tile_tiny_per_100m2']} tiny clusters per 100 m2 in the worst 128 m tile "
                       f"(limit {gc['max_tiny_clusters_per_100m2']})")
        if r["terrain_bumps"] > gc["max_terrain_bumps"]:
            bad.append(f"{r['terrain_bumps']} single-column terrain bumps (limit {gc['max_terrain_bumps']})")
        report_only = r["target"] in gc.get("report_only_targets", [])
        r["pass"] = not bad or report_only
        r["report_only"] = report_only
        rows.append(r)
        for b in bad:
            line = f"{r['target']}: {b}; most from groups {', '.join(g for g, _ in r['top_groups'][:4]) or '-'}"
            if report_only:
                notes.append(f"report only (not gated): {line}")
            else:
                findings.append(line)
        notes.append(f"{r['target']}: fine-step share {r['fine_step_share']} (report only), "
                     f"{r['airborne_specks']} airborne specks (not gated)")
    failing = [r for r in rows if not r["pass"]]
    return oc.CheckResult(
        check=CHECK,
        status=oc.FAIL if failing else oc.PASS,
        summary=f"{len(failing)}/{len(rows)} worlds fail; " + "; ".join(
            f"{r['target']}: {r.get('single_islands', '-')} singles, {r.get('tiny_clusters', '-')} tiny, "
            f"{r.get('terrain_bumps', '-')} bumps" if "single_islands" in r else f"{r['target']}: {r['terrain_kind']}"
            for r in rows),
        metrics={"worlds": rows},
        limits={k: gc[k] for k in ("max_single_islands", "tiny_cluster_max_voxels", "max_tiny_clusters_per_100m2",
                                   "max_terrain_bumps", "macro_step_vox")},
        findings=findings,
        source="probe:" + ",".join(os.path.basename(p) for p in dumps),
        notes=notes,
    )


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("dumps", nargs="*")
    ap.add_argument("--config", default=None)
    ap.add_argument("--json", default=None)
    ap.add_argument("--strict", action="store_true")
    a = ap.parse_args(argv)
    r = evaluate(a.dumps, oc.load_config(a.config))
    print(f"{r.check}: {r.status}: {r.summary}")
    for f in r.findings:
        print("  " + f)
    if a.json:
        with open(a.json, "w", encoding="utf-8") as f:
            json.dump(r.to_dict(), f, indent=2)
    return 1 if (a.strict and r.status == oc.FAIL) else 0


if __name__ == "__main__":
    sys.exit(main())
