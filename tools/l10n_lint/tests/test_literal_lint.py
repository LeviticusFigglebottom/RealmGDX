"""Unit tests for tools/l10n_lint/literal_lint.py (A79: no player's words as literals in code)."""
from __future__ import annotations

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL_DIR = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(TOOL_DIR))
if TOOL_DIR not in sys.path:
    sys.path.insert(0, TOOL_DIR)

import literal_lint as ll  # noqa: E402


def _found(src, rel="game/scenes/x.gd"):
    return [v for _ln, v, *_ in ll.findings(rel, src)]


def test_planted_literals_are_found():
    src = ('func f() -> void:\n'
           '\tlbl.text = "Back"\n'
           '\tshow_toast("The door is barred.")\n'
           '\thud.set_prompt("[@interact] Open %s" % door)\n'
           '\tb.tooltip_text = ("Sell it" if mine else "Buy it")\n'
           '\topt.add_item("Every subject")\n')
    want = ["Back", "The door is barred.", "[@interact] Open %s", "Sell it", "Buy it", "Every subject"]
    assert _found(src) == want
    assert _found(src, "game/world/x.gd") == want          # a line shown counts in every folder
    assert _found('var t := ["Low road", "x"]\n') == ["Low road"]
    assert _found('var t := ["Low road", "x"]\n', "game/world/x.gd") == []      # plain words: menus and scenes only


def test_what_no_player_reads_is_left_alone():
    src = ('const L10n := preload("res://ui/kit/screen_words.gd")\n'
           'func f() -> void:\n'
           '\t# lbl.text = "Not Code"\n'
           '\tpush_error("Shop: no such ware %s" % id)\n'
           '\tprint("A line for the log")\n'
           '\t_lap(ms, "who stands")\n'
           '\tlbl.name = "BackButton"\n'
           '\tlbl.text = L10n.w("menu.back")\n'
           '\tif kind == "Low Road" or kind in ["High Road", "Sea Road"]:\n'
           '\t\tpass\n'
           '\tmatch kind:\n'
           '\t\t"Two Words", "Three More Words":\n'
           '\t\t\tpass\n'
           '\tvar row := {"Some Key": 1}\n'
           '\treturn {"ok": false, "error": "no such ware"}\n'
           'func _cmd_help() -> void:\n'
           '\tout.text = "Dev words here"\n')
    assert _found(src) == []


def test_mark_needs_a_reason_and_covers_its_statement():
    assert _found('const A := ["Low Road",\n\t"High Road"]  # l10n: ok (ids of the roads)\n') == ["Low Road"]
    assert _found('const A := [  # l10n: ok (ids of the roads)\n\t"Low Road",\n\t"High Road"]\n') == []
    assert _found('lbl.text = "Low Road"  # l10n: ok\n') == ["Low Road"]


def _tree(tmp, src, base):
    os.makedirs(os.path.join(tmp, "game/scenes"))
    os.makedirs(os.path.join(tmp, "tools/l10n_lint"))
    with open(os.path.join(tmp, "game/scenes/a.gd"), "w", encoding="utf-8") as fh:
        fh.write(src)
    with open(os.path.join(tmp, ll.BASELINE), "w", encoding="utf-8") as fh:
        json.dump({"files": base}, fh)
    return str(tmp)


def test_the_baseline_only_shrinks(tmp_path, capsys):
    root = _tree(tmp_path, 'func f() -> void:\n\tl.text = "One"\n\tl.text = "Two"\n', {"game/scenes/a.gd": 1})
    assert ll.main(["check", "--root", root]) == 1 and "L401" in capsys.readouterr().out
    assert ll.main(["shrink", "--root", root]) == 0          # shrink never raises
    assert json.load(open(os.path.join(root, ll.BASELINE)))["files"] == {"game/scenes/a.gd": 1}
    with open(os.path.join(root, "game/scenes/a.gd"), "w") as fh:
        fh.write("func f() -> void:\n\tpass\n")
    capsys.readouterr()
    assert ll.main(["check", "--root", root]) == 1 and "L402" in capsys.readouterr().out
    assert ll.main(["shrink", "--root", root]) == 0 and ll.main(["check", "--root", root]) == 0


def test_repo_keeps_its_baseline():
    assert ll.main(["check", "--root", REPO]) == 0


def test_a_word_beside_a_number_counts_and_a_bare_marker_does_not():
    assert _found('lbl.text = "%d markers" % n\n') == ["%d markers"]
    assert _found('return "[@interact] %s" % words\n') == []
