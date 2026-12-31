"""Rows that name something that is not there, errands that lose the player money, and what needs the wide country."""
import json
import os
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
TOOL = os.path.join(os.path.dirname(HERE), "mod_lint.py")
EXAMPLES = os.path.join(os.path.dirname(HERE), "examples")
sys.path.insert(0, os.path.dirname(HERE))

from packlib import refs  # noqa: E402
from packlib.spec import Spec  # noqa: E402

DATA = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(HERE))), "data")


def pack(tmp_path, files, pid="unicorns", **manifest):
    root = tmp_path / pid
    for rel, doc in files.items():
        p = root / "data" / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(json.dumps(doc), encoding="utf-8")
    (root / "pack.json").write_text(json.dumps({"format": "realm-pack/1", "id": pid, "name": "Unicorns", "version": "1.0.0",
                                                **manifest}), encoding="utf-8")
    return str(root)


def lint(*args):
    p = subprocess.run([sys.executable, "-I", "-B", TOOL, "--no-datalint", *args], capture_output=True, text=True, encoding="utf-8")
    return p.returncode, p.stdout + p.stderr


def errand(good="timber", count=2, pay=100, **reward):
    return {"errands": [{"id": "e1", "title": "T", "objective": "O", "goal": {"good": good, "count": count},
                         "reward": {"pay": pay, **reward}}]}


def test_an_errand_for_a_good_that_is_not_there_is_refused(tmp_path):
    code, text = lint(pack(tmp_path, {"quests/errands.json": errand("unicorn")}))
    assert code == 1, text
    assert "there is no good 'unicorn' (goal.good); there are: grain, meat_fish, timber" in text


def test_so_are_a_hoard_a_spell_and_an_item(tmp_path):
    code, text = lint(pack(tmp_path, {"quests/errands.json": errand(hoard="horn_hoard")}))
    assert code == 1 and "there is no hoard 'horn_hoard'" in text, text
    code, text = lint(pack(tmp_path, {"quests/errands.json": errand(spell="horn_light")}, "spells"))
    assert code == 1 and "there is no spell 'horn_light'" in text, text
    loot = {"hoards": {"horns": {"rolls": [1, 1], "table": [{"item": "unicorn", "weight": 1, "count": [1, 1]}], "doc": "d"}}}
    code, text = lint(pack(tmp_path, {"monsters/loot.json": loot}, "loot"))
    assert code == 1 and "there is no item 'unicorn' (table[].item)" in text, text


def test_what_the_pack_itself_brings_is_there(tmp_path):
    loot = {"items": {"unicorn_hair": {"tags": ["luxury"], "value": 3.0, "uses": ["trophy"], "doc": "d", "stack": 1, "unique": True}},
            "hoards": {"horns": {"rolls": [1, 1], "table": [{"item": "unicorn_hair", "weight": 1, "count": [1, 1]}], "doc": "d"}}}
    code, text = lint(pack(tmp_path, {"monsters/loot.json": loot, "quests/errands.json": errand(hoard="horns")}), "--strict")
    assert code == 0, text


def test_a_story_of_the_second_setting_is_held_to_its_goods(tmp_path):
    work = {"works": [{"id": "horn", "giver": "bone_lodge", "title": "A Horn", "need": {"good": "unicorn", "count": 1}, "objective": "o",
                       "ends": [{"id": "horn_in", "at": "bone_lodge", "text": "t", "take": {"unicorn": 1}, "line": "l"}]}]}
    code, text = lint(pack(tmp_path, {"themes/prehistoric/quests/work.json": work}, themes=["prehistoric"]), "--theme", "prehistoric")
    assert code == 1 and "there is no good 'unicorn' (need.good); there are: smoked_meat" in text, text
    offer = {"offers": [{"id": "o1", "give": "flint", "qty": 1, "take": "unicorn"}]}
    code, text = lint(pack(tmp_path, {"themes/prehistoric/economy/exchange.json": offer}, "offers", themes=["prehistoric"]), "--theme", "prehistoric")
    assert code == 1 and "there is no good 'unicorn' (take)" in text, text


def test_an_errand_that_loses_money_is_warned_of(tmp_path):
    code, text = lint(pack(tmp_path, {"quests/errands.json": errand(pay=12)}))
    assert code == 0 and "pays 12, and 2 timber cost 24 at the base price" in text, text
    code, text = lint(pack(tmp_path, {"quests/errands.json": errand(pay=24)}, "fair"))
    assert code == 0 and "loses money" not in text, text


def beast(**row):
    return {"monsters/species.json": {"species": {"unicorn": {"archetype": "great_beast", "tone": {"whimsy": 0.9, "dread": 0.1},
                                                              "family": "beast", "lairs": ["wallow"], **row}}}}


def test_a_beast_that_names_what_is_not_there_is_refused(tmp_path):
    for i, (row, why) in enumerate([({"archetype": "galloper"}, "there is no way of living 'galloper' (archetype)"),
                                    ({"lairs": ["cloud"]}, "there is no lair 'cloud' (lairs[])"),
                                    ({"loot": [{"item": "horn", "chance": 1.0, "count": 1}]}, "there is no item 'horn' (loot[].item)")]):
        code, text = lint(pack(tmp_path, beast(**row), "gallop%d" % i))
        assert code == 1 and why in text, text
    land = {"biomes/temperate_meadow.json": {"monsters": [{"species": "unicorn", "weight": 1, "family": "beast", "lair": "wallow"}]}}
    code, text = lint(pack(tmp_path, land, "land"))
    assert code == 1 and "there is no kind of beast 'unicorn' (species)" in text, text


def test_a_beast_nobody_would_meet_is_warned_of(tmp_path):
    body = {"creatures/unicorn.json": {"id": "unicorn", "extends": "horse"}}
    land = {"biomes/temperate_meadow.json": {"monsters": [{"species": "unicorn", "weight": 1, "family": "beast", "lair": "wallow",
                                                           "matter_hook": "none", "night_only": False}]}}
    code, text = lint(pack(tmp_path, {**beast(), **land}, "bodiless"))
    assert "unicorn: has no body" in text or "has no body (data/creatures/unicorn.json)" in text, text
    code, text = lint(pack(tmp_path, {**beast(), **body}, "homeless"))
    assert "it lives nowhere" in text, text
    code, text = lint(pack(tmp_path, {**beast(), **body, **land}, "met"))
    assert code == 0 and "nobody will ever meet it" not in text and "it lives nowhere" not in text, text


def test_the_kit_pays_and_says_what_waits_for_the_wide_country(tmp_path):
    code, text = lint(os.path.join(EXAMPLES, "heathland_kit"), "--strict")
    assert code == 0 and "loses money" not in text, text
    assert "Good to know (1)" in text and "which every new journey has" in text and "land, people, buildings, beasts, deep places" in text, text
    assert "no setting" not in text and "turns on today" not in text, text
    code, text = lint(pack(tmp_path, {"quests/errands.json": errand()}))
    assert "country round the town" not in text, text


def test_a_row_of_the_games_goes_back_to_what_it_was(tmp_path):
    root = tmp_path / "over"
    shutil.copytree(os.path.join(EXAMPLES, "heathland_kit"), root)
    with open(os.path.join(DATA, "monsters", "loot.json"), encoding="utf-8") as f:
        core = json.load(f)["hoards"]["camp_loot"]
    p = pack(tmp_path, {"monsters/loot.json": {"hoards": {"camp_loot": {"table": [{"item": "unicorn", "weight": 1, "count": [1, 1]}]}}}})
    from packlib import resolve
    r = resolve.Resolver(DATA, None, None, [p])
    assert r.load("monsters/loot.json")["hoards"]["camp_loot"] == core


def test_planted_without_the_rule_the_unicorn_passes(tmp_path, monkeypatch):
    from packlib import resolve
    p = pack(tmp_path, {"quests/errands.json": errand("unicorn")})
    assert resolve.Resolver(DATA, None, None, [p]).report().count("error") == 1
    monkeypatch.setattr(refs, "refuse_unknown", lambda doc, *a: doc)
    assert resolve.Resolver(DATA, None, None, [p]).report().count("error") == 0


def test_the_game_itself_names_only_what_is_there():
    spec = Spec.load(DATA)

    def load(rel):
        with open(os.path.join(DATA, rel), encoding="utf-8") as f:
            return json.load(f)
    seen = 0
    for reg in spec.registries:
        for col in reg.get("collections") or []:
            if not col.get("refs"):
                continue
            if reg["match"].endswith("/*.json"):
                folder = reg["match"][:-len("*.json")]
                rels = [folder + f for f in sorted(os.listdir(os.path.join(DATA, folder))) if f.endswith(".json") and f[0] != "_"]
            else:
                rels = [reg["match"].replace("*", "prehistoric")]
            for rel in rels:
                doc = load(rel)
                rows = doc.get(col["path"], [])
                for row in (rows.values() if isinstance(rows, dict) else rows):
                    seen += 1
                    assert refs.problem(row, col, rel, doc, spec, load, {}) == "", (rel, row.get("id"))
    assert seen > 40


def goal(tmp_path, pid, g):
    row = errand()
    row["errands"][0]["goal"] = g
    return lint(pack(tmp_path, {"quests/errands.json": row}, pid))


def test_an_errand_with_two_ways_needs_no_goal(tmp_path):
    row = errand()
    row["errands"][0].update(goal={}, ways=[{"id": "a"}, {"id": "b"}])
    code, text = lint(pack(tmp_path, {"quests/errands.json": row}, "ways"))
    assert code == 0, text
    code, text = goal(tmp_path, "none", {})
    assert code == 1 and "needs \"good\" (goal)" in text, text


def test_the_four_kinds_of_errand_and_no_other(tmp_path):
    for pid, g in (("word", {"kind": "word", "to": "orin_forge", "say": "Aye."}), ("look", {"kind": "look", "place": "standing_stones"}),
                   ("clear", {"kind": "clear", "den": "alder_boar_wallow"}), ("bring", {"kind": "bring", "good": "timber", "count": 1})):
        code, text = goal(tmp_path, pid + "s", g)
        assert code == 0, text
    code, text = goal(tmp_path, "sings", {"kind": "sing"})
    assert code == 1 and "there is no kind of errand 'sing' (goal.kind); there are: bring, word, look, clear" in text, text
    code, text = goal(tmp_path, "mute", {"kind": "word", "to": "orin_forge"})
    assert code == 1 and "needs \"say\" (goal)" in text, text
    code, text = goal(tmp_path, "nobody", {"kind": "word", "to": "the_moon", "say": "Aye."})
    assert code == 1 and "there is no townsman 'the_moon' (goal.to)" in text, text


def test_an_errand_asked_in_talk_ends_by_its_ways_and_needs_no_goal(tmp_path):
    def talk(pid, ways):
        row = errand()
        row["errands"][0].update(goal={}, ways=ways)
        return lint(pack(tmp_path, {"quests/errands.json": row}, pid))
    code, text = talk("asked", [{"id": "quiet", "at": "rowan_ash", "label": "l", "says": "s", "did": "d"}])
    assert code == 0, text
    code, text = talk("endless", [])                 # planted: neither a goal nor a way to end it
    assert code == 1 and "needs \"good\" (goal)" in text, text


def test_a_people_or_a_land_without_its_file_is_refused(tmp_path):
    code, text = lint(pack(tmp_path, {"cultures/_index.json": {"cultures": [{"id": "hollowfolk", "kind": "people"}]}}))
    assert code == 1 and "the people 'hollowfolk' has no file cultures/hollowfolk.json" in text, text
    code, text = lint(pack(tmp_path, {"biomes/_index.json": {"biomes": [{"id": "hollow"}]}}, "lands"))
    assert code == 1 and "the land 'hollow' has no file biomes/hollow.json" in text, text
