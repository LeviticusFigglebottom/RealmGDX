"""Writes the monsters (data/creatures/<species id>.json) from the body plans of monster_kit.py.

    python -I -B tools/creatures/make_monsters.py [id ...]     writes all, or the named
    python -I -B tools/creatures/make_monsters.py --check      writes nothing; exit 1 if a file on disk differs

Then bake: godot --headless --path game --script res://tools/creatures/bake_creatures.gd -- only=<id,...>
Species ids are those of data/monsters/species.json, so whatever asks the creature kit for that species has it.
"""
import json
import os
import sys
from concurrent.futures import ProcessPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import monster_kit as mk                                            # noqa: E402

OUT = os.path.join(HERE, "..", "..", "data", "creatures")
# what a blow rings on when it is not flesh
SURFACE = dict({q: "bone" for q in ("bone_dragon", "wendigo", "ash_ghoul", "giant_scorpion")}, **{q: "stone" for q in ("stone_giant", "chalk_giant", "crystal_golem", "obsidian_golem", "kurgan_guardian", "magma_wyrm", "vault_warden", "vault_warden_bare", "vault_warden_shield")},
               **{q: "wood" for q in ("leshy", "green_man", "rot_hulk", "vine_horror", "scarecrow_thing", "mimic", "shrieker", "myconid")}, **{q: "metal" for q in ("boss_barrow_king", "barrow_wight", "draugr", "revenant_soldier")})
# whose voice it has (data/ai/animal_voices.json `kin`) and how deep: big throats are slow and low
REMAINS = {"fire_elemental": "ash", "dust_devil": "grit", "flood_spirit": "wet", "wind_elemental": "leaves", "djinn": "lamp", "will_o_wisp": "glass", "arcane_wisp": "glass",
           "restless_ghost": "shroud", "echo_spirit": "shroud", "shard_wraith": "shards", "ooze": "slime", "bat_swarm": "bats", "crow_murder": "crows"}
SEASONS = {"leshy": [["summer", "birch"], ["summer", "birch"], ["autumn"], ["winter"]]}      # which looks it has in spring, summer, autumn, winter
VOICE = {}
for kin, who in {
        "goblin": "goblin_tribe:1.1 hedge_goblin:1.4 redcap:.95 boss_goblin_warchief:.8", "brute": "hill_troll:.8 cave_troll:.75 boss_pillar_troll:.5 boss_forge_thrall:.52 boss_obsidian_warden:.55 yeti:.85 woodwose:1.15 stone_giant:.55 frost_giant:.58 chalk_giant:.52 rot_hulk:.6",
        "dead": "vrykolakas:.7 bone_coyote:1.35 ghoul:1.15 ash_ghoul:.95 bog_body:.85 drowned_dead:.8 mummy:.8 barrow_wight:.72 draugr:.66 ice_wight:.9 revenant_soldier:.9 lich:.62 plague_lord:.55 boss_barrow_king:.62 boss_bone_lich:.55 boss_house_founder:.58 boss_rime_wight:.5",
        "hound": "carrion_hound:1.0 black_dog:.62 moor_hound:.75 blight_hound:.85 hyena_spirit:1.2 werewolf:.7", "beast": "cave_bear:.8 boss_den_mother:.55 dire_boar:.85 mammoth_revenant:.5", "cat": "lion:.42 were_jaguar:.5",
        "rat": "giant_rat:.75 rat_king:.55 boss_rat_king:.5", "reptile": "swamp_croc:.7 basilisk:.8 boss_basilisk:.5 giant_serpent:.8 boss_deep_serpent:.6 sea_serpent:.6 naga:1.0 boss_naga_oracle:.8 giant_leech:1.4 pike_monster:.7",
        "dragon": "salamander_drake:.8 river_drake:.9 prism_drake:1.0 canyon_wyvern:.95 hearth_drake:2.0 bone_dragon:.6 boss_roost_dragon:.45 frost_wyrm:.55 magma_wyrm:.5 sand_wyrm:.55 boss_ember_wyrm:.42",
        "bird": "griffin:.7 roc:.45 thunderbird:.55 crow_murder:1.0", "scream": "harpy:1.0 siren:1.25 harpy_flock:1.12", "bat": "bat_swarm:1.0", "horse": "kelpie:.8 marsh_kelpie:.95",
        "spirit": "restless_ghost:1.0 boss_grey_lady:.7 echo_spirit:1.4 shard_wraith:.75 will_o_wisp:1.8 arcane_wisp:2.0 djinn:.6", "fey": "pixie_swarm:2.0 nixie:1.4 huldra:1.3 hag:1.0 boss_bog_hag:.62 bog_hag:.85 boss_thorn_queen:.58", "wood": "leshy:.7 green_man:.5 myconid:1.1 shrieker:1.6 vine_horror:.9 scarecrow_thing:1.0 mimic:1.2 wendigo:.7",
        "stone": "crystal_golem:1.1 obsidian_golem:.75 kurgan_guardian:.85", "ooze": "ooze:1.0 kraken_spawn:.6", "insect": "giant_termite:1.3 wasp_queen:1.6 boss_hive_queen:.55 giant_scorpion:.6 gloom_moth:1.5 ettercap:.8", "fire": "fire_elemental:1.0", "water": "flood_spirit:.8 boss_flood_spirit:.5", "wind": "wind_elemental:1.0 dust_devil:.8",
        "folk": "satyr_band:.86 boss_cult_hierophant:.7 boss_bandit_captain:.85 bandit:1.0 deserters:.95 grave_robbers:1.05 raiders:1.0 pirates:.95 smugglers:1.05 charcoal_outlaws:.92 wreckers:.95 serpent_cult:1.0 bone_cult:.95 tyrant_guard:.85 centaur_band:.85"}.items():
    for w in who.split():
        VOICE[w.split(":")[0]] = {"kin": kin, "pitch": float(w.split(":")[1])}
GROUPS = ["monsters_goblins", "monsters_dead", "monsters_beasts", "monsters_wild", "monsters_made", "monsters_folk", "monsters_boss", "monsters_lords", "monsters_lords2", "monsters_lords3", "monsters_lords4", "monsters_lands"]
GROUPS += sorted(f[:-3] for f in os.listdir(HERE) if f.startswith("lord_of_") and f.endswith(".py"))      # and one file for each lord after those

BROKEN = []


def every():
    out = {}
    for g in GROUPS:
        if os.path.exists(os.path.join(HERE, g + ".py")):
            try:
                out.update(__import__(g).SPECIES)
            except Exception as e:                        # one lord half written does not hold up the others; main() says so
                BROKEN.append("%s: %s: %s" % (g, type(e).__name__, e))
    return out


# what tells a low wide wind-up, where it is not the head alone: first the limb that starts it. One of the named must be seen past the hero
# (game/actors/player/tests/test_big_foe_camera.gd); a blow without a row is told by the head and the hand that strikes
TELLS = {
    "boss_bone_lich": {"rear2": ["hand_l", "hand_r"]},
    "boss_basilisk": {"rear2": ["tail5", "fore_r2"]},
    "boss_den_mother": {"rear2": ["fore_l2", "fore_r2", "head", "jaw"]},
    "boss_deep_serpent": {"rear2": ["tail7", "head"]},
    "boss_flood_spirit": {"rear2": ["oar", "head"]},
    "boss_rime_wight": {"rear2": ["sway_hand_r", "sway_fore_r2", "sway_fore_r1"]},        # the arm that strikes: before the hero's back the fist is lost, the long ice behind it is not
    "boss_ember_wyrm": {"rear2": ["arm2_l", "arm2_r", "head"]},
}


def one(sid):
    """One monster from its maker to the text of its file."""
    d = every()[sid]()
    mk.fit_gait(d)
    mk.settle(d)
    mk.soften_fall(d)
    import stuffs
    d = mk.describe(d, stuffs.dress(d.spec()), SURFACE.get(sid, "flesh"), VOICE.get(sid))
    if d.get("sinks"):
        d["remains"] = REMAINS[sid]                       # no body: then something of it stays (data/monsters/remains.json)
    if sid in SEASONS:
        d["seasons"] = SEASONS[sid]
    if sid in TELLS:
        d["tells"] = TELLS[sid]
    import falls
    if not d.get("grand"):
        d = falls.dress(d)
        if "tucked" in d:
            d["clips"]["rest"]["pose"].update(d.pop("tucked"))       # how it lays its own neck when it sleeps
        return mk.dump(d)
    import lord_event_clips
    import tuck                                           # a great one: nothing that hangs on it goes into the floor, and how far it reaches
    tuck.dress(d)
    d = tuck.clear_fall(falls.dress(d))
    if "glide" in d["clips"]:
        lord_event_clips.leap(d)
    if "strike2" in d["clips"]:
        d["reach"] = tuck.reaches(d)
        d["needs"] = tuck.needs(d)
    return mk.dump(d)


def main():
    check = "--check" in sys.argv
    want = [a for a in sys.argv[1:] if not a.startswith("-")]
    sp = every()
    bad = len(BROKEN)
    for b in BROKEN:
        print("BROKEN  " + b)
    for w in want:
        if w not in sp:
            print("no such monster: " + w)
            bad += 1
    ids = [s for s in sp if not want or s in want]
    with ProcessPoolExecutor(min(10, max(1, len(ids)))) as ex:
        for sid, text in zip(ids, ex.map(one, ids)):
            if len(json.loads(text).get("clips", {})) > 31:
                print("%s: more than 31 clips" % sid)
                bad += 1
            path = os.path.join(OUT, sid + ".json")
            if check:
                same = os.path.exists(path) and open(path, encoding="utf8", newline="").read().replace("\r\n", "\n") == text
                if not same:
                    print("DIFFERS  " + sid)
                    bad += 1
            else:
                with open(path, "w", encoding="utf8", newline="\n") as f:
                    f.write(text)
    print("%d monsters %s" % (len(ids), "checked" if check else "written"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
