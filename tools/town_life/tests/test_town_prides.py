"""H01 to H07 of town_lint: what a country town is proud of, each rule with a planted fault."""
import copy
import importlib.util
import json
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[3]
spec = importlib.util.spec_from_file_location("town_lint", ROOT / "tools/town_life/town_lint.py")
tl = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tl)

DOC = json.loads((tl.THEME / "prides.json").read_text(encoding="utf-8"))
TOP, KINDS = tl.load(tl.THEME)
MODELS = {p["thing"]["model"] for p in DOC["prides"]}
REST = (tl.wild_kinds(), tl.hamlet_matters(tl.THEME), MODELS, tl.sound_cues())


def test_shipped_prides_are_clean():
    assert tl.validate_prides(DOC, TOP, KINDS, *REST) == []


@pytest.mark.parametrize("code,fault", [
    ("H01", lambda d: d["prides"].append(copy.deepcopy(d["prides"][0]))),
    ("H01", lambda d: d.update(prides=[p for p in d["prides"] if p["sort"] != "saint"])),
    ("H02", lambda d: d["prides"][0].update(host=["cathedral"])),
    ("H02", lambda d: d["prides"][0]["needs"].update(weather="wet")),
    ("H03", lambda d: d["prides"][1]["thing"].update(model="no_such_thing")),
    ("H03", lambda d: d["prides"][1].update(sound=["no_such_cue", 0, 1, 1])),
    ("H04", lambda d: d["prides"][2]["acts"][0].pop("minutes")),
    ("H04", lambda d: d["prides"][2]["acts"][0].pop("once_per_day")),
    ("H04", lambda d: next(p for p in d["prides"] if p["id"] == "split_bench")["acts"][0].pop("or")),
    ("H05", lambda d: d["prides"][3]["near"].pop()),
    ("H05", lambda d: d["prides"][3]["say"].__setitem__(0, dict(d["prides"][4]["say"][0]))),
    ("H06", lambda d: d["prides"][5]["wild"].update(poi=["moon"])),
    ("H07", lambda d: d["prides"][5]["thing"].update(body="{king} was here")),
    ("H07", lambda d: d["matters"].pop("black_rye")),
])
def test_planted(code, fault):
    d = copy.deepcopy(DOC)
    fault(d)
    assert code in {f.split(" ")[0] for f in tl.validate_prides(d, TOP, KINDS, *REST)}
