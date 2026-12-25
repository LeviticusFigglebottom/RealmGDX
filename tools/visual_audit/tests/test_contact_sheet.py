"""Tests for tools/visual_audit/contact_sheet.py.

Each test writes small real PNGs into tmp_path. No conftest.py on purpose:
other tools' conftest files clash in one pytest run.
"""
import json
import os
import struct
import sys
import zlib

import pytest

TOOL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if TOOL not in sys.path:
    sys.path.insert(0, TOOL)

import contact_sheet as cs  # noqa: E402

SMALL = {
    "version": 1,
    "file_pattern": "{id}{part}_{slug}_{w}x{h}.png",
    "resolutions": [[32, 18], [42, 18]],
    "shots": [
        {"id": "01", "slug": "title", "title": "Title", "frame": "f", "criteria": "c | pipe", "gates": ["ui_layout"]},
        {"id": "02", "slug": "pause", "title": "Pause", "frame": "f", "criteria": "c",
         "parts": ["a_column", "b_settings"], "extra_resolutions": [[16, 9]]},
    ],
}


def png(path, w, h, seed=0):
    """A valid RGB PNG whose pixels depend on seed, so files differ."""
    raw = b"".join(b"\x00" + bytes(((x + y + seed) % 256) for x in range(w) for _ in range(3)) for y in range(h))

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    body = cs.PNG_SIG + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    body += chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(body)


def fill(folder, manifest, skip=()):
    for n, e in enumerate(cs.expected_files(manifest)):
        if e.name not in skip:
            png(os.path.join(folder, e.name), e.width, e.height, seed=n)


def test_real_manifest_is_the_12_shot_list():
    m = cs.load_manifest()
    assert [s["id"] for s in m["shots"]] == [f"{i:02d}" for i in range(1, 13)]
    names = [e.name for e in cs.expected_files(m)]
    assert len(names) == len(set(names))
    assert "01_title_1920x1080.png" in names
    assert "04a_turnaround_front_2560x1080.png" in names
    assert "03_hud_caption_1280x720.png" in names
    for s in m["shots"]:
        assert s["scene"].startswith("res://scenes/")
        assert s["criteria"] and s["frame"] and s["gates"]


def test_real_manifest_scenes_exist():
    # res:// is the Godot project root, game/ (game/project.godot).
    game = os.path.join(os.path.dirname(os.path.dirname(TOOL)), "game")
    for s in cs.load_manifest()["shots"]:
        assert os.path.isfile(os.path.join(game, s["scene"][len("res://"):])), s["scene"]


def test_expected_names_and_extra_resolution():
    names = [e.name for e in cs.expected_files(SMALL)]
    assert names == [
        "01_title_32x18.png", "01_title_42x18.png",
        "02a_pause_column_32x18.png", "02a_pause_column_42x18.png", "02a_pause_column_16x9.png",
        "02b_pause_settings_32x18.png", "02b_pause_settings_42x18.png", "02b_pause_settings_16x9.png",
    ]


def test_check_all_present(tmp_path):
    fill(tmp_path, SMALL)
    rep = cs.check(str(tmp_path), SMALL, min_bytes=0)
    assert rep.ok and rep.found == 8
    assert not rep.duplicates and not rep.unexpected


def test_check_missing_wrong_size_not_png(tmp_path):
    fill(tmp_path, SMALL, skip={"01_title_42x18.png"})
    png(tmp_path / "02a_pause_column_32x18.png", 30, 18)
    (tmp_path / "02b_pause_settings_16x9.png").write_bytes(b"not a png at all, just text bytes")
    rep = cs.check(str(tmp_path), SMALL, min_bytes=0)
    assert not rep.ok
    assert rep.missing == ["01_title_42x18.png"]
    assert rep.wrong_size == ["02a_pause_column_32x18.png: 30x18, expected 32x18"]
    assert rep.not_png == ["02b_pause_settings_16x9.png"]
    text = cs.format_report(rep, 8)
    assert text.endswith("FAIL") and "Missing (1)" in text


def test_warnings_do_not_fail(tmp_path):
    fill(tmp_path, SMALL)
    a, b = tmp_path / "01_title_32x18.png", tmp_path / "02a_pause_column_32x18.png"
    b.write_bytes(a.read_bytes())
    png(tmp_path / "99_extra_32x18.png", 32, 18)
    rep = cs.check(str(tmp_path), SMALL, min_bytes=10_000)
    assert rep.ok
    assert len(rep.small) == 8
    assert rep.duplicates == ["01_title_32x18.png = 02a_pause_column_32x18.png"]
    assert rep.unexpected == ["99_extra_32x18.png"]


def test_sheet_with_before(tmp_path):
    now, before, out = tmp_path / "after", tmp_path / "base", tmp_path / "out" / "sheet.html"
    now.mkdir(); before.mkdir(); out.parent.mkdir()
    fill(now, SMALL)
    fill(before, SMALL, skip={"01_title_32x18.png"})
    cs.build_sheet(str(now), SMALL, str(out), str(before))
    page = out.read_text(encoding="utf-8")
    assert page.count("<section>") == 2
    assert 'src="../after/01_title_32x18.png"' in page
    assert 'src="../base/02a_pause_column_16x9.png"' in page
    assert page.count("missing</div>") == 1
    assert "c | pipe" in page and "Gates: ui_layout" in page


def test_table(tmp_path):
    fill(tmp_path, SMALL, skip={"02b_pause_settings_42x18.png"})
    table = cs.markdown_table(str(tmp_path), SMALL, link_prefix="captures/")
    lines = table.splitlines()
    assert lines[0].startswith("| Shot | What it must show | Gates | 32×18 | 42×18 |")
    assert "c / pipe" in lines[2]
    assert "[01](captures/01_title_32x18.png)" in lines[2]
    assert "(1 missing)" in lines[3]


def test_cli(tmp_path, capsys):
    mpath = tmp_path / "m.json"
    mpath.write_text(json.dumps(SMALL))
    shots = tmp_path / "shots"; shots.mkdir()
    assert cs.main(["--manifest", str(mpath), "check", str(shots)]) == 1
    fill(shots, SMALL)
    assert cs.main(["--manifest", str(mpath), "check", str(shots), "--min-bytes", "0"]) == 0
    assert capsys.readouterr().out.strip().endswith("OK")
    assert cs.main(["--manifest", str(mpath), "list"]) == 0
    assert len(capsys.readouterr().out.split()) == 8


def test_repeated_id_rejected(tmp_path):
    bad = dict(SMALL, shots=[SMALL["shots"][0], SMALL["shots"][0]])
    p = tmp_path / "bad.json"
    p.write_text(json.dumps(bad))
    with pytest.raises(ValueError):
        cs.load_manifest(str(p))
