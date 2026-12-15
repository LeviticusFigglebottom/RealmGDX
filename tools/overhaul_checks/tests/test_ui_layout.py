"""Tests for ui_layout.py: the static GDScript scan and the runtime probe evaluator."""
from __future__ import annotations

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _overhaul_load import REPO, config, load, write  # noqa: E402

ui = load("ui_layout")
oc = load("overhaul_common")


def scan(tmp_path, text, rel="game/ui/screens/inventory_screen.gd"):
    write(tmp_path, rel, text)
    return ui.static_scan(str(tmp_path), config())


def test_full_rect_panel_is_flagged(tmp_path):
    s = scan(tmp_path, "extends Control\nfunc _b():\n\tvar _frame := PanelContainer.new()\n"
                       "\t_frame.set_anchors_preset(Control.PRESET_FULL_RECT)\n")
    assert len(s["full_rect"]) == 1 and "inventory_screen.gd:4" in s["full_rect"][0]


def test_full_rect_layout_container_and_allowed_names_pass(tmp_path):
    s = scan(tmp_path, "extends Control\nfunc _b():\n\tvar m := MarginContainer.new()\n"
                       "\tm.set_anchors_preset(Control.PRESET_FULL_RECT)\n\tvar dimmer := ColorRect.new()\n"
                       "\tdimmer.set_anchors_preset(Control.PRESET_FULL_RECT)\n")
    assert s["full_rect"] == [] and s["full_rect_allowed"] == 1


def test_allowed_file_and_ok_marker(tmp_path):
    s = scan(tmp_path, "extends Panel\nfunc _b():\n\tset_anchors_preset(Control.PRESET_FULL_RECT)\n",
             rel="game/ui/screens/journal_screen.gd")
    assert s["full_rect"] == []
    s = scan(tmp_path, "extends Panel\nfunc _b():\n\tset_anchors_preset(PRESET_FULL_RECT)  # overhaul-ok: modal\n",
             rel="game/ui/screens/shop.gd")
    assert s["full_rect"] == []


def test_self_full_rect_uses_extends(tmp_path):
    s = scan(tmp_path, "extends ColorRect\nfunc _b():\n\tset_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)\n",
             rel="game/ui/screens/shop.gd")
    assert len(s["full_rect"]) == 1


def test_rotated_text(tmp_path):
    s = scan(tmp_path, "extends Control\nfunc _b():\n\tvar t := Label.new()\n\tt.rotation = 0.05\n"
                       "\tvar u := Label.new()\n\tu.rotation = 0.0\n\tvar p := Panel.new()\n\tp.rotation = 0.1\n")
    assert len(s["rotated_text"]) == 1 and "t (Label)" in s["rotated_text"][0]


def test_autowrap_in_hbox_without_width(tmp_path):
    s = scan(tmp_path, "extends Control\nfunc _b():\n\tvar row := HBoxContainer.new()\n\tvar l := Label.new()\n"
                       "\tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART\n\trow.add_child(l)\n")
    assert len(s["autowrap"]) == 1


def test_autowrap_bounded_or_in_vbox_passes(tmp_path):
    s = scan(tmp_path, "extends Control\nfunc _b():\n\tvar row := HBoxContainer.new()\n\tvar l := Label.new()\n"
                       "\tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART\n\tl.custom_minimum_size = Vector2(300, 0)\n"
                       "\trow.add_child(l)\n\tvar col := VBoxContainer.new()\n\tvar k := Label.new()\n"
                       "\tk.autowrap_mode = TextServer.AUTOWRAP_WORD\n\tcol.add_child(k)\n")
    assert s["autowrap"] == []


def run_probe(tmp_path, runs):
    p = tmp_path / "ui_layout.json"
    p.write_text(json.dumps({"runs": runs}))
    return str(p)


def full_runs(controls=(), bark=None):
    out = []
    for w, h in config()["ui_layout"]["resolutions"]:
        r = {"resolution": [w, h], "screen": "hud", "controls": list(controls)}
        if (w, h) == (1920, 1080) and bark:
            r["bark"] = bark
        out.append(r)
    return out


def ctl(path, rect, cls="Panel", rot=0.0):
    return {"path": path, "class": cls, "rect": rect, "rotation": rot, "text": ""}


def test_probe_clean_passes(tmp_path):
    runs = full_runs([ctl("/root/Hud/A", [40, 40, 200, 100]), ctl("/root/Hud/B", [300, 40, 200, 100])],
                     bark={"rect": [600, 900, 500, 30], "lines": 1})
    assert ui.evaluate_probe(json.load(open(run_probe(tmp_path, runs))), config()) == []


def test_probe_edge_overlap_rotation_cover_bark(tmp_path):
    runs = full_runs([ctl("/root/Hud/A", [5, 40, 200, 100]),
                      ctl("/root/Hud/B", [100, 40, 200, 100]),
                      ctl("/root/Hud/L", [400, 400, 100, 20], cls="Label", rot=0.1),
                      ctl("/root/Hud/Inventory", [0, 0, 4000, 4000])],
                     bark={"rect": [600, 900, 120, 90], "lines": 3})
    f = ui.evaluate_probe({"runs": runs}, config())
    text = "\n".join(f)
    assert "within 20 px" in text and "overlap" in text and "rotated" in text
    assert "covers the whole screen" in text and "bark shows on 3 lines" in text


def test_probe_missing_resolution(tmp_path):
    f = ui.evaluate_probe({"runs": full_runs()[:1]}, config())
    assert any("not probed" in x for x in f)


def test_run_status_needs_pc_or_fail(tmp_path):
    write(tmp_path, "game/ui/a.gd", "extends Control\n")
    assert ui.run(str(tmp_path), config()).status == oc.NEEDS_PC
    p = run_probe(tmp_path, full_runs([ctl("/root/Hud/A", [40, 40, 200, 100])]))
    assert ui.run(str(tmp_path), config(), p).status == oc.PASS


def test_repo_static_scan_runs():
    r = ui.run(REPO, config())
    assert r.metrics["files_scanned"] > 0
