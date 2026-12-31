"""by_chance.py on logs written here: a row that turns is named, one that is always red is not called chance."""
import importlib.util
import pathlib

import pytest

SPEC = importlib.util.spec_from_file_location("by_chance", pathlib.Path(__file__).parents[1] / "by_chance.py")
BC = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(BC)


def runs(folder, *logs):
    for i, (lines, rc) in enumerate(logs):
        (folder / ("%02d_plain.log" % i)).write_text("\n".join(lines) + "\nBY_CHANCE rc=%d seconds=1\n" % rc, encoding="utf-8")
    return BC.report(str(folder))


def test_all_green(tmp_path):
    assert runs(tmp_path, (["PASS A"], 0), (["PASS A"], 0))[0] == 0


@pytest.mark.parametrize("red", ["FAIL A it lands (3.05 m) -- { \"n\": 1 }", "  [FAIL] [A] it lands (3 such)", "CHECK FAIL A it lands"])
def test_a_row_that_turns_is_named(tmp_path, red):
    code, out = runs(tmp_path, ([red], 1), (["PASS A it lands"], 0))
    assert code == 1 and any(l.startswith("TURNS 1 of 2") for l in out)


def test_the_same_row_with_other_figures_is_one_row(tmp_path):
    code, out = runs(tmp_path, (["FAIL A near (3.05 m)"], 1), (["FAIL A near (2.90 m)"], 1))
    assert code == 0 and any(l.startswith("ALWAYS RED 2 of 2") for l in out)


def test_a_cut_run_is_no_verdict(tmp_path):
    code, out = runs(tmp_path, (["PASS A"], 0), (["FAIL A x"], 137))
    assert code == 0 and "cut: 01_plain rc 137" in out


def test_red_without_a_row_still_counts(tmp_path):
    assert runs(tmp_path, (["PASS A"], 0), (["SCRIPT ERROR"], 1))[0] == 1


def test_nothing_to_read(tmp_path):
    assert BC.report(str(tmp_path))[0] == 2
