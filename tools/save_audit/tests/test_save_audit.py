"""Tests for the save-format audit (tools/save_audit/save_audit.py)."""
import json
import os
import sys

import pytest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, os.pardir))
import save_audit as SA  # noqa: E402

REPO = os.path.abspath(os.path.join(HERE, os.pardir, os.pardir, os.pardir))

FILES = {
    # a spike session: JSON text, hex64 tags, checksum, version, slot keys
    "spikes/m9_demo/core/demo_session.gd": '''extends RefCounted
const FORMAT_VERSION := 1
const HEX64_TAG := "$i64"

func to_dict() -> Dictionary:
\tvar d := {"format": "demo", "version": FORMAT_VERSION, "slots": _slots}
\td["state_hash_hex"] = _Rng.to_hex64(_Rng.hash_variant(d))
\treturn d


func save_json() -> String:
\treturn JSON.stringify(to_dict(), "  ", true)


func load_json(raw: String) -> Dictionary:
\tvar s := "# not a comment"
\treturn from_dict(JSON.parse_string(raw))


static func from_dict(d: Variant) -> Dictionary:
\treturn {"ok": d is Dictionary}


func helper() -> void:
\tpass
''',
    # a plain dict with no guard: unsafe ints, no version, no checksum
    "game/people/memo.gd": '''extends RefCounted

func to_dict() -> Dictionary:
\treturn {"id": id, "said": said}
''',
    # file sinks with arbitrary function names
    "game/tools/report.gd": '''extends SceneTree

func _initialize() -> void:
\tvar text := "a
b"
\tvar f := FileAccess.open("user://out.txt", FileAccess.WRITE)
\tf.store_string(text)
''',
    "game/scenes/prefs.gd": '''extends RefCounted

func persist() -> void:
\tvar cf := ConfigFile.new()
\tcf.set_value("prefs", "slot", player_slot)
\tcf.save("user://p.cfg")


func not_a_sink() -> void:
\tprefs.save()
''',
    "game/matter/table.gd": '''extends RefCounted
const VERSION := 1

func pack() -> PackedByteArray:
\treturn var_to_bytes({v = VERSION, rows = rows})
''',
    # skipped: tests and .godot
    "spikes/m9_demo/tests/test_demo.gd": "func to_dict() -> Dictionary:\n\treturn {}\n",
    "game/.godot/cache.gd": "func save() -> void:\n\tpass\n",
    # C++ saver
    "chronicle/src/save.cpp": '''#include "chronicle.h"
std::vector<u8> Chronicle::save_bytes() const {
    Out o; o.v(SAVE_FORMAT);
    for (auto& d : kChunks) { o.v(crc32(c.b.data(), c.b.size())); }
    return o.b;
}
bool Chronicle::save(const std::string& path) const;
bool Chronicle::save(const std::string& path) const {
    FILE* f = std::fopen(path.c_str(), "wb");
    return f != nullptr;
}
static int helper() { return 1; }
''',
}


def make_tree(root, files=None):
    for rel, text in (files or FILES).items():
        p = os.path.join(root, rel)
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "w", encoding="utf-8", newline="") as f:
            f.write(text)
    return root


def by_id(eps):
    return {e.id: e for e in eps}


# ------------------------------------------------------------------------------------------ scanning
def test_scan_finds_named_and_sink_entry_points(tmp_path):
    eps = by_id(SA.scan(make_tree(str(tmp_path))))
    assert set(eps) == {
        "spikes/m9_demo/core/demo_session.gd::to_dict",
        "spikes/m9_demo/core/demo_session.gd::save_json",
        "spikes/m9_demo/core/demo_session.gd::load_json",
        "spikes/m9_demo/core/demo_session.gd::from_dict",
        "game/people/memo.gd::to_dict",
        "game/tools/report.gd::_initialize",
        "game/scenes/prefs.gd::persist",
        "game/matter/table.gd::pack",
        "chronicle/src/save.cpp::save_bytes",
        "chronicle/src/save.cpp::save",
    }
    assert eps["game/tools/report.gd::_initialize"].triggers == ["FileAccess.write"]
    assert eps["game/scenes/prefs.gd::persist"].triggers == ["ConfigFile.save"]
    assert eps["game/matter/table.gd::pack"].triggers == ["var_to_bytes"]


def test_classification(tmp_path):
    eps = by_id(SA.scan(make_tree(str(tmp_path))))
    td = eps["spikes/m9_demo/core/demo_session.gd::to_dict"]
    assert (td.format, td.checksum, td.slot_keyed, td.int64, td.version, td.direction) == \
           ("dict", "hash64", "yes", "hex64-string", "yes", "write")
    sj = eps["spikes/m9_demo/core/demo_session.gd::save_json"]
    assert sj.format == "json-text" and sj.checksum == "hash64 (file)" and sj.version == "file"
    assert sj.int64 == "hex64-tag (file)"
    assert eps["spikes/m9_demo/core/demo_session.gd::from_dict"].direction == "read"
    memo = eps["game/people/memo.gd::to_dict"]
    assert (memo.format, memo.checksum, memo.int64, memo.version) == \
           ("dict", "none", "json-number (unsafe > 2^53)", "no")
    assert eps["game/scenes/prefs.gd::persist"].format == "configfile"
    assert eps["game/matter/table.gd::pack"].format == "godot-variant-binary"
    assert eps["game/matter/table.gd::pack"].int64 == "native-binary"
    assert eps["game/tools/report.gd::_initialize"].format == "text"
    cpp = eps["chronicle/src/save.cpp::save_bytes"]
    assert (cpp.lang, cpp.format, cpp.checksum, cpp.version) == ("cpp", "rlmsave-binary", "crc32", "yes")
    assert eps["chronicle/src/save.cpp::save"].line == 8      # the definition, not the declaration


def test_multiline_string_does_not_end_function(tmp_path):
    eps = by_id(SA.scan(make_tree(str(tmp_path))))
    assert "game/tools/report.gd::<top>" not in eps
    assert eps["game/tools/report.gd::_initialize"].line == 3


def test_no_cpp_flag(tmp_path):
    eps = SA.scan(make_tree(str(tmp_path)), include_cpp=False)
    assert not any(e.lang == "cpp" for e in eps)


# ------------------------------------------------------------------------------------------ mapping / --check
MAP_OK = """# doc

<!-- save-audit:map:begin -->
| Entry point | Chunk | Scope | Note |
|---|---|---|---|
| `spikes/m9_demo/core/demo_session.gd` | `CRIM` | mixed | spike |
| `spikes/m9_demo/core/demo_session.gd::save_json` | `ENVELOPE` | - | composite |
| `game/people/memo.gd` | `PLYR` | slot | |
| `game/tools/*.gd` | `none:tooling` | - | |
| `game/scenes/prefs.gd` | `none:client-prefs` | - | |
| `game/matter/table.gd::pack` | `BUBL/BLAM` | world | |
| `chronicle/src/save.cpp` | `ENVELOPE` | - | |
<!-- save-audit:map:end -->
"""


def run_check(tmp_path, doc_text, capsys):
    root = make_tree(str(tmp_path / "repo"))
    doc = tmp_path / "SAVES.md"
    doc.write_text(doc_text, encoding="utf-8")
    rc = SA.main(["--root", root, "--check", str(doc), "--quiet"])
    return rc, capsys.readouterr().out


def test_check_passes_when_everything_is_mapped(tmp_path, capsys):
    rc, out = run_check(tmp_path, MAP_OK, capsys)
    assert rc == 0, out
    assert "--check OK: 10 entry points" in out


def test_specific_row_beats_file_row(tmp_path):
    eps = SA.scan(make_tree(str(tmp_path)))
    rows, errs = SA.parse_map(MAP_OK)
    assert not errs
    resolved, problems = SA.check_mapping(eps, rows)
    assert problems == []
    assert resolved["spikes/m9_demo/core/demo_session.gd::save_json"].chunk == "ENVELOPE"
    assert resolved["spikes/m9_demo/core/demo_session.gd::to_dict"].chunk == "CRIM"
    assert resolved["game/tools/report.gd::_initialize"].chunk == "none:tooling"


def test_check_fails_on_unmapped_entry_point(tmp_path, capsys):
    rc, out = run_check(tmp_path, MAP_OK.replace("| `game/people/memo.gd` | `PLYR` | slot | |\n", ""), capsys)
    assert rc == 1
    assert "UNMAPPED entry point: game/people/memo.gd::to_dict" in out


def test_check_fails_on_stale_row(tmp_path, capsys):
    stale = MAP_OK.replace("<!-- save-audit:map:end -->",
                           "| `spikes/gone/core/old.gd::save_json` | `LDGR` | slot | |\n<!-- save-audit:map:end -->")
    rc, out = run_check(tmp_path, stale, capsys)
    assert rc == 1
    assert "STALE mapping row" in out and "spikes/gone/core/old.gd::save_json" in out


@pytest.mark.parametrize("row, msg", [
    ("| `game/people/memo.gd` | `XXXX` | world | |", "unknown chunk"),
    ("| `game/people/memo.gd` | `PLYR` | world | |", "disagrees with the registry scope"),
    ("| `game/people/memo.gd` | `BUBL/NOPE` | world | |", "has no section"),
    ("| `game/people/memo.gd` | `none:because` | - | |", "unknown none: reason"),
    ("| `game/people/memo.gd` | `END_` | world | |", "unknown chunk"),
])
def test_check_rejects_bad_chunk_values(tmp_path, capsys, row, msg):
    rc, out = run_check(tmp_path, MAP_OK.replace("| `game/people/memo.gd` | `PLYR` | slot | |", row), capsys)
    assert rc == 1 and msg in out


def test_check_reports_ambiguous_rows(tmp_path, capsys):
    amb = MAP_OK.replace("<!-- save-audit:map:end -->",
                         "| `game/people/memo.gd` | `LDGR` | slot | |\n<!-- save-audit:map:end -->")
    rc, out = run_check(tmp_path, amb, capsys)
    assert rc == 1 and "AMBIGUOUS mapping for game/people/memo.gd::to_dict" in out


def test_check_requires_markers(tmp_path, capsys):
    rc, out = run_check(tmp_path, "# no table here\n", capsys)
    assert rc == 1 and "markers" in out


def test_glob_semantics():
    rx = SA._glob_rx("spikes/*/world/plans/*.gd")
    assert rx.match("spikes/nav/world/plans/npc_look.gd")
    assert not rx.match("spikes/a/b/world/plans/npc_look.gd")
    assert SA._glob_rx("**/rig_actor.gd").match("spikes/m4_dungeon/actors/rig_actor.gd")


# ------------------------------------------------------------------------------------------ reports
def test_markdown_and_json_reports(tmp_path):
    root = make_tree(str(tmp_path / "repo"))
    md, js = tmp_path / "out" / "r.md", tmp_path / "out" / "r.json"
    assert SA.main(["--root", root, "--out", str(md), "--json", str(js), "--quiet"]) == 0
    doc = json.loads(js.read_text(encoding="utf-8"))
    assert doc["summary"]["entry_points"] == 10
    assert {e["id"] for e in doc["entry_points"]} >= {"game/people/memo.gd::to_dict"}
    text = md.read_text(encoding="utf-8")
    assert "| `game/people/memo.gd::to_dict` |" in text and "json-number (unsafe > 2^53)" in text


def test_cli_errors(tmp_path, capsys):
    with pytest.raises(SystemExit):
        SA.main(["--root", str(tmp_path)])                   # nothing to do
    assert SA.main(["--root", str(tmp_path), "--out", str(tmp_path / "x.md")]) == 2   # no game/ or spikes/


# ------------------------------------------------------------------------------------------ the real repo
@pytest.mark.skipif(not os.path.isfile(os.path.join(REPO, "docs", "SAVES.md")), reason="needs the RealmGDX repo")
def test_real_repo_mapping_is_complete():
    eps = SA.scan(REPO)
    ids = {e.id for e in eps}
    for must in ("spikes/m4_quests/core/valley_save.gd::save_bundle",
                 "spikes/m7_progression/progression/progression_world.gd::save_json",
                 "game/scenes/inn/player_prefs.gd::save",
                 "chronicle/src/save.cpp::save_bytes"):
        assert must in ids
    eps_by = {e.id: e for e in eps}
    vs = eps_by["spikes/m4_quests/core/valley_save.gd::save_bundle"]
    assert (vs.format, vs.checksum) == ("json+rlmsave-bundle", "sha256")
    assert eps_by["chronicle/src/save.cpp::save_bytes"].checksum == "crc32"
    with open(os.path.join(REPO, "docs", "SAVES.md"), encoding="utf-8") as f:
        rows, errs = SA.parse_map(f.read())
    assert errs == []
    _, problems = SA.check_mapping(eps, rows)
    assert problems == []
