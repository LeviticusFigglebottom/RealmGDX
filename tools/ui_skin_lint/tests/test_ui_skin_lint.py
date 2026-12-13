"""Tests for tools/ui_skin_lint (JOB-036).

Each test writes a tiny self-contained fixture into tmp_path, breaks one invariant, and checks
exit code and finding code. No conftest.py, so this suite never clashes with other tools' suites.
"""
from __future__ import annotations

import copy
import importlib.util
import json
import os

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL))

_spec = importlib.util.spec_from_file_location("ui_skin_lint_under_test", os.path.join(TOOL, "ui_skin_lint.py"))
usl = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(usl)


MINI_PALETTE_GD = """class_name VoxelPalette
func _init() -> void:
\t_add(&"char", ["#1c1612", "#2a201a", "#120e0b"])
\t_add(&"white", ["#ece4d4", "#d2c8b6"])
\t_add(&"linen", ["#e2d6ba", "#c8b996", "#a69676"])
\t_add(&"black", ["#2e2824", "#221e1a", "#171412"])
\t_add(&"gold", ["#7a5414", "#b08a22", "#e0b840", "#f8e08a"])
\t_add(&"brass", ["#6a4c1e", "#9a7632", "#c49c4a"])
\t_add(&"paint", ["#7a2a22", "#2a4a6a"])
\t_add(&"leather", ["#7a5236", "#62402a", "#4a301e", "#342014"])
\t_add(&"dwater", ["#1a2a28", "#24403a"])
\t_add(&"chalk", ["#d8d4c8"])
\t_add(&"fstem", ["#9fb4ac", "#c2d2c8"])
\t_add(&"coldlamp", ["#c8f0dc"])
\t_add(&"iron", ["#3a3a3c", "#4a4a4c"])
\t_add(&"corrupt", ["#3a1e3e", "#4a2650", "#2a1430"])
\t_add(&"rag", ["#5a5446", "#46402f", "#33301f", "#24221a"])
\t_add(&"canvas", ["#c8bc9c", "#b8ac8c", "#d6cbab"])
\t_add(&"plum", ["#7a4a6e", "#62385a", "#4a2a44", "#341c30"])
\t_add(&"whitewash", ["#ece4d2", "#e2d8c4", "#f2ecdf"])
"""

MINI_SHARED = {
    "format": "realm-culture-shared",
    "requested_palette": {
        "groups": {
            "tar": {"hex": ["#2a2622", "#221e1a", "#1a1714", "#34302a"]},
            "undyed": {"hex": ["#cfc2a4", "#b5a78a"]},
            "madder": {"hex": ["#a8402e", "#8a3224", "#6c261c", "#4e1c14"]},
        }
    },
}


def _skin(
    sid: str,
    register: str = "whimsical",
    scope: str = "culture",
    ground=("linen", 0, "#e2d6ba"),
    ink=("black", 1, "#221e1a"),
    ink_muted=("leather", 3, "#342014"),
    accent=("paint", 0, "#7a2a22"),
    metal=("brass", 1, "#9a7632"),
    mat_kind: str = "vellum",
    frame_kind: str = "double_rule",
    radius: int = 2,
    margin_px: int = 28,
    display_font: str = "res://fonts/IMFellEnglishSC-Regular.ttf",
    **extra,
) -> dict:
    d = {
        "format": "realm-ui-skin/1",
        "schema_version": 1,
        "id": sid,
        "display_name": sid.title(),
        "scope": scope,
        "register": register,
        "ground": {"group": ground[0], "shade_index": ground[1], "hex": ground[2]},
        "ink": {"group": ink[0], "shade_index": ink[1], "hex": ink[2]},
        "ink_muted": {"group": ink_muted[0], "shade_index": ink_muted[1], "hex": ink_muted[2]},
        "accent": {"group": accent[0], "shade_index": accent[1], "hex": accent[2]},
        "metal": {"group": metal[0], "shade_index": metal[1], "hex": metal[2]},
        "material": {"kind": mat_kind, "grain": "fibre", "noise_opacity": 0.10},
        "frame_kind": frame_kind,
        "radius": radius,
        "margin_px": margin_px,
        "upright_text": True,
        "display_font": display_font,
        "body_font": "res://fonts/EBGaramond-Regular.ttf",
        "label_font": "res://fonts/Cinzel-Regular.ttf",
    }
    d.update(extra)
    return d


def _build_fixture(tmp_path, extra_cultures=None, extra_skins=None, mutate=None):
    cdir = tmp_path / "cultures"
    sdir = tmp_path / "ui"
    cdir.mkdir(parents=True, exist_ok=True)
    sdir.mkdir(parents=True, exist_ok=True)
    pal_path = tmp_path / "voxel_palette.gd"
    pal_path.write_text(MINI_PALETTE_GD, encoding="utf-8")
    (cdir / "_shared.json").write_text(json.dumps(MINI_SHARED), encoding="utf-8")

    cultures = {
        "hearthfolk": {"id": "hearthfolk", "heraldry": {"tinctures": ["paint", "linen", "brass", "black", "leather"]}},
        "imperial": {"id": "imperial", "heraldry": {"tinctures": ["plum", "whitewash", "gold", "black", "leather"]}},
    }
    if extra_cultures:
        cultures.update(extra_cultures)

    skins = {
        "neutral": _skin(
            "neutral",
            register="regal",
            scope="neutral",
            ground=("char", 2, "#120e0b"),
            ink=("white", 0, "#ece4d4"),
            ink_muted=("linen", 1, "#c8b996"),
            accent=("gold", 2, "#e0b840"),
            metal=("brass", 1, "#9a7632"),
            mat_kind="leather",
            display_font="res://fonts/Cinzel-SemiBold.ttf",
        ),
        "dark": _skin(
            "dark",
            register="dark",
            scope="dark",
            ground=("dwater", 0, "#1a2a28"),
            ink=("chalk", 0, "#d8d4c8"),
            ink_muted=("fstem", 0, "#9fb4ac"),
            accent=("coldlamp", 0, "#c8f0dc"),
            metal=("iron", 1, "#4a4a4c"),
            mat_kind="stone",
            radius=0,
            display_font="res://fonts/Cinzel-SemiBold.ttf",
            rot_ground={"group": "corrupt", "shade_index": 2, "hex": "#2a1430"},
            gore_frame_allowed=False,
        ),
        "hearthfolk": _skin("hearthfolk", register="whimsical"),
        "imperial": _skin(
            "imperial",
            register="regal",
            ground=("whitewash", 0, "#ece4d2"),
            ink=("black", 1, "#221e1a"),
            ink_muted=("leather", 3, "#342014"),
            accent=("plum", 0, "#7a4a6e"),
            metal=("gold", 1, "#b08a22"),
            mat_kind="plaster",
            frame_kind="meander",
            radius=0,
            display_font="res://fonts/Cinzel-SemiBold.ttf",
        ),
    }
    if extra_skins:
        skins.update(extra_skins)
    if mutate:
        mutate(cultures, skins)

    for cid, cdoc in cultures.items():
        (cdir / f"{cid}.json").write_text(json.dumps(cdoc), encoding="utf-8")
    for sid, sdoc in skins.items():
        if isinstance(sdoc, bytes):
            (sdir / f"{sid}.json").write_bytes(sdoc)
        elif isinstance(sdoc, str):
            (sdir / f"{sid}.json").write_text(sdoc, encoding="utf-8")
        else:
            (sdir / f"{sid}.json").write_text(json.dumps(sdoc), encoding="utf-8")

    return str(sdir), str(cdir), str(pal_path)


def _run(sdir, cdir, pal_path, tmp_path, strict=True):
    js_path = str(tmp_path / "report.json")
    md_path = str(tmp_path / "report.md")
    argv = ["--skins", sdir, "--cultures", cdir, "--palette", pal_path, "--out", md_path, "--json", js_path]
    if strict:
        argv.append("--strict")
    rc = usl.main(argv)
    data = json.load(open(js_path, encoding="utf-8")) if os.path.isfile(js_path) else None
    return rc, data, md_path


# ----------------------------------------------------------------------------------------------- WCAG math tests
def test_wcag_contrast_math():
    assert usl.contrast_ratio("#000000", "#ffffff") == pytest.approx(21.0, abs=1e-4)
    assert usl.contrast_ratio("#ffffff", "#000000") == pytest.approx(21.0, abs=1e-4)
    assert usl.contrast_ratio("#767676", "#ffffff") == pytest.approx(4.54, abs=0.02)
    assert usl.contrast_ratio("#777777", "#ffffff") < 4.5
    assert usl.contrast_ratio("#e2d6ba", "#221e1a") > 11.0
    with pytest.raises(ValueError):
        usl.relative_luminance("not-a-hex")


# ----------------------------------------------------------------------------------------------- real repo test
def test_real_repo_skins_strict_pass(tmp_path):
    skins_dir = os.path.join(REPO, "data", "themes", "fantasy", "ui")
    cultures_dir = os.path.join(REPO, "data", "cultures")
    pal_path = os.path.join(REPO, "game", "world", "voxel_palette.gd")
    rc, data, md_path = _run(skins_dir, cultures_dir, pal_path, tmp_path, strict=True)
    assert rc == 0
    assert data["counts"]["skins"] == 13
    assert data["counts"]["errors"] == 0
    assert data["counts"]["warnings"] == 0
    for row in data["skins"]:
        assert row["contrast_ink"] >= 4.5
        assert row["contrast_muted"] >= 4.5
        assert row["contrast_accent"] >= 4.5
        assert row["margin_px"] >= 26
        assert 0 <= row["radius"] <= 4
    md = open(md_path, encoding="utf-8").read()
    assert "# UI Skin Lint Report" in md
    assert "`goblin_warren`" in md
    assert "`neutral`" in md
    assert "`dark`" in md


# ----------------------------------------------------------------------------------------------- positive fixture
def test_minimal_valid_fixture_passes(tmp_path):
    sdir, cdir, pal = _build_fixture(tmp_path)
    rc, data, _ = _run(sdir, cdir, pal, tmp_path, strict=True)
    assert rc == 0
    assert data["counts"]["errors"] == 0
    assert data["counts"]["warnings"] == 0


# ----------------------------------------------------------------------------------------------- negative fixtures
def test_missing_culture_skin_fails_e01(tmp_path):
    sdir, cdir, pal = _build_fixture(tmp_path, mutate=lambda c, s: s.pop("imperial"))
    rc, data, _ = _run(sdir, cdir, pal, tmp_path)
    assert rc == 1
    assert any(f["code"] == "E01" and f["skin"] == "imperial" for f in data["findings"])


def test_missing_neutral_and_dark_fail_e01(tmp_path):
    def drop_specials(c, s):
        s.pop("neutral")
        s.pop("dark")

    sdir, cdir, pal = _build_fixture(tmp_path, mutate=drop_specials)
    rc, data, _ = _run(sdir, cdir, pal, tmp_path)
    assert rc == 1
    e01_skins = {f["skin"] for f in data["findings"] if f["code"] == "E01"}
    assert {"neutral", "dark"} <= e01_skins


def test_orphan_skin_and_id_mismatch_fail_e02(tmp_path):
    def add_bad(c, s):
        s["ghost_folk"] = _skin("ghost_folk")
        s["hearthfolk"]["id"] = "wrong_id"

    sdir, cdir, pal = _build_fixture(tmp_path, mutate=add_bad)
    rc, data, _ = _run(sdir, cdir, pal, tmp_path)
    assert rc == 1
    e02 = [f for f in data["findings"] if f["code"] == "E02"]
    assert any(f["skin"] == "ghost_folk" for f in e02)
    assert any(f["skin"] == "hearthfolk" for f in e02)


def test_bad_json_bom_and_dup_key_fail_e03(tmp_path):
    def corrupt(c, s):
        s["hearthfolk"] = "{ not valid json"
        s["imperial"] = b"\xef\xbb\xbf" + json.dumps(s["imperial"]).encode("utf-8")
        s["neutral"] = '{"id": "neutral", "id": "neutral"}'

    sdir, cdir, pal = _build_fixture(tmp_path, mutate=corrupt)
    rc, data, _ = _run(sdir, cdir, pal, tmp_path)
    assert rc == 1
    e03_skins = {f["skin"] for f in data["findings"] if f["code"] == "E03"}
    assert {"hearthfolk", "imperial", "neutral"} <= e03_skins


def test_bare_material_string_warns_w01(tmp_path):
    def bare_mat(c, s):
        s["hearthfolk"]["material"] = "vellum"

    sdir, cdir, pal = _build_fixture(tmp_path, mutate=bare_mat)
    rc, data, _ = _run(sdir, cdir, pal, tmp_path)
    assert rc == 0
    assert any(f["code"] == "W01" and f["skin"] == "hearthfolk" for f in data["findings"])


def test_unknown_palette_group_and_neon_hex_fail_e04(tmp_path):
    def bad_pal(c, s):
        s["hearthfolk"]["accent"] = {"group": "neon_cyberpunk", "shade_index": 0, "hex": "#ff00ff"}
        s["imperial"]["ink"] = {"group": "black", "shade_index": 1, "hex": "#00ff00"}

    sdir, cdir, pal = _build_fixture(tmp_path, mutate=bad_pal)
    rc, data, _ = _run(sdir, cdir, pal, tmp_path)
    assert rc == 1
    e04 = [f for f in data["findings"] if f["code"] == "E04"]
    assert any(f["skin"] == "hearthfolk" for f in e04)
    assert any(f["skin"] == "imperial" for f in e04)


def test_low_contrast_ink_muted_and_rot_ground_fail_e05(tmp_path):
    def low_cr(c, s):
        # Linen #c8b996 on linen #e2d6ba -> ~1.3:1 (< 4.5:1)
        s["hearthfolk"]["ink"] = {"group": "linen", "shade_index": 1, "hex": "#c8b996"}
        s["imperial"]["ink_muted"] = {"group": "whitewash", "shade_index": 1, "hex": "#e2d8c4"}
        # Dark rot_ground #2a1430 with dark iron ink #4a4a4c -> < 4.5:1
        s["dark"]["ink"] = {"group": "iron", "shade_index": 1, "hex": "#4a4a4c"}

    sdir, cdir, pal = _build_fixture(tmp_path, mutate=low_cr)
    rc, data, _ = _run(sdir, cdir, pal, tmp_path)
    assert rc == 1
    e05_skins = {f["skin"] for f in data["findings"] if f["code"] == "E05"}
    assert {"hearthfolk", "imperial", "dark"} <= e05_skins


def test_invalid_register_and_gore_frame_fail_e06(tmp_path):
    def bad_reg(c, s):
        s["hearthfolk"]["register"] = "cartoony"
        s["imperial"]["register"] = "whimsical"  # UI_STYLE §1.1 requires regal
        s["dark"]["gore_frame_allowed"] = True

    sdir, cdir, pal = _build_fixture(tmp_path, mutate=bad_reg)
    rc, data, _ = _run(sdir, cdir, pal, tmp_path)
    assert rc == 1
    e06_skins = {f["skin"] for f in data["findings"] if f["code"] == "E06"}
    assert {"hearthfolk", "imperial", "dark"} <= e06_skins


def test_anti_cartoony_radius_margin_tilt_and_dropped_fonts_fail_e07(tmp_path):
    def bad_style(c, s):
        s["hearthfolk"]["radius"] = 14
        s["hearthfolk"]["margin_px"] = 12
        s["hearthfolk"]["upright_text"] = False
        s["imperial"]["display_font"] = "res://fonts/Creepster-Regular.ttf"
        s["neutral"]["display_font"] = "res://fonts/CinzelDecorative-Bold.ttf"
        s["dark"]["display_font"] = "res://fonts/HennyPenny-Regular.ttf"

    sdir, cdir, pal = _build_fixture(tmp_path, mutate=bad_style)
    rc, data, _ = _run(sdir, cdir, pal, tmp_path)
    assert rc == 1
    e07 = [f for f in data["findings"] if f["code"] == "E07"]
    assert sum(1 for f in e07 if f["skin"] == "hearthfolk") >= 3
    assert any(f["skin"] == "imperial" and "creepster" in f["message"].lower() for f in e07)
    assert any(f["skin"] == "neutral" and "cinzeldecorative" in f["message"].lower() for f in e07)
    assert any(f["skin"] == "dark" and "hennypenny" in f["message"].lower() for f in e07)


def test_goblin_scavenged_and_fjordfolk_rune_contracts(tmp_path):
    extra_c = {
        "goblin_warren": {"id": "goblin_warren", "heraldry": {"tinctures": ["rag", "gold", "canvas", "brass"]}},
        "fjordfolk": {"id": "fjordfolk", "heraldry": {"tinctures": ["tar", "linen", "undyed", "gold", "brass"]}},
    }
    good_goblin = _skin(
        "goblin_warren",
        register="dark",
        ground=("rag", 3, "#24221a"),
        ink=("gold", 3, "#f8e08a"),
        ink_muted=("canvas", 0, "#c8bc9c"),
        accent=("gold", 2, "#e0b840"),
        metal=("brass", 2, "#c49c4a"),
        mat_kind="leather",
        frame_kind="scavenged",
        display_font="res://fonts/GrenzeGotisch-Bold.ttf",
        scavenged_frames={
            "top_left": {"source_skin": "imperial", "frame_kind": "meander"},
            "top_right": {"source_skin": "fjordfolk", "frame_kind": "knotwork"},
            "bottom_left": {"source_skin": "hearthfolk", "frame_kind": "double_rule"},
            "bottom_right": {"source_skin": "imperial", "frame_kind": "stitched"},
            "text_column_rotation_deg": 0,
        },
    )
    good_fjord = _skin(
        "fjordfolk",
        register="regal",
        ground=("tar", 1, "#221e1a"),
        ink=("linen", 0, "#e2d6ba"),
        ink_muted=("undyed", 0, "#cfc2a4"),
        accent=("gold", 1, "#b08a22"),
        metal=("brass", 2, "#c49c4a"),
        mat_kind="plank",
        frame_kind="knotwork",
        radius=0,
        display_font="res://fonts/PirataOne-Regular.ttf",
        rune_font="res://fonts/NotoSansRunic-Regular.ttf",
    )

    # First verify valid goblin + fjordfolk pass
    ok_root = tmp_path / "ok"
    ok_root.mkdir(parents=True, exist_ok=True)
    sdir, cdir, pal = _build_fixture(
        ok_root,
        extra_cultures=extra_c,
        extra_skins={"goblin_warren": copy.deepcopy(good_goblin), "fjordfolk": copy.deepcopy(good_fjord)},
    )
    rc, data, _ = _run(sdir, cdir, pal, ok_root)
    assert rc == 0
    assert data["counts"]["errors"] == 0

    # Now break goblin (tilted text + single source skin) and fjordfolk (missing rune_font)
    bad_goblin = copy.deepcopy(good_goblin)
    bad_goblin["scavenged_frames"]["text_column_rotation_deg"] = 5
    for corner in usl.SCAVENGED_CORNERS:
        bad_goblin["scavenged_frames"][corner]["source_skin"] = "imperial"
    bad_fjord = copy.deepcopy(good_fjord)
    bad_fjord.pop("rune_font")

    bad_root = tmp_path / "bad"
    bad_root.mkdir()
    sdir2, cdir2, pal2 = _build_fixture(
        bad_root,
        extra_cultures=extra_c,
        extra_skins={"goblin_warren": bad_goblin, "fjordfolk": bad_fjord},
    )
    rc2, data2, _ = _run(sdir2, cdir2, pal2, bad_root)
    assert rc2 == 1
    assert any(f["code"] == "E07" and f["skin"] == "goblin_warren" for f in data2["findings"])
    assert any(f["code"] == "E08" and f["skin"] == "goblin_warren" for f in data2["findings"])
    assert any(f["code"] == "E08" and f["skin"] == "fjordfolk" for f in data2["findings"])


def test_missing_inputs_exit_2(tmp_path):
    rc = usl.main(["--skins", str(tmp_path / "nope"), "--cultures", str(tmp_path / "also_nope")])
    assert rc == 2


def test_shade_index_mismatch_and_zero_culture_overlap_fail_e04(tmp_path):
    def bad_shades(c, s):
        # Valid hex in 'black', but wrong shade_index (black[0] is #2e2824, not #221e1a)
        s["hearthfolk"]["ink"] = {"group": "black", "shade_index": 0, "hex": "#221e1a"}
        # imperial culture has tinctures ['plum', 'whitewash', 'gold', 'black', 'leather']; use none of them
        s["imperial"]["ground"] = {"group": "chalk", "shade_index": 0, "hex": "#d8d4c8"}
        s["imperial"]["ink"] = {"group": "dwater", "shade_index": 0, "hex": "#1a2a28"}
        s["imperial"]["ink_muted"] = {"group": "iron", "shade_index": 0, "hex": "#3a3a3c"}
        s["imperial"]["accent"] = {"group": "paint", "shade_index": 0, "hex": "#7a2a22"}
        s["imperial"]["metal"] = {"group": "brass", "shade_index": 1, "hex": "#9a7632"}

    sdir, cdir, pal = _build_fixture(tmp_path, mutate=bad_shades)
    rc, data, _ = _run(sdir, cdir, pal, tmp_path)
    assert rc == 1
    e04 = [f for f in data["findings"] if f["code"] == "E04"]
    assert any(f["skin"] == "hearthfolk" and "shade_index" in f["message"] or "black[0]" in f["message"] for f in e04)
    assert any(f["skin"] == "imperial" and "none of its own culture palette groups" in f["message"] for f in e04)


def test_accent_contrast_warning_vs_error_and_nonstrict(tmp_path):
    # madder[0] #a8402e on linen[0] #e2d6ba -> 4.24:1 (W03 warning, not E05)
    # whitewash[1] #e2d8c4 on whitewash[0] #ece4d2 -> 1.12:1 (E05 error)
    def accent_cr(c, s):
        s["hearthfolk"]["accent"] = {"group": "madder", "shade_index": 0, "hex": "#a8402e"}
        s["imperial"]["accent"] = {"group": "whitewash", "shade_index": 1, "hex": "#e2d8c4"}

    sdir, cdir, pal = _build_fixture(tmp_path, mutate=accent_cr)
    rc_strict, data, _ = _run(sdir, cdir, pal, tmp_path, strict=True)
    assert rc_strict == 1
    assert any(f["code"] == "W03" and f["skin"] == "hearthfolk" for f in data["findings"])
    assert any(f["code"] == "E05" and f["skin"] == "imperial" for f in data["findings"])
    # Without --strict, exit code is 0 even when errors exist
    rc_lenient, _, _ = _run(sdir, cdir, pal, tmp_path, strict=False)
    assert rc_lenient == 0


def test_autodetect_palette_on_real_repo():
    skins_dir = os.path.join(REPO, "data", "themes", "fantasy", "ui")
    cultures_dir = os.path.join(REPO, "data", "cultures")
    rc = usl.main(["--skins", skins_dir, "--cultures", cultures_dir, "--strict"])
    assert rc == 0

