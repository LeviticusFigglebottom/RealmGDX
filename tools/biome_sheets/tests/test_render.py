import hashlib
import json
import os

import PIL
import pytest
from conftest import FIX_BIOMES, FIX_REF

import render
from bsheets.draw import draw_overview
from bsheets.metrics import all_pairs
from bsheets.model import load_biomes

# Pixel hash of the fixture overview with the Pillow version pinned in requirements.txt. Text is drawn
# with Pillow's bundled font, so another Pillow version may rasterise it differently; the golden check is
# skipped there and only the same-run determinism check applies.
PINNED_PILLOW = "13.0.0"
GOLDEN_OVERVIEW_SHA256 = "0f6c055e518e5a4af3152f2c55209b9f221b1cf5e92329bae2d5d70cae5846cc"


def _overview_hash():
    bs, _ = load_biomes(FIX_BIOMES, FIX_REF)
    pairs = all_pairs(bs)
    flagged = {x for p in pairs if p.flags for x in (p.a, p.b)}
    img = draw_overview(bs, flagged)
    return hashlib.sha256(img.tobytes() + repr(img.size).encode()).hexdigest()


def test_overview_is_deterministic():
    assert _overview_hash() == _overview_hash()


@pytest.mark.skipif(PIL.__version__ != PINNED_PILLOW, reason="golden hash is for the pinned Pillow")
def test_overview_golden_hash():
    assert _overview_hash() == GOLDEN_OVERVIEW_SHA256


def test_cli_end_to_end(tmp_path):
    out = tmp_path / "sheets"
    assert render.main(["--data", FIX_BIOMES, "--out", str(out), "--ref", FIX_REF]) == 0
    names = sorted(os.listdir(out))
    assert names == ["cinder.png", "meadow.png", "meadow_copy.png", "overview.png", "report.json", "report.md",
                     "similarity.png"]
    rep = json.loads((out / "report.json").read_text(encoding="utf-8"))
    assert len(rep["pairs"]) == 3
    assert rep["missing_groups"] == {"meadow": ["bark", "oakleaf"], "meadow_copy": ["bark", "oakleaf"]}
    md = (out / "report.md").read_text(encoding="utf-8")
    assert "meadow / meadow_copy" in md and "no plants" in md
