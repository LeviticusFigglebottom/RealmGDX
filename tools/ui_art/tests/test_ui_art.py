"""Tests for tools/ui_art: the checked-in textures, the kit pieces, the contrast checker, and (when scipy is
installed) the generator's determinism. No conftest.py, so this suite never clashes with other tools' suites."""
from __future__ import annotations

import hashlib
import importlib.util
import json
import os

import numpy as np
import pytest
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))
TEX = os.path.join(REPO, "game", "ui", "textures")


def _load(name):
    spec = importlib.util.spec_from_file_location(name + "_under_test", os.path.join(TOOL, name + ".py"))
    mod = importlib.util.module_from_spec(spec)
    import sys
    sys.path.insert(0, TOOL)
    spec.loader.exec_module(mod)
    return mod


cc = _load("contrast_check")
META = json.load(open(os.path.join(TEX, "ui_art.json"), encoding="utf-8"))
ASSETS = META["assets"]
MATERIALS = ("hud_iron", "forge_iron", "menu_gilt", "manuscript")


@pytest.mark.parametrize("mat", MATERIALS)
@pytest.mark.parametrize("piece", ("card", "card_selected", "link", "link_hover"))
def test_kit_pieces_exist_in_every_material(mat, piece):
    name = "%s/%s" % (mat, piece)
    assert name in ASSETS, name
    assert os.path.exists(os.path.join(TEX, name + ".png"))


def test_every_texture_matches_its_declared_size_and_margins_fit():
    px = META["px_per_du"]
    for name, m in ASSETS.items():
        im = Image.open(os.path.join(TEX, name + ".png"))
        assert (im.width / px, im.height / px) == tuple(m["size"]), name
        if "margin" in m:
            l, t, r, b = m["margin"]
            assert l + r <= m["size"][0] and t + b <= m["size"][1], name
            if "content" in m:
                assert min(m["content"]) >= 0, name


def test_nine_slice_centres_are_uniform_enough_to_stretch():
    """Stretching the centre cell must not smear a pattern: its pixels vary little along both axes."""
    for name, m in ASSETS.items():
        if "margin" not in m or "ground" in m or "link" in name or 0 in m["margin"] or not name.startswith(("menu_gilt/", "forge_iron/", "manuscript/")):
            continue
        l, t, r, b = (int(v * 2) for v in m["margin"])
        a = np.asarray(Image.open(os.path.join(TEX, name + ".png")).convert("RGBA"), dtype=float)
        centre = a[t:a.shape[0] - b, l:a.shape[1] - r]
        solid = centre[centre[..., 3] > 128]  # transparent pixels carry no meaningful colour
        if len(solid) < 16:
            continue
        assert solid[:, :3].std(axis=0).max() < 40, name


def test_contrast_helpers_match_the_wcag_reference_values():
    assert cc.ratio(cc.lum_rgb((0, 0, 0)), cc.lum_rgb((255, 255, 255))) == pytest.approx(21.0)
    # #767676 on white is the canonical 4.54:1
    assert cc.ratio(cc.lum_rgb((0x76, 0x76, 0x76)), cc.lum_rgb((255, 255, 255))) == pytest.approx(4.54, abs=0.01)


def test_contrast_uses_the_worst_window_not_the_average():
    lum = np.full((40, 80), 0.02)
    lum[10:20, 30:60] = 0.9  # a bright patch under part of the text box
    lo, hi = cc.worst_windows(lum, (24, 10))
    assert hi == pytest.approx(0.9) and lo == pytest.approx(0.02)
    assert hi > lum.mean() * 2


def test_checked_in_textures_pass_wcag_aa_on_every_declared_pair():
    rows = cc.run()
    assert len(rows) >= 120
    bad = [(r["where"], r["text"], round(r["ratio"], 2)) for r in rows if r["ratio"] < cc.MIN_RATIO and not r["exempt"]]
    assert bad == []


def test_checker_catches_a_failing_pair():
    s = cc.Surface("fake", cc.solid(100, 60, (120, 120, 120)), [0, 0, 0, 0])
    assert cc.check(s, (140, 140, 140)) < cc.MIN_RATIO


def test_contrast_report_is_deterministic():
    assert cc.report(cc.run()) == cc.report(cc.run())


def test_generator_is_deterministic_and_matches_checked_in_art():
    pytest.importorskip("scipy")
    gen = _load("gen_ui_art")
    gen.build_all()
    first = {k: hashlib.sha256(gen.png_bytes(v)).hexdigest() for k, v in gen.IMAGES.items()}
    gen.build_all()
    second = {k: hashlib.sha256(gen.png_bytes(v)).hexdigest() for k, v in gen.IMAGES.items()}
    assert first == second
    for name in ("menu_gilt/card_selected", "manuscript/link", "hud_iron/link", "forge_iron/plate"):
        path = os.path.join(TEX, name + ".png")
        # Pixels, not file bytes: zlib and Pillow versions compress the same pixels differently.
        assert gen._same_pixels(open(path, "rb").read(), gen.png_bytes(gen.IMAGES[name])), name
