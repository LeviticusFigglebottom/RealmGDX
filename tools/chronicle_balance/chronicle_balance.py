#!/usr/bin/env python3
"""Headless 100-year (all 6 presets) + 500-year long-horizon Chronicle economy & balance simulator.

Runs `chronicle_cli --summary --prices all --caravans` across all 6 presets at 100 years
and across multi-century checkpoints (10, 50, 100, 200, 300, 400, 500 years) on a long-horizon
soak, checking hard stability invariants and surfacing real economic/political balance metrics:
  - Zero NaN / Inf / negative prices or zero-population collapses
  - Price ratio bounds (no runaway > 10x hyperinflation or < 0.05x collapse)
  - Chronic glut/shortage detection per good (e.g. > 70% of settlements pinned at glut or scarce)
  - Active trade network survival (caravans active & in transit)
  - Faction survival & non-monolithic political vitality + bounded event/sim-time growth

Exit code:
  0 on success; 1 if `--strict` fails hard numerical/survival invariants.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import json
import math
import os
import re
import statistics
import subprocess
import sys
from collections import Counter, defaultdict
from typing import Any

DEFAULT_PRESETS = (
    "old_empire",
    "dark_age",
    "frontier_colonies",
    "free_cities",
    "shattered_provinces",
    "daggerfall_classic",
)

HORIZON_YEARS = (10, 50, 100, 200, 300, 400, 500)

GOODS_ORDER = (
    "grain",
    "meat_fish",
    "timber",
    "stone",
    "iron",
    "tools_weapons",
    "cloth",
    "luxury",
)

_RE_PERF = re.compile(
    r"perf:\s+worldgen\s+([\d.]+)\s+ms,\s+sim\s+([\d.]+)\s+ms\s+\((\d+)\s+years\),\s+steps\s+(\d+).*commands\s+(\d+)"
)
_RE_HEADER = re.compile(r"^chronicle_cli\s+(.+)$")
_RE_PRICE = re.compile(
    r"^\s*\[\d+\]\s+(\S+)\s+\([^)]+\)\s+base=([\d.]+)\s+price=([^\s]+)\s+smooth=([^\s]+)\s+"
    r"ratio=([^\s]+)x\s+trend=([^\s]+)\s+(\S+)\s+stock=([^\s]+)\s+demand=([^\s]+)"
)
_RE_CARAVAN_SUM = re.compile(r"caravans summary:\s+(\d+)\s+active\s+\((\d+)\s+in transit\)")
_RE_SUMMARY = re.compile(
    r"population\s+(\d+),\s+notables\s+(\d+)\s+\(promoted\s+(\d+)\),\s+events\s+(\d+):\s+"
    r"wars\s+(\d+),\s+mutinies\s+(\d+)\s+\(recognised\s+(\d+)\),\s+captures\s+(\d+),\s+battles\s+(\d+),\s+"
    r"realms fallen\s+(\d+),\s+annexations\s+(\d+),\s+successions\s+(\d+),\s+plots revealed\s+(\d+),\s+"
    r"executions\s+(\d+),\s+plagues\s+(\d+),\s+droughts\s+(\d+),\s+famines\s+(\d+),\s+"
    r"fires\s+(\d+)\s+\(great\s+(\d+),\s+rebuilt\s+(\d+),\s+sacks\s+(\d+)\),\s+"
    r"marriages\s+(\d+)\s+\(pacts\s+(\d+)\),\s+caravans lost\s+(\d+)"
)
_RE_REALM = re.compile(
    r"^\s+(.+?)\s+settlements\s+(\d+)\s+pop\s+(\d+)\s+cohesion\s+([\d.-]+)\s+"
    r"legitimacy\s+([\d.-]+)\s+admin\s+([\d.-]+)/([\d.-]+)"
)


def _safe_float(tok: str) -> float:
    try:
        v = float(tok)
        return v
    except Exception:
        return float("nan")


def parse_cli_balance_output(stdout: str, stderr: str = "") -> dict[str, Any]:
    """Parse combined output of `chronicle_cli --quiet --summary --prices all --caravans`."""
    combined = (stdout or "") + "\n" + (stderr or "")
    header: dict[str, Any] = {}
    perf: dict[str, Any] = {}
    summary: dict[str, Any] = {}
    caravans: dict[str, int] = {"active": 0, "in_transit": 0}
    realms: list[dict[str, Any]] = []
    prices_by_good: dict[str, list[dict[str, Any]]] = defaultdict(list)

    for raw in combined.splitlines():
        m = _RE_PERF.search(raw)
        if m:
            perf = {
                "worldgen_ms": float(m.group(1)),
                "sim_ms": float(m.group(2)),
                "years": int(m.group(3)),
                "steps": int(m.group(4)),
                "commands": int(m.group(5)),
            }
            continue
        m = _RE_HEADER.match(raw.strip())
        if m:
            for tok in m.group(1).split():
                if "=" in tok:
                    k, v = tok.split("=", 1)
                    header[k] = int(v) if v.isdigit() else v
            continue
        m = _RE_CARAVAN_SUM.search(raw)
        if m:
            caravans = {"active": int(m.group(1)), "in_transit": int(m.group(2))}
            continue
        m = _RE_SUMMARY.search(raw)
        if m:
            summary = {
                "population": int(m.group(1)),
                "notables": int(m.group(2)),
                "promoted": int(m.group(3)),
                "events": int(m.group(4)),
                "wars": int(m.group(5)),
                "mutinies": int(m.group(6)),
                "mutinies_recognised": int(m.group(7)),
                "captures": int(m.group(8)),
                "battles": int(m.group(9)),
                "realms_fallen": int(m.group(10)),
                "annexations": int(m.group(11)),
                "successions": int(m.group(12)),
                "plots_revealed": int(m.group(13)),
                "executions": int(m.group(14)),
                "plagues": int(m.group(15)),
                "droughts": int(m.group(16)),
                "famines": int(m.group(17)),
                "fires": int(m.group(18)),
                "great_fires": int(m.group(19)),
                "fires_rebuilt": int(m.group(20)),
                "sacks": int(m.group(21)),
                "marriages": int(m.group(22)),
                "pacts": int(m.group(23)),
                "caravans_lost": int(m.group(24)),
            }
            continue
        m = _RE_PRICE.match(raw)
        if m:
            good = m.group(1)
            prices_by_good[good].append({
                "base": _safe_float(m.group(2)),
                "price": _safe_float(m.group(3)),
                "smooth": _safe_float(m.group(4)),
                "ratio": _safe_float(m.group(5)),
                "band": m.group(7),
                "stock": _safe_float(m.group(8)),
                "demand": _safe_float(m.group(9)),
            })
            continue
        m = _RE_REALM.match(raw)
        if m:
            realms.append({
                "name": m.group(1).strip(),
                "settlements": int(m.group(2)),
                "population": int(m.group(3)),
                "cohesion": float(m.group(4)),
                "legitimacy": float(m.group(5)),
                "admin_used": float(m.group(6)),
                "admin_cap": float(m.group(7)),
            })

    return {
        "header": header,
        "perf": perf,
        "summary": summary,
        "caravans": caravans,
        "realms": realms,
        "prices_by_good": dict(prices_by_good),
    }


def evaluate_balance_run(label: str, parsed: dict[str, Any]) -> dict[str, Any]:
    """Evaluate economic/political stability invariants on one parsed Chronicle run."""
    errors: list[str] = []
    warnings: list[str] = []
    summary = parsed.get("summary", {})
    perf = parsed.get("perf", {})
    caravans = parsed.get("caravans", {"active": 0, "in_transit": 0})
    realms = parsed.get("realms", [])
    pbg = parsed.get("prices_by_good", {})

    pop = int(summary.get("population", 0))
    events = int(summary.get("events", 0))
    if pop <= 0:
        errors.append(f"{label}: total population collapsed to {pop}")
    if events <= 0:
        errors.append(f"{label}: 0 Chronicle events recorded")
    if not realms:
        warnings.append(f"{label}: 0 living realms at end of run")

    good_stats: dict[str, dict[str, Any]] = {}
    nan_count = 0
    neg_count = 0
    out_of_band_count = 0

    for g in GOODS_ORDER:
        rows = pbg.get(g, [])
        if not rows:
            continue
        ratios: list[float] = []
        bands: Counter[str] = Counter()
        for r in rows:
            pr, rt, st = r["price"], r["ratio"], r["stock"]
            if not (math.isfinite(pr) and math.isfinite(rt) and math.isfinite(st)):
                nan_count += 1
                continue
            if pr <= 0.0 or rt <= 0.0 or st < 0.0:
                neg_count += 1
                continue
            if rt > 10.0 or rt < 0.05:
                out_of_band_count += 1
            ratios.append(rt)
            bands[r["band"]] += 1
        n = len(ratios)
        glut_pct = round(100.0 * bands["glut"] / n, 1) if n else 0.0
        scarce_pct = round(100.0 * bands["scarce"] / n, 1) if n else 0.0
        good_stats[g] = {
            "samples": n,
            "ratio_min": round(min(ratios), 2) if ratios else 0.0,
            "ratio_median": round(statistics.median(ratios), 2) if ratios else 0.0,
            "ratio_max": round(max(ratios), 2) if ratios else 0.0,
            "glut_pct": glut_pct,
            "scarce_pct": scarce_pct,
        }
        if glut_pct >= 80.0:
            warnings.append(f"{label}: '{g}' chronic glut ({glut_pct:.0f}% of settlements, median {good_stats[g]['ratio_median']}x)")
        elif scarce_pct >= 80.0:
            warnings.append(f"{label}: '{g}' chronic shortage ({scarce_pct:.0f}% of settlements, median {good_stats[g]['ratio_median']}x)")

    if nan_count > 0:
        errors.append(f"{label}: {nan_count} non-finite (NaN/Inf) price or stock entries")
    if neg_count > 0:
        errors.append(f"{label}: {neg_count} negative/zero price or negative stock entries")
    if out_of_band_count > 0:
        errors.append(f"{label}: {out_of_band_count} price ratio(s) outside [0.05x, 10.0x]")
    if int(caravans.get("active", 0)) == 0:
        warnings.append(f"{label}: 0 active caravans (trade network dead)")

    max_realm_share = 0.0
    tot_setts = sum(r["settlements"] for r in realms)
    if tot_setts > 0:
        max_realm_share = round(100.0 * max(r["settlements"] for r in realms) / tot_setts, 1)

    return {
        "label": label,
        "years": int(perf.get("years", parsed.get("header", {}).get("years", 0))),
        "worldgen_ms": float(perf.get("worldgen_ms", 0.0)),
        "sim_ms": float(perf.get("sim_ms", 0.0)),
        "population": pop,
        "notables": int(summary.get("notables", 0)),
        "events": events,
        "wars": int(summary.get("wars", 0)),
        "battles": int(summary.get("battles", 0)),
        "captures": int(summary.get("captures", 0)),
        "realms_alive": len(realms),
        "realms_fallen": int(summary.get("realms_fallen", 0)),
        "max_realm_share_pct": max_realm_share,
        "plagues": int(summary.get("plagues", 0)),
        "famines": int(summary.get("famines", 0)),
        "fires": int(summary.get("fires", 0)),
        "fires_rebuilt": int(summary.get("fires_rebuilt", 0)),
        "caravans_active": int(caravans.get("active", 0)),
        "caravans_in_transit": int(caravans.get("in_transit", 0)),
        "goods": good_stats,
        "errors": errors,
        "warnings": warnings,
    }


def _run_cli(
    preset: str,
    seed: int,
    years: int,
    generator: str,
    cli_path: str | None,
    wsl_cli: str | None,
    wsl_distro: str,
    wsl_root: str,
    repo_root: str,
) -> dict[str, Any]:
    if wsl_cli:
        preset_p = f"{wsl_root}/data/config/presets/{preset}.json"
        schema_p = f"{wsl_root}/data/config/schema.json"
        cmd = [
            "wsl", "-d", wsl_distro, "--",
            wsl_cli,
            "--preset", preset_p,
            "--schema", schema_p,
            "--seed", str(seed),
            "--years", str(years),
            "--threads", "4",
            "--quiet", "--summary", "--prices", "all", "--caravans",
        ]
    else:
        assert cli_path is not None
        preset_p = os.path.join(repo_root, "data", "config", "presets", f"{preset}.json")
        schema_p = os.path.join(repo_root, "data", "config", "schema.json")
        cmd = [
            cli_path,
            "--preset", preset_p,
            "--schema", schema_p,
            "--seed", str(seed),
            "--years", str(years),
            "--threads", "4",
            "--quiet", "--summary", "--prices", "all", "--caravans",
        ]
    if generator != "classic":
        cmd.extend(["--set", f"world.generator={generator}"])
    r = subprocess.run(cmd, capture_output=True, text=True, check=True)
    return parse_cli_balance_output(r.stdout, r.stderr)


def render_markdown(preset_runs: list[dict[str, Any]], horizon_runs: list[dict[str, Any]]) -> str:
    lines = [
        "# RealmGDX Long-Horizon Chronicle Economy & Political Balance Report",
        "",
        "Generated by `tools/chronicle_balance/chronicle_balance.py`.",
        "",
        "## 1. 100-Year Balance Audit Across All 6 Presets (`world.generator = v2`, Seed 1)",
        "",
        "| Preset | Pop | Realms (Fallen / Top Share) | Events | Wars / Captures | Famines / Fires (Rebuilt) | Caravans (Transit) | Sim Time (ms) | Status |",
        "| --- | ---: | --- | ---: | --- | --- | --- | ---: | --- |",
    ]
    for r in preset_runs:
        st = "PASS" if not r["errors"] else f"FAIL ({len(r['errors'])})"
        lines.append(
            f"| `{r['label']}` | {r['population']:,} | "
            f"{r['realms_alive']} ({r['realms_fallen']} fallen, max {r['max_realm_share_pct']:.0f}%) | "
            f"{r['events']:,} | {r['wars']} / {r['captures']} | "
            f"{r['famines']} / {r['fires']} ({r['fires_rebuilt']}) | "
            f"{r['caravans_active']} ({r['caravans_in_transit']}) | {r['sim_ms']:.0f} | **{st}** |"
        )

    lines.extend([
        "",
        "### Median Price Ratios Across All 6 Presets at Year 100 (`1.00x` = base)",
        "",
        "| Preset | Grain | Meat/Fish | Timber | Stone | Iron | Tools | Cloth | Luxury |",
        "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
    ])
    for r in preset_runs:
        vals = [f"{r['goods'].get(g, {}).get('ratio_median', 0.0):.2f}x" for g in GOODS_ORDER]
        lines.append(f"| `{r['label']}` | " + " | ".join(vals) + " |")

    if horizon_runs:
        lines.extend([
            "",
            "## 2. 500-Year Long-Horizon Stability Soak (`old_empire`, `v2`, Seed 1)",
            "",
            "| Year | Pop | Realms (Fallen) | Events | Wars / Captures | Caravans | Grain Med | Iron Med | Tools Med | Sim Time (ms) |",
            "| ---: | ---: | --- | ---: | --- | ---: | ---: | ---: | ---: | ---: |",
        ])
        for r in horizon_runs:
            gm = r["goods"].get("grain", {}).get("ratio_median", 0.0)
            im = r["goods"].get("iron", {}).get("ratio_median", 0.0)
            tm = r["goods"].get("tools_weapons", {}).get("ratio_median", 0.0)
            lines.append(
                f"| {r['years']} | {r['population']:,} | {r['realms_alive']} ({r['realms_fallen']}) | "
                f"{r['events']:,} | {r['wars']} / {r['captures']} | {r['caravans_active']} | "
                f"{gm:.2f}x | {im:.2f}x | {tm:.2f}x | {r['sim_ms']:.0f} |"
            )

    all_warns = [w for r in (preset_runs + horizon_runs) for w in r["warnings"]]
    if all_warns:
        lines.extend(["", "## 3. Tuning Advisories Surfaced for Balance Pass", ""])
        for w in all_warns:
            lines.append(f"- {w}")
    lines.append("")
    return "\n".join(lines)


def render_plot(out_png: str, preset_runs: list[dict[str, Any]], horizon_runs: list[dict[str, Any]]) -> bool:
    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except Exception:
        return False

    fig, axes = plt.subplots(1, 2, figsize=(15, 5.8), dpi=130)
    fig.patch.set_facecolor("#15181c")

    # Panel 1: 500-year trajectory (population, events, sim ms)
    ax1 = axes[0]
    ax1.set_facecolor("#1c2026")
    if horizon_runs:
        yrs = [r["years"] for r in horizon_runs]
        pops = [r["population"] / 1000.0 for r in horizon_runs]
        evs = [r["events"] / 1000.0 for r in horizon_runs]
        ms = [r["sim_ms"] / 1000.0 for r in horizon_runs]
        ax1.plot(yrs, pops, marker="o", linewidth=2.2, color="#68b0ab", label="Population (k)")
        ax1.plot(yrs, evs, marker="s", linewidth=2.0, color="#e8a856", label="Cumulative Events (k)")
        ax1.set_xlabel("Chronicle Simulation Year (old_empire v2, seed 1)", color="#d8d2c5")
        ax1.set_ylabel("Thousands (Population / Events)", color="#d8d2c5")
        ax1.tick_params(colors="#c9c2b2")
        ax1.grid(color="#333842", linestyle=":", alpha=0.6)
        ax1b = ax1.twinx()
        ax1b.plot(yrs, ms, marker="^", linewidth=1.8, linestyle="--", color="#ff7f7f", label="Wall Sim Time (s)")
        ax1b.set_ylabel("Wall Sim Time (seconds)", color="#ff9e9e")
        ax1b.tick_params(colors="#ff9e9e")
        h1, l1 = ax1.get_legend_handles_labels()
        h2, l2 = ax1b.get_legend_handles_labels()
        ax1.legend(h1 + h2, l1 + l2, facecolor="#252a32", edgecolor="#444", labelcolor="#f0ece2", loc="upper left")
        ax1.set_title("500-Year Long-Horizon Scaling & Population Stability", color="#f0ece2", fontsize=11, pad=10)

    # Panel 2: Median price ratios across goods at Year 100 (all 6 presets)
    ax2 = axes[1]
    ax2.set_facecolor("#1c2026")
    if preset_runs:
        mat = [
            [r["goods"].get(g, {}).get("ratio_median", 0.0) for g in GOODS_ORDER]
            for r in preset_runs
        ]
        im = ax2.imshow(mat, cmap="coolwarm", aspect="auto", vmin=0.25, vmax=4.0)
        ax2.set_xticks(range(len(GOODS_ORDER)))
        ax2.set_xticklabels([g.replace("_", "\n") for g in GOODS_ORDER], color="#e8e2d5", fontsize=8.5)
        ax2.set_yticks(range(len(preset_runs)))
        ax2.set_yticklabels([r["label"] for r in preset_runs], color="#e8e2d5", fontsize=9)
        for i, row in enumerate(mat):
            for j, val in enumerate(row):
                ax2.text(j, i, f"{val:.2f}x", ha="center", va="center", color="#111" if 0.6 < val < 3.0 else "#fff", fontsize=8.5, fontweight="bold")
        cbar = fig.colorbar(im, ax=ax2, pad=0.02)
        cbar.set_label("Median Price Ratio (1.0x = base)", color="#d8d2c5")
        cbar.ax.yaxis.set_tick_params(color="#c9c2b2")
        plt.setp(plt.getp(cbar.ax.axes, "yticklabels"), color="#c9c2b2")
        ax2.set_title("Year-100 Economy Median Price Ratios (All 6 Presets, v2)", color="#f0ece2", fontsize=11, pad=10)

    plt.tight_layout()
    os.makedirs(os.path.dirname(os.path.abspath(out_png)), exist_ok=True)
    fig.savefig(out_png, facecolor=fig.get_facecolor())
    plt.close(fig)
    return True


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="100y & 500y Chronicle economy and political balance simulator.")
    ap.add_argument("--root", default=".", help="Repository root")
    ap.add_argument("--cli", default=None, help="Native chronicle_cli path")
    ap.add_argument("--wsl-cli", default=None, help="WSL chronicle_cli path")
    ap.add_argument("--wsl-distro", default="hymn")
    ap.add_argument("--wsl-root", default="/root/realm_ag_chronicle/cli_repo")
    ap.add_argument("--presets", default=",".join(DEFAULT_PRESETS))
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--preset-years", type=int, default=100)
    ap.add_argument("--horizon-preset", default="old_empire")
    ap.add_argument("--horizon-years", default=",".join(str(y) for y in HORIZON_YEARS))
    ap.add_argument("--generator", default="v2")
    ap.add_argument("--jobs", type=int, default=6)
    ap.add_argument("--out", default=None)
    ap.add_argument("--json", dest="out_json", default=None)
    ap.add_argument("--plot", default=None)
    ap.add_argument("--strict", action="store_true")
    args = ap.parse_args(argv)

    if not args.cli and not args.wsl_cli:
        print("chronicle_balance: pass --cli or --wsl-cli to run simulations", file=sys.stderr)
        return 2

    presets = [p.strip() for p in args.presets.split(",") if p.strip()]
    h_years = [int(x.strip()) for x in args.horizon_years.split(",") if x.strip()]

    preset_results: dict[str, dict[str, Any]] = {}
    horizon_results: dict[int, dict[str, Any]] = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.jobs)) as ex:
        pfuts = {
            ex.submit(
                _run_cli, p, args.seed, args.preset_years, args.generator,
                args.cli, args.wsl_cli, args.wsl_distro, args.wsl_root, args.root,
            ): p
            for p in presets
        }
        hfuts = {
            ex.submit(
                _run_cli, args.horizon_preset, args.seed, y, args.generator,
                args.cli, args.wsl_cli, args.wsl_distro, args.wsl_root, args.root,
            ): y
            for y in h_years
        }
        for fut, p in pfuts.items():
            preset_results[p] = evaluate_balance_run(p, fut.result())
        for fut, y in hfuts.items():
            horizon_results[y] = evaluate_balance_run(f"{args.horizon_preset}_y{y}", fut.result())

    ordered_presets = [preset_results[p] for p in presets]
    ordered_horizon = [horizon_results[y] for y in sorted(horizon_results.keys())]
    md = render_markdown(ordered_presets, ordered_horizon)

    if args.out:
        os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
        with open(args.out, "wb") as f:
            f.write(md.encode("utf-8"))
    if args.out_json:
        os.makedirs(os.path.dirname(os.path.abspath(args.out_json)), exist_ok=True)
        with open(args.out_json, "wb") as f:
            f.write((json.dumps({"presets": ordered_presets, "horizon": ordered_horizon}, indent=2) + "\n").encode("utf-8"))
    if args.plot:
        render_plot(args.plot, ordered_presets, ordered_horizon)

    errs = [e for r in (ordered_presets + ordered_horizon) for e in r["errors"]]
    warns = [w for r in (ordered_presets + ordered_horizon) for w in r["warnings"]]
    print(
        f"chronicle_balance: {len(ordered_presets)} presets ({args.preset_years}y) + "
        f"{len(ordered_horizon)} horizon checkpoints (max {max(h_years) if h_years else 0}y); "
        f"{len(errs)} errors, {len(warns)} warnings"
    )
    if args.strict and errs:
        for e in errs:
            print(f"ERROR: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
