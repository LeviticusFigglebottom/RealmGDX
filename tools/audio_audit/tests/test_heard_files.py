"""HeardGauge knows the loudness of every sound the game ships, so none is guessed."""
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import heard_files as h  # noqa: E402

KNOWN = json.loads(h.LEVELS.read_text(encoding="utf-8"))["lufs"]


def test_every_file_has_its_loudness():
    assert h.unlisted(KNOWN) == [], "run: python3 tools/audio_audit/heard_files.py levels"


def test_planted_a_new_file_is_missed():
    assert h.unlisted({n: v for n, v in KNOWN.items() if n != "pl_town_night.ogg"}) == ["pl_town_night.ogg"]


def test_the_list_says_what_the_files_are():
    for name in ("pl_town_night.ogg", "sc_home.ogg", "pe_tool_anvil_1.ogg"):
        assert abs(h.level_of(next(f for f in h.files() if f.name == name)) - KNOWN[name]) < 0.2
