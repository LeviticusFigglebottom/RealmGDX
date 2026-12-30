"""B8 modding kit: the worked example pack (examples/heathland_kit) lints clean, a second pack that touches the same
rows is reported as a conflict, and planted faults are caught (docs/MODDING.md sections 5 to 7)."""
import json
import os
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.dirname(HERE)
KIT = os.path.join(TOOL, "examples", "heathland_kit")
LINT = os.path.join(TOOL, "mod_lint.py")

# The six kinds the kit adds, as (file, collection, row id).
SIX = [
    ("biomes/_index.json", "biomes", "ember_heath"),
    ("cultures/_index.json", "cultures", "heathkin"),
    ("structures/types/rural.json", "types", "peat_shed"),
    ("quests/errands.json", "errands", "peat_for_the_hearth"),
    ("monsters/loot.json", "items", "heath_charm"),
    ("magic/spells.json", "spells", "peat_spark"),
]


def run(args, tmp_path, name="rep"):
    out = tmp_path / (name + ".json")
    p = subprocess.run([sys.executable, "-I", "-B", LINT, *args, "--json", str(out)], capture_output=True, text=True)
    rep = json.loads(out.read_text(encoding="utf-8")) if out.exists() else {}
    return p.returncode, p.stdout + p.stderr, rep


def copy_kit(tmp_path, pid="heathland_kit"):
    dst = tmp_path / pid
    shutil.copytree(KIT, dst)
    return dst


def write(path, doc):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(doc) if not isinstance(doc, str) else doc, encoding="utf-8")


def test_kit_lints_clean_and_adds_the_six_kinds(tmp_path):
    code, text, rep = run([KIT, "--strict"], tmp_path)
    assert code == 0, text
    assert "0 errors, 0 warnings, 0 conflicts between packs" in text
    for rel, coll, rid in SIX:
        assert any(line.strip().startswith(("add ", "add\t")) and rid in line for line in text.splitlines()), (rel, rid, text)
    assert "add file" in text and "biomes/ember_heath.json" in text and "cultures/heathkin.json" in text


def test_a_second_pack_on_the_same_rows_is_a_conflict(tmp_path):
    rival = tmp_path / "rival_kit"
    write(rival / "pack.json", {"format": "realm-pack/1", "id": "rival_kit", "name": "Rival", "version": "1.0.0", "priority": 200})
    write(rival / "data" / "magic" / "spells.json", {"spells": [{"id": "peat_spark", "will_cost": 5}]})
    write(rival / "data" / "quests" / "errands.json", {"errands": [{"id": "peat_for_the_hearth", "days": 2}]})
    code, text, rep = run([KIT, str(rival)], tmp_path)
    assert code == 0, text                                   # a conflict is reported, not refused: the later pack wins
    assert "Conflicts between packs (2)" in text, text
    block = text.split("Conflicts between packs")[1].split("Rejected")[0]
    assert "peat_spark" in block and "peat_for_the_hearth" in block and "pack:rival_kit" in block and "pack:heathland_kit" in block
    # Load order is priority, not the order given: swapping the arguments gives the same winner.
    code2, text2, _ = run([str(rival), KIT], tmp_path, "rep2")
    assert text2.split("Conflicts between packs")[1].split("Rejected")[0] == block


def test_planted_bad_manifest_is_refused(tmp_path):
    kit = copy_kit(tmp_path)
    write(kit / "pack.json", {"format": "realm-pack/9", "id": "heathland_kit", "name": "Heathland kit"})
    code, text, _ = run([str(kit)], tmp_path)
    assert code != 0 and "pack.json" in text, text


def test_planted_unknown_manifest_field_fails_strict(tmp_path):
    kit = copy_kit(tmp_path)
    m = json.loads((kit / "pack.json").read_text(encoding="utf-8"))
    m["run_on_load"] = "yes"
    write(kit / "pack.json", m)
    code, text, _ = run([str(kit), "--strict"], tmp_path)
    assert code != 0 and "unknown key 'run_on_load'" in text, text


def test_planted_code_file_is_refused(tmp_path):
    kit = copy_kit(tmp_path)
    write(kit / "data" / "quests" / "errand_logic.gd", "extends Node\n")
    code, text, _ = run([str(kit)], tmp_path)
    assert code != 0 and "errand_logic.gd" in text, text


def test_planted_id_mismatch_is_refused(tmp_path):
    kit = copy_kit(tmp_path, "heath_kit_copy")              # folder name differs from the manifest id
    code, text, _ = run([str(kit)], tmp_path)
    assert code != 0 and "heath_kit_copy" in text, text


def test_planted_row_missing_required_key_is_refused(tmp_path):
    kit = copy_kit(tmp_path)
    write(kit / "data" / "quests" / "errands.json", {"errands": [{"id": "no_reward", "title": "x", "objective": "y", "goal": {}}]})
    code, text, _ = run([str(kit)], tmp_path)
    assert code != 0 and "reward" in text, text


def test_kit_adds_a_world_preset_and_planted_change_of_the_games_own_is_refused(tmp_path):
    """V173: config/ is closed to packs but for new files in config/presets/."""
    code, text, _ = run([KIT, "--strict"], tmp_path)
    assert code == 0 and "config/presets/burnt_moors.json" in text, text
    kit = copy_kit(tmp_path)
    with open(os.path.join(KIT, "data", "config", "presets", "burnt_moors.json"), encoding="utf-8") as f:
        doc = json.load(f)
    write(kit / "data" / "config" / "presets" / "dark_age.json", dict(doc, id="dark_age"))
    write(kit / "data" / "config" / "schema.json", {})
    code, text, _ = run([str(kit), "--strict"], tmp_path, "rep2")
    assert code != 0, text
    assert "the game's own and stays as it is" in text and "config is closed to packs" in text, text


def test_kit_brings_a_story_and_a_kind_of_dungeon(tmp_path):
    """V177, V176: both are new files and rows; a row that is not shaped like the game's own is refused (planted)."""
    code, text, _ = run([KIT, "--strict"], tmp_path)
    assert code == 0 and "stories/lines/last_dry_peat.json" in text and "peat_cutting" in text, text
    kit = copy_kit(tmp_path)
    p = kit / "data" / "themes" / "fantasy" / "dungeons" / "kinds.json"
    doc = json.loads(p.read_text(encoding="utf-8"))
    doc["kinds"]["peat_cutting"]["pitch"] = "wide"
    write(p, doc)
    code, text, _ = run([str(kit), "--strict"], tmp_path, "bad")
    assert code != 0 and "pitch" in text, text


def test_kit_brings_a_kind_of_beast(tmp_path):
    """Its row, its way of living, its lair, its body and the land it lives in; a beast without its body is told of (planted)."""
    code, text, _ = run([KIT, "--strict"], tmp_path)
    assert code == 0 and "creatures/smoulderback.json" in text and "smoulder_bed" in text and "heath_smoulderer" in text, text
    kit = copy_kit(tmp_path)
    (kit / "data" / "creatures" / "smoulderback.json").unlink()
    code, text, _ = run([str(kit), "--strict"], tmp_path, "bodiless")
    assert code != 0 and "nobody will ever meet it" in text, text
