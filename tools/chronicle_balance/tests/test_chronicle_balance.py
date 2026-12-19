"""Tests for tools/chronicle_balance/chronicle_balance.py."""
from __future__ import annotations

import os
import sys

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools", "chronicle_balance"))

import chronicle_balance as cb  # noqa: E402

SAMPLE_OUT = """\
perf: worldgen 14.2 ms, sim 410.5 ms (100 years), steps 864008, passes 918000 (parallel 0), commands 5500000
chronicle_cli preset=old_empire seed=1 years=100 threads=4 settlements=40 provinces=13 realms=3 notables=290 households=4500 population=22000 caravans=30 map=250x250
prices Draidor (#1) tick=51840000:
  [0] grain         (STAPLE) base=1.00 price=0.95 smooth=0.96 ratio=0.95x trend=+0.01 fair   stock=12000.0 demand=8000.0 shock=#0
  [1] meat_fish     (FARE  ) base=1.50 price=1.60 smooth=1.58 ratio=1.07x trend=-0.01 fair   stock=2400.0 demand=2600.0 shock=#0
  [4] iron          (METAL ) base=4.00 price=15.90 smooth=16.00 ratio=3.98x trend=+0.00 scarce stock=5.0 demand=140.0 shock=#0
  [5] tools_weapons (TOOL  ) base=8.00 price=2.00 smooth=2.00 ratio=0.25x trend=+0.00 glut   stock=25000.0 demand=40.0 shock=#0
caravans summary: 48 active (27 in transit)
--- summary at year 100 ---
population 22000, notables 290 (promoted 410), events 21400: wars 9, mutinies 1 (recognised 0), captures 14, battles 3, realms fallen 2, annexations 1, successions 7, plots revealed 2, executions 1, plagues 11, droughts 22, famines 40, fires 110 (great 1, rebuilt 102, sacks 3), marriages 45 (pacts 2), caravans lost 2, fallen commanders 1
  the Empire of Zanilstead                     settlements  28  pop  16000  cohesion 0.65  legitimacy 0.58  admin 12.1/51.8  ruler Thora
  the Duchy of Osumar                          settlements  12  pop   6000  cohesion 0.72  legitimacy 0.66  admin 6.4/24.0  ruler Aldric
"""


def test_parse_and_evaluate_clean_sample():
    parsed = cb.parse_cli_balance_output(SAMPLE_OUT)
    ev = cb.evaluate_balance_run("old_empire", parsed)
    assert ev["errors"] == []
    assert ev["population"] == 22000
    assert ev["realms_alive"] == 2
    assert ev["caravans_active"] == 48
    assert ev["caravans_in_transit"] == 27
    assert ev["goods"]["grain"]["ratio_median"] == 0.95
    # Chronic glut/shortage advisory fires cleanly when 100% of samples are glut/scarce
    assert any("tools_weapons" in w for w in ev["warnings"])
    assert any("iron" in w for w in ev["warnings"])


def test_detects_nan_and_hyperinflation_and_collapse():
    bad = SAMPLE_OUT.replace("population 22000", "population 0").replace("ratio=0.95x", "ratio=18.50x").replace("price=1.60", "price=nan")
    parsed = cb.parse_cli_balance_output(bad)
    ev = cb.evaluate_balance_run("broken", parsed)
    assert len(ev["errors"]) >= 3
    assert any("population collapsed" in e for e in ev["errors"])
    assert any("non-finite" in e for e in ev["errors"])
    assert any("outside [0.05x, 10.0x]" in e for e in ev["errors"])


def test_markdown_renderer_contains_tables():
    parsed = cb.parse_cli_balance_output(SAMPLE_OUT)
    r = cb.evaluate_balance_run("old_empire", parsed)
    md = cb.render_markdown([r], [r])
    assert "100-Year Balance Audit" in md
    assert "500-Year Long-Horizon Stability Soak" in md
    assert "`old_empire`" in md
