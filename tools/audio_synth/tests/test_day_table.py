"""day_table.py on made-up logs: every sample has its row, what lies outside is told by the exit code, the picture is drawn."""
from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import day_table  # noqa: E402


def _logs(folder: Path, outside: list[str]) -> Path:
    folder.mkdir()
    for place in ("square", "wood", "under", "site"):
        for hour in (0, 6, 12):
            m = {"gap_s": 7.5, "rest_s": 7.5, "bare": 0.5, "events_min": 9.0, "at_once": 5, "at_once_top": 6, "front": 2, "front_top": 3, "music": 0.2, "starts": {}}
            doc = {"place": place, "hour": float(hour), "measured": m, "outside": outside if place == "wood" and hour == 6 else [], "trace": []}
            (folder / f"heard_round3_{place}_{hour:02d}.json").write_text(json.dumps(doc), encoding="utf-8")
    (folder / "heard_round3_wood_0-6-12_scenes.json").write_text("[]", encoding="utf-8")      # the recording's marks are no sample
    return folder


def test_a_row_for_every_sample_and_the_picture(tmp_path, capsys):
    a, b = _logs(tmp_path / "a", ["dead: 60.0 s without an event (at most 14)"]), _logs(tmp_path / "b", [])
    png, md = tmp_path / "x.png", tmp_path / "x.md"
    assert day_table.main([str(a), str(b), "--names", "before,after", "--png", str(png), "--md", str(md)]) == 0
    out = capsys.readouterr().out
    assert out.count("| the square |") == 6 and out.count("dead: 60.0 s") == 1 and md.read_text(encoding="utf-8") in out
    assert png.stat().st_size > 10000


def test_planted_a_dead_hour_in_the_last_folder_is_told(tmp_path):
    a = _logs(tmp_path / "a", ["dead: 60.0 s without an event (at most 14)"])
    assert day_table.main([str(a)]) == 1


def test_an_empty_folder_is_no_success(tmp_path):
    (tmp_path / "e").mkdir()
    assert day_table.main([str(tmp_path / "e")]) == 2
