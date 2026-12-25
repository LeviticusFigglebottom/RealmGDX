from conftest import FIX_BIOMES, FIX_REF

from bsheets.claims import COLOURS, check_all
from bsheets.colour import hex_to_lab, lab_to_lch
from bsheets.model import load_biomes


def _status(results):
    return {r.phrase: r.status for r in results}


def test_colour_lexicon_on_sample_shades():
    def is_(word, h):
        return COLOURS[word](*lab_to_lch(hex_to_lab(h)))
    assert is_("pink", "#f4c8d8") and is_("blue", "#2a4ac8") and is_("teal", "#2ab8c8")
    assert is_("orange", "#ff7424") and is_("violet", "#6a3a8a") and is_("green", "#4a7a2a")
    assert is_("white", "#f4f6fa") and is_("black", "#0e0c12") and is_("gold", "#d8a828")
    assert not is_("pink", "#2a4ac8") and not is_("white", "#808080")


def test_claims_pass_and_fail():
    bs, _ = load_biomes(FIX_BIOMES, FIX_REF)
    c = check_all(bs)
    assert _status(c["cinder"]) == {"black": "pass", "orange glow": "pass", "nothing burns": "pass"}
    copy = _status(c["meadow_copy"])
    assert copy["pink"] == "fail"           # no pink shade anywhere
    assert copy["no plants"] == "fail"      # it has an oak and a hedge
    meadow = _status(c["meadow"])
    assert meadow["green"] == "pass"
