"""The trims of the older files are what the files say, and put the kinds in the order of the mix."""
import json
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import trim as t  # noqa: E402

TABLE = json.loads(t.MIX.read_text(encoding="utf-8"))["trim_db"]


def test_the_table_is_fresh():
    r = subprocess.run([sys.executable, "-B", str(Path(t.__file__)), "--check"], capture_output=True, text=True, check=False)
    assert r.returncode == 0, r.stdout


def test_planted_a_changed_file_is_seen(monkeypatch, capsys):
    real = t.table()
    monkeypatch.setattr(t, "table", lambda: real | {"ui_coin_clink": 0.0})
    monkeypatch.setattr(sys, "argv", ["trim.py", "--check"])
    assert t.main() == 1 and "ui_coin_clink" in capsys.readouterr().out


def test_a_trim_never_clips_and_never_leaps():
    assert t.trim("ui_x", -12.8, -1.0) == -13.2
    assert t.trim("door_x", -40.0, -6.0) == 5.0           # its peak stops it
    assert t.trim("door_x", -40.0, -0.5) == 0.0           # no room above it: left alone, not turned down
    assert t.trim("step_wood_3", -70.0, -52.0) == t.MOST
    assert t.trim("hit_x", -19.9, -3.0) == 0.0 and t.trim("nobody_knows", -5.0, 0.0) == 0.0


def test_the_order_of_importance():
    level = json.loads((t.ROOT / "game/tools/audio/file_levels.json").read_text(encoding="utf-8"))["lufs"]
    at = {n: level[f"{n}.mp3"] + TABLE.get(n, 0.0) for n in ("hit_flesh", "wpn_swing_blade", "ui_coin_clink", "spell_cold_cast") if f"{n}.mp3" in level}
    assert at["spell_cold_cast"] > at["hit_flesh"] - 3 > at["wpn_swing_blade"] > at["ui_coin_clink"] - 0.5
