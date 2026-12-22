"""Authoring source of data/themes/fantasy/dungeons/blueprints/lair.json (run: python3 -I -B this.py > out).

A lair was formed, not built: water opened the caves, and a great beast found them and dug, trampled and rubbed them
wider until they fitted it. Hunters came for it and stayed as bones. Few, huge chambers on a trampled chain; size and
dread, little else.
"""
import json, sys

KIND = "lair"


def ent(side, at=0.5, w=3.0, main=False, optional=False):
    e = {"side": side, "at": at, "w": w}
    if main:
        e["main"] = True
    if optional:
        e["optional"] = True
    return e


GREAT = {"add": [{"id": "lair_claw_marks", "at": "wall"}, {"id": "bone_midden", "at": "wall"}], "remove": ["campfire"]}
BEASTS = {"add": [{"id": "egg_clutch", "at": "wall"}, {"id": "web_mass", "at": "wall"}], "remove": ["campfire"]}


def ch(age=None, flood=None, fire=None, occ=None):
    o = {"great_beast": GREAT, "beasts": BEASTS}
    o.update(occ or {})
    return {"age": age or {"remove": ["lair_carcass", "campfire"], "add": [{"id": "rubble", "at": "wall"}, {"id": "bone_pile", "at": "wall"}]},
            "flood": flood or {"water": 0.4, "remove": ["lair_carcass", "lair_dung"], "add": [{"id": "boulder", "at": "wall"}]},
            "fire": fire or {"char": True, "remove": ["lair_great_nest", "lair_bedding_hollow", "lair_carcass"]},
            "occupant": o}


B = []


def bp(id, purposes, roles, size, entrances, props, lights, patrol, loot, change, variants, doc, fight=True, sight=None,
       cover=None, ambush=None, clue=None, stretch=1.2):
    B.append({"id": id, "kinds": [KIND], "purposes": purposes, "roles": roles, "fight": fight,
              "size": {"w": size[0], "d": size[1], "h": size[2]}, "mirror": True, "turn": True, "stretch": stretch,
              "entrances": entrances, "props": props, "lights": lights,
              "sight": sight or [[[0.5, 1.0], [0.5, 0.1]]], "cover": cover or [], "patrol": patrol,
              "ambush": ambush or [], "loot": loot, "clue_spots": clue or [], "change": change, "variants": variants,
              "doc": doc})


bp("lair_trampled_mouth", ["trampled_mouth"], ["entrance"], ([20, 26], [20, 26], [8.0, 12.0]),
   [ent("s", 0.5, 5.0, main=True), ent("n", 0.5, 4.0)],
   [{"id": "lair_claw_marks", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"}, {"id": "lair_claw_marks", "at": [1.0, 0.6], "facing": "w", "anchor": "wall:e"},
    {"id": "bone_pile", "at": [0.08, 0.85]}, {"id": "bone_pile", "at": [0.9, 0.15]}, {"id": "boulder", "at": [0.08, 0.1]},
    {"id": "lair_dung", "at": [0.9, 0.85]}],
   [{"at": [0.5, 1.0], "kind": "daylight_mouth", "h": 6.0}],
   [[0.5, 0.8], [0.5, 0.3], [0.25, 0.55], [0.75, 0.55]], [{"at": [0.08, 0.75], "kind": "dead_hunter"}],
   ch(), [{"id": "trampled", "weight": 3}, {"id": "boulder_strewn", "weight": 1, "add": [{"id": "boulder", "at": "wall"}, {"id": "boulder", "at": "wall"}]}],
   "A cave mouth trampled flat and wide, claw gouges down both walls higher than a man can reach, bones kicked to the sides.",
   sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.08, 0.1], "kind": "high"}],
   ambush=[{"at": [0.1, 0.2], "kind": "behind_boulder"}], clue=[{"at": [0.0, 0.4], "kind": "claw_height"}])

bp("lair_gnawing_cave", ["gnawing_cave"], ["room"], ([22, 28], [22, 28], [8.0, 12.0]),
   [ent("s", 0.5, 4.0, main=True), ent("n", 0.68, 3.0), ent("e", 0.6, 2.4, optional=True)],
   [{"id": "bone_midden", "at": [0.2, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "bone_midden", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"},
    {"id": "bone_midden", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"}, {"id": "boulder", "at": [0.85, 0.08]},
    {"id": "lair_carcass", "at": [0.5, 0.06]}, {"id": "bone_pile", "at": [0.92, 0.85]}],
   [],
   [[0.5, 0.8], [0.5, 0.35], [0.3, 0.55], [0.7, 0.55]], [{"at": [0.2, 0.12], "kind": "in_bones"}, {"at": [0.5, 0.14], "kind": "carcass"}],
   ch(), [{"id": "gnawed", "weight": 3}, {"id": "fresh_kill", "weight": 1, "add": [{"id": "lair_carcass", "at": "wall"}]}],
   "Where it takes its kills to crack them: bones in drifts against the walls, a flat stone worn smooth by its jaws.",
   cover=[{"at": [0.85, 0.08], "kind": "high"}], ambush=[{"at": [0.9, 0.08], "kind": "behind_boulder"}],
   clue=[{"at": [0.2, 0.05], "kind": "gnawed_armour"}])

bp("lair_bone_pit", ["bone_pit"], ["room"], ([22, 30], [22, 30], [9.0, 14.0]),
   [ent("s", 0.5, 4.0, main=True), ent("e", 0.4, 3.0), ent("w", 0.7, 2.4)],
   [{"id": "lair_bone_floor", "at": [0.5, 0.45]}, {"id": "bone_midden", "at": [0.12, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "bone_midden", "at": [0.88, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "bones_named", "at": [0.5, 0.06]},
    {"id": "boulder", "at": [0.06, 0.4]}],
   [],
   [[0.5, 0.85], [0.5, 0.2], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.5, 0.45], "kind": "under_bones"}, {"at": [0.5, 0.1], "kind": "named_bones"}],
   ch(), [{"id": "pit", "weight": 3}, {"id": "skull_ring", "weight": 1, "add": [{"id": "bone_pile", "at": "wall"}, {"id": "bone_pile", "at": "wall"}]}],
   "A hollow floored knee-deep in bones: every step crunches and anything listening knows where you are.",
   cover=[{"at": [0.06, 0.4], "kind": "high"}], ambush=[{"at": [0.5, 0.45], "kind": "under_bones"}],
   clue=[{"at": [0.5, 0.06], "kind": "named_bones"}])

bp("lair_nest", ["nest"], ["room"], ([22, 28], [22, 28], [9.0, 14.0]),
   [ent("s", 0.5, 4.0, main=True), ent("e", 0.75, 2.4, optional=True)],
   [{"id": "lair_great_nest", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "egg_clutch", "at": [0.15, 0.08]},
    {"id": "egg_clutch", "at": [0.85, 0.08]}, {"id": "lair_bedding_hollow", "at": [0.5, 0.45]}, {"id": "bone_pile", "at": [0.06, 0.7]}],
   [],
   [[0.5, 0.85], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.15, 0.16], "kind": "eggs"}, {"at": [0.5, 0.3], "kind": "nest_lining"}],
   ch(), [{"id": "brooding", "weight": 3}, {"id": "hatched", "weight": 1, "remove": ["egg_clutch"], "add": [{"id": "bone_pile", "at": "wall"}]}],
   "A nest the size of a cottage, woven of branches, fur and the gear of the dead, eggs warm at its edge.",
   cover=[{"at": [0.5, 0.06], "kind": "low"}], ambush=[{"at": [0.15, 0.08], "kind": "behind_nest"}],
   clue=[{"at": [0.5, 0.1], "kind": "woven_gear"}])

bp("lair_wallow", ["wallow", "drinking_pool"], ["room"], ([22, 30], [22, 28], [8.0, 12.0]),
   [ent("s", 0.5, 4.0, main=True), ent("n", 0.7, 3.0), ent("w", 0.3, 2.4)],
   [{"id": "lair_wallow", "at": [0.5, 0.35]}, {"id": "pool", "at": [0.85, 0.15]}, {"id": "lair_rubbing_stone", "at": [0.08, 0.85]},
    {"id": "root_mass", "at": [1.0, 0.7], "facing": "w", "anchor": "wall:e"}],
   [{"at": [0.85, 0.15], "kind": "pool_shimmer", "h": 0.0}],
   [[0.5, 0.85], [0.5, 0.2], [0.25, 0.5]], [{"at": [0.5, 0.35], "kind": "in_mud"}],
   ch(flood={"water": 0.6, "remove": ["lair_dung"]}),
   [{"id": "mud", "weight": 3}, {"id": "spring", "weight": 1, "add": [{"id": "pool", "at": [0.2, 0.15]}]}],
   "A spring-fed mud wallow churned by something huge: the mud drags at your boots, and the beast comes here to drink.",
   sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.08, 0.85], "kind": "high"}],
   ambush=[{"at": [0.5, 0.35], "kind": "in_mud"}], clue=[{"at": [0.5, 0.35], "kind": "prints"}])

bp("lair_carcass_store", ["carcass_store"], ["room"], ([20, 26], [20, 26], [8.0, 12.0]),
   [ent("s", 0.5, 4.0, main=True), ent("e", 0.35, 2.4)],
   [{"id": "lair_carcass", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "lair_carcass", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w"},
    {"id": "lair_carcass", "at": [0.35, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "lair_carcass", "at": [0.7, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "bone_pile", "at": [0.92, 0.85]}, {"id": "lair_dung", "at": [0.9, 0.6]}],
   [],
   [[0.5, 0.85], [0.5, 0.35], [0.75, 0.5]], [{"at": [0.1, 0.3], "kind": "carcass"}, {"at": [0.7, 0.1], "kind": "carcass"}],
   ch(), [{"id": "larder", "weight": 3}, {"id": "cart_and_horse", "weight": 1, "add": [{"id": "cart", "at": "wall"}]}],
   "Carcasses dragged in and wedged against the walls to ripen: deer, cattle, a horse still in its harness.",
   cover=[{"at": [0.35, 0.05], "kind": "low"}], ambush=[{"at": [0.08, 0.5], "kind": "among_carcasses"}],
   clue=[{"at": [0.7, 0.05], "kind": "harness_brand"}])

bp("lair_whelp_den", ["whelp_den"], ["side", "room"], ([12, 15], [12, 15], [5.0, 7.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.3, 1.6, optional=True)],
   [{"id": "lair_bedding_hollow", "at": [0.5, 0.25]}, {"id": "bone_pile", "at": [0.06, 0.08]}, {"id": "bone_pile", "at": [0.94, 0.5]},
    {"id": "egg_clutch", "at": [0.9, 0.1]}],
   [],
   [[0.5, 0.8], [0.5, 0.35]], [{"at": [0.5, 0.25], "kind": "whelp_bedding"}],
   ch(), [{"id": "litter", "weight": 3}, {"id": "abandoned", "weight": 1, "remove": ["egg_clutch"], "add": [{"id": "rubble", "at": "wall"}]}],
   "A side den where the young sleep in a heap; they are small only next to their mother.",
   ambush=[{"at": [0.06, 0.2], "kind": "litter"}], clue=[{"at": [0.5, 0.25], "kind": "shed_fur"}])

bp("lair_victims_hoard", ["victims_hoard"], ["reward", "secret"], ([10, 14], [10, 14], [4.0, 7.0]),
   [ent("s", 0.5, 2.2, main=True)],
   [{"id": "lair_hoard_mound", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "chest", "at": [0.0, 0.45], "facing": "e", "anchor": "wall:w"},
    {"id": "armour_stand", "at": [0.92, 0.45]}, {"id": "bone_pile", "at": [0.92, 0.85]}],
   [],
   [[0.5, 0.85], [0.5, 0.45]], [{"at": [0.5, 0.4], "kind": "hoard"}, {"at": [0.08, 0.45], "kind": "chest"}],
   ch(), [{"id": "mound", "weight": 3}, {"id": "scattered", "weight": 1, "add": [{"id": "loot_pile", "at": "wall"}]}],
   "Everything the beast's victims carried, kicked into one heap: coin, steel, a knight's shield with the arms half scraped off.",
   fight=False, clue=[{"at": [0.5, 0.1], "kind": "shield_arms"}])

bp("lair_hunters_camp", ["dead_hunters_camp"], ["key", "room"], ([14, 18], [14, 18], [5.0, 8.0]),
   [ent("s", 0.5, 2.6, main=True), ent("n", 0.15, 2.0, optional=True)],
   [{"id": "campfire", "at": [0.5, 0.25]}, {"id": "bedroll", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"},
    {"id": "bedroll", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"}, {"id": "map_table", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"},
    {"id": "sack_pile", "at": [1.0, 0.7], "facing": "w", "anchor": "wall:e"}, {"id": "palisade", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}],
   [{"at": [0.5, 0.25], "kind": "cold_embers", "h": 0.3}],
   [[0.5, 0.85], [0.5, 0.45]], [{"at": [0.9, 0.3], "kind": "map_table"}, {"at": [0.9, 0.7], "kind": "packs"}],
   ch(occ={"great_beast": {"add": [{"id": "bone_midden", "at": "wall"}], "remove": ["campfire", "map_table"]}}),
   [{"id": "camp", "weight": 3}, {"id": "overrun", "weight": 1, "remove": ["palisade"], "add": [{"id": "bone_pile", "at": "wall"}]}],
   "The last camp of a hunting party: a stake wall facing the dark, bedrolls, the leader's map. The key to the old tunnel is on her belt.",
   cover=[{"at": [0.5, 0.05], "kind": "high"}], ambush=[{"at": [0.1, 0.1], "kind": "behind_palisade"}],
   clue=[{"at": [0.9, 0.3], "kind": "hunt_journal"}])

bp("lair_boulder_choke", ["boulder_choke"], ["lever"], ([16, 22], [16, 22], [9.0, 14.0]),
   [ent("s", 0.5, 3.5, main=True), ent("n", 0.5, 3.5)],
   [{"id": "boulder", "at": [0.08, 0.1]}, {"id": "boulder", "at": [0.08, 0.3]}, {"id": "boulder", "at": [0.92, 0.1]},
    {"id": "collapsed_beam", "at": [1.0, 0.45], "facing": "w", "anchor": "wall:e"}, {"id": "lever", "at": [0.94, 0.7]},
    {"id": "rubble", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w"}],
   [],
   [[0.5, 0.85], [0.5, 0.15]], [{"at": [0.9, 0.7], "kind": "wedge"}],
   ch(), [{"id": "wedged", "weight": 3}, {"id": "roped", "weight": 1, "add": [{"id": "chains", "at": [0.85, 0.3]}]}],
   "Boulders the hunters piled on a shelf above the tunnel, held by one wedged beam: knock it out and the way shuts.",
   sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.08, 0.3], "kind": "high"}],
   ambush=[{"at": [0.15, 0.2], "kind": "behind_boulder"}], clue=[{"at": [0.94, 0.7], "kind": "hunter_mark"}])

bp("lair_great_den", ["great_den"], ["boss"], ([30, 40], [30, 40], [12.0, 20.0]),
   [ent("s", 0.5, 5.0, main=True), ent("e", 0.8, 2.4, optional=True)],
   [{"id": "lair_hoard_mound", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "lair_bedding_hollow", "at": [0.5, 0.3]},
    {"id": "bone_midden", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "bone_midden", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"},
    {"id": "lair_rubbing_stone", "at": [0.06, 0.8]}, {"id": "boulder", "at": [0.94, 0.55]},
    {"id": "lair_claw_marks", "at": [0.25, 0.0], "anchor": "wall:n"}],
   [{"at": [0.5, 0.0], "kind": "hoard_glint", "h": 1.0}],
   [[0.5, 0.75], [0.25, 0.5], [0.75, 0.5]], [{"at": [0.5, 0.14], "kind": "hoard"}, {"at": [0.08, 0.3], "kind": "in_bones"}],
   ch(), [{"id": "hoard_den", "weight": 3}, {"id": "bone_den", "weight": 1, "add": [{"id": "bone_pile", "at": "wall"}, {"id": "bone_pile", "at": "wall"}]}],
   "The great den: a hollow vast enough for the beast to turn round in, its bed scraped in the floor, its hoard heaped against the far wall.",
   sight=[[[0.5, 1.0], [0.5, 0.05]]], cover=[{"at": [0.06, 0.8], "kind": "high"}, {"at": [0.94, 0.55], "kind": "high"}],
   ambush=[{"at": [0.5, 0.3], "kind": "sleeping_beast"}], clue=[{"at": [0.25, 0.0], "kind": "claw_marks"}])

bp("lair_old_tunnel", ["old_tunnel"], ["secret"], ([6, 9], [12, 18], [3.0, 3.5]),
   [ent("s", 0.5, 2.0, main=True), ent("n", 0.5, 1.4)],
   [{"id": "timber_frame", "at": [0.5, 0.3]}, {"id": "timber_frame", "at": [0.5, 0.7]}, {"id": "rubble", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
    {"id": "chest", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}, {"id": "torch_sconce", "at": [0.98, 0.5]}],
   [{"at": [0.98, 0.5], "kind": "dead_sconce", "h": 1.6}],
   [[0.5, 0.85], [0.5, 0.15]], [{"at": [0.88, 0.2], "kind": "chest"}],
   ch(), [{"id": "shored", "weight": 2}, {"id": "fallen", "weight": 1, "remove": ["timber_frame"], "add": [{"id": "collapsed_beam", "at": "wall"}]}],
   "An older, narrower tunnel from before the beast, too tight for it: timber-framed, cut by someone who came here first.",
   fight=False, sight=[[[0.5, 1.0], [0.5, 0.0]]], clue=[{"at": [0.0, 0.2], "kind": "miner_mark"}])

bp("lair_scree_den", ["upper_den", "deeper_den"], ["stair_up", "stair_down"], ([16, 22], [18, 24], [9.0, 14.0]),
   [ent("s", 0.5, 4.0, main=True), ent("n", 0.7, 3.5)],
   [{"id": "lair_scree_slope", "at": [0.7, 0.4]}, {"id": "boulder", "at": [0.08, 0.15]}, {"id": "boulder", "at": [0.1, 0.6]},
    {"id": "bone_pile", "at": [0.94, 0.9]}, {"id": "lair_claw_marks", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"}],
   [],
   [[0.5, 0.85], [0.7, 0.15], [0.4, 0.5]], [{"at": [0.9, 0.85], "kind": "bones"}],
   ch(), [{"id": "scree", "weight": 3}, {"id": "raised_den", "weight": 1, "add": [{"id": "lair_bedding_hollow", "at": [0.35, 0.3]}]}],
   "A slope of scree worn into a ramp by the beast's going up and down between dens.",
   cover=[{"at": [0.08, 0.15], "kind": "high"}], ambush=[{"at": [0.12, 0.35], "kind": "behind_boulder"}],
   clue=[{"at": [1.0, 0.4], "kind": "claw_marks"}])

bp("lair_bone_field", ["bone_field"], ["set_piece"], ([30, 40], [28, 38], [12.0, 20.0]),
   [ent("s", 0.5, 5.0, main=True), ent("n", 0.5, 4.0), ent("e", 0.6, 3.0), ent("w", 0.4, 3.0)],
   [{"id": "lair_bone_floor", "at": [0.3, 0.3]}, {"id": "lair_bone_floor", "at": [0.7, 0.7]},
    {"id": "bone_midden", "at": [0.12, 0.12]}, {"id": "bone_midden", "at": [0.88, 0.88]}, {"id": "bone_midden", "at": [0.88, 0.15]},
    {"id": "lair_carcass", "at": [0.12, 0.85]}, {"id": "statue", "at": [0.5, 0.06]}, {"id": "banner", "at": [0.25, 0.0], "anchor": "wall:n"}],
   [],
   [[0.5, 0.85], [0.5, 0.15], [0.2, 0.5], [0.8, 0.5]], [{"at": [0.3, 0.3], "kind": "under_bones"}, {"at": [0.5, 0.12], "kind": "statue_foot"}],
   ch(), [{"id": "old_battle", "weight": 3}, {"id": "herd_bones", "weight": 1, "remove": ["banner", "statue"], "add": [{"id": "lair_carcass", "at": "wall"}]}],
   "A cavern floor white with the bones of everything it has killed, an old army's banner and a broken statue among them.",
   sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.4], [1.0, 0.6]]],
   cover=[{"at": [0.12, 0.12], "kind": "low"}, {"at": [0.88, 0.88], "kind": "low"}, {"at": [0.5, 0.06], "kind": "high"}],
   ambush=[{"at": [0.88, 0.25], "kind": "behind_midden"}], clue=[{"at": [0.25, 0.0], "kind": "banner"}])

bp("lair_rubbing_stone", ["rubbing_stone"], ["side", "room"], ([14, 18], [14, 18], [7.0, 10.0]),
   [ent("s", 0.5, 3.0, main=True), ent("n", 0.5, 2.4), ent("e", 0.5, 2.4, optional=True)],
   [{"id": "lair_rubbing_stone", "at": [0.1, 0.12]}, {"id": "lair_claw_marks", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"},
    {"id": "lair_dung", "at": [0.9, 0.12]}, {"id": "bone_pile", "at": [0.92, 0.85]}],
   [],
   [[0.5, 0.85], [0.5, 0.2]], [{"at": [0.2, 0.15], "kind": "shed_scales"}],
   ch(), [{"id": "stone", "weight": 3}, {"id": "two_stones", "weight": 1, "add": [{"id": "lair_rubbing_stone", "at": [0.8, 0.7]}]}],
   "A pillar of rock polished smooth where the beast rubs itself, hair and scale caught in every crack: it marks its ground here.",
   cover=[{"at": [0.1, 0.12], "kind": "high"}], ambush=[{"at": [0.15, 0.25], "kind": "behind_stone"}],
   clue=[{"at": [0.1, 0.12], "kind": "shed_scales"}])

PROPS = {
    "lair_hoard_mound": {"size": [5.0, 3.5, 1.8], "blocks": True, "cover": "high", "light": False, "climb": True},
    "lair_carcass": {"size": [3.5, 1.8, 1.4], "blocks": True, "cover": "low", "light": False, "climb": True},
    "lair_claw_marks": {"size": [3.0, 0.1, 2.5], "blocks": False, "cover": "", "light": False, "climb": False},
    "lair_wallow": {"size": [8.0, 6.0, 0.0], "blocks": False, "cover": "", "light": False, "climb": False},
    "lair_great_nest": {"size": [8.0, 6.0, 1.5], "blocks": True, "cover": "low", "light": False, "climb": True},
    "lair_bedding_hollow": {"size": [6.0, 5.0, 0.3], "blocks": False, "cover": "", "light": False, "climb": False},
    "lair_bone_floor": {"size": [10.0, 10.0, 0.3], "blocks": False, "cover": "", "light": False, "climb": False},
    "lair_dung": {"size": [1.8, 1.6, 0.6], "blocks": True, "cover": "low", "light": False, "climb": False},
    "lair_rubbing_stone": {"size": [2.0, 2.0, 3.0], "blocks": True, "cover": "high", "light": False, "climb": False},
    "lair_scree_slope": {"size": [4.0, 8.0, 4.0], "blocks": False, "cover": "", "light": False, "climb": True},
}

doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": KIND, "props": PROPS,
  "programme": {"built_for": "formed by water opening the rock; a great beast found the caves and dug, trampled and rubbed them wide enough to fit it, and the hunters who came for it stayed as bones",
    "rooms": [
      {"purpose": "trampled_mouth", "count": [1, 1], "zone": "entry", "roles": ["entrance"], "required": True},
      {"purpose": "gnawing_cave", "count": [1, 2], "zone": "any", "roles": ["room"], "required": True},
      {"purpose": "bone_pit", "count": [0, 2], "zone": "mid", "roles": ["room"]},
      {"purpose": "nest", "count": [0, 1], "zone": "deep", "roles": ["room"]},
      {"purpose": "wallow", "count": [0, 1], "zone": "any", "roles": ["room"]},
      {"purpose": "drinking_pool", "count": [0, 1], "zone": "entry", "roles": ["room"]},
      {"purpose": "carcass_store", "count": [0, 2], "zone": "any", "roles": ["room"]},
      {"purpose": "rubbing_stone", "count": [0, 2], "zone": "any", "roles": ["side", "room"]},
      {"purpose": "whelp_den", "count": [0, 3], "zone": "any", "roles": ["side", "room"]},
      {"purpose": "victims_hoard", "count": [0, 3], "zone": "deep", "roles": ["reward", "secret"]},
      {"purpose": "dead_hunters_camp", "count": [0, 1], "zone": "mid", "roles": ["key", "room"]},
      {"purpose": "boulder_choke", "count": [0, 1], "zone": "any", "roles": ["lever"]},
      {"purpose": "old_tunnel", "count": [0, 2], "zone": "any", "roles": ["secret"]},
      {"purpose": "upper_den", "count": [0, 1], "zone": "entry", "roles": ["stair_up"]},
      {"purpose": "deeper_den", "count": [0, 1], "zone": "deep", "roles": ["stair_down"]},
      {"purpose": "bone_field", "count": [0, 1], "zone": "mid", "roles": ["set_piece"]},
      {"purpose": "great_den", "count": [1, 1], "zone": "deep", "roles": ["boss"], "required": True}],
    "near": [["carcass_store", "gnawing_cave"], ["whelp_den", "nest"], ["whelp_den", "great_den"], ["victims_hoard", "great_den"],
             ["drinking_pool", "wallow"], ["boulder_choke", "dead_hunters_camp"], ["bone_pit", "gnawing_cave"]],
    "far": [["nest", "trampled_mouth"], ["great_den", "trampled_mouth"], ["dead_hunters_camp", "great_den"]],
    "reuse": {"great_beast": {"nest": "brood_nest", "carcass_store": "larder", "bone_field": "killing_ground",
                              "dead_hunters_camp": "trophy_heap"},
              "beasts": {"whelp_den": "pack_den", "gnawing_cave": "web_cave", "wallow": "watering_hole", "great_den": "pack_den"}}},
  "blueprints": B}
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(doc), sys.stdout, indent=1)
print()
