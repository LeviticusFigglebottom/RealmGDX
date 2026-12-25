"""Authoring source of data/themes/fantasy/dungeons/blueprints/lair.json (run: python3 -I -B this.py > out).

A lair was formed, not built: water opened the caves, and a great beast found them and dug, trampled and rubbed them
wider until they fitted it. Hunters came for it and stayed as bones. Few, huge chambers on a trampled chain; size and
dread, little else.
"""
import glob, json, math, os, sys

KIND = "lair"


def ent(side, at=0.5, w=3.0, main=False, optional=False):
    e = {"side": side, "at": at, "w": w}
    if main:
        e["main"] = True
    if optional:
        e["optional"] = True
    return e


GREAT = {"add": [{"id": "lair_claw_marks", "at": "wall"}, {"id": "bone_pile", "at": "wall"}], "remove": ["campfire", "hearth_fire"]}
BEASTS = {"add": [{"id": "egg_clutch", "at": "wall"}, {"id": "web_mass", "at": "wall"}], "remove": ["campfire", "hearth_fire"]}


def ch(age=None, flood=None, fire=None, occ=None):
    o = {"great_beast": GREAT, "beasts": BEASTS}
    o.update(occ or {})
    return {"age": age or {"remove": ["lair_carcass", "campfire", "hearth_fire"], "add": [{"id": "rubble", "at": "wall"}, {"id": "bone_pile", "at": "wall"}]},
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


CHAMBER = ([9, 14], [9, 14], [4.0, 6.0])   # a fight chamber: the generator's 9 to 11.75 m box, stretched for the beast


bp("lair_trampled_mouth", ["trampled_mouth"], ["entrance"], CHAMBER,
   [ent("s", 0.5, 4.0, main=True), ent("n", 0.5, 3.0)],
   [{"id": "lair_claw_marks", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"}, {"id": "lair_claw_marks", "at": [1.0, 0.6], "facing": "w", "anchor": "wall:e"},
    {"id": "bones_named", "at": [0.15, 0.85]}, {"id": "bones_named", "at": [0.8, 0.2]},
    {"id": "bone_pile", "at": [0.0, 0.85], "anchor": "wall:w", "min_side": 11.0}, {"id": "bone_pile", "at": [1.0, 0.15], "anchor": "wall:e", "min_side": 11.0},
    {"id": "boulder", "at": [0.0, 0.1], "anchor": "wall:w", "min_side": 12.0},
    {"id": "lair_dung", "at": [1.0, 0.85], "anchor": "wall:e", "min_side": 12.0}],
   [{"at": [0.5, 1.0], "kind": "daylight_mouth", "h": 4.0}],
   [[0.5, 0.8], [0.5, 0.3], [0.25, 0.55], [0.75, 0.55]], [{"at": [0.08, 0.75], "kind": "dead_hunter"}],
   ch(), [{"id": "trampled", "weight": 3}, {"id": "boulder_strewn", "weight": 1, "add": [{"id": "boulder", "at": "wall"}, {"id": "boulder", "at": "wall"}]}],
   "A cave mouth trampled flat and wide, claw gouges down both walls higher than a man can reach, bones kicked to the sides.",
   sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.08, 0.1], "kind": "high"}],
   ambush=[{"at": [0.1, 0.2], "kind": "behind_boulder"}], clue=[{"at": [0.0, 0.4], "kind": "claw_height"}])

bp("lair_gnawing_cave", ["gnawing_cave"], ["room"], CHAMBER,
   [ent("s", 0.5, 3.0, main=True), ent("n", 0.68, 3.0), ent("e", 0.6, 2.4, optional=True)],
   [{"id": "bones_named", "at": [0.5, 0.06]}, {"id": "horse_bones", "at": [0.25, 0.3]},
    {"id": "bone_pile", "at": [1.0, 0.88], "anchor": "wall:e", "min_side": 10.5},
    {"id": "lair_carcass", "at": [0.2, 1.0], "facing": "n", "anchor": "wall:s", "min_side": 11.75},
    {"id": "bone_midden", "at": [0.2, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 12.0},
    {"id": "bone_midden", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w", "min_side": 12.0},
    {"id": "bone_midden", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e", "min_side": 12.0},
    {"id": "boulder", "at": [0.91, 0.0], "anchor": "wall:n", "min_side": 12.0}],
   [],
   [[0.5, 0.8], [0.5, 0.35], [0.3, 0.55], [0.7, 0.55]], [{"at": [0.2, 0.12], "kind": "in_bones"}, {"at": [0.2, 0.85], "kind": "carcass"}],
   ch(), [{"id": "gnawed", "weight": 3}, {"id": "fresh_kill", "weight": 1, "remove": ["bone_pile"],
                                          "add": [{"id": "bones_named", "at": [0.7, 0.7]}, {"id": "lair_carcass", "at": [0.8, 1.0], "facing": "n", "anchor": "wall:s", "min_side": 11.75}]}],
   "Where it takes its kills to crack them: bones in drifts against the walls, a flat stone worn smooth by its jaws.",
   cover=[{"at": [0.91, 0.08], "kind": "high"}], ambush=[{"at": [0.9, 0.08], "kind": "behind_boulder"}],
   clue=[{"at": [0.2, 0.05], "kind": "gnawed_armour"}])

bp("lair_bone_pit", ["bone_pit"], ["room"], CHAMBER,
   [ent("s", 0.5, 4.0, main=True), ent("e", 0.4, 3.0), ent("w", 0.7, 2.4)],
   [{"id": "lair_bone_floor", "at": [0.5, 0.5]}, {"id": "bones_named", "at": [0.5, 0.06]},
    {"id": "bone_midden", "at": [0.12, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 12.0},
    {"id": "bone_midden", "at": [0.88, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 12.0},
    {"id": "boulder", "at": [0.0, 0.35], "anchor": "wall:w", "min_side": 12.0}],
   [],
   [[0.5, 0.85], [0.5, 0.2], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.5, 0.45], "kind": "under_bones"}, {"at": [0.5, 0.2], "kind": "named_bones"}],
   ch(), [{"id": "pit", "weight": 3}, {"id": "skull_ring", "weight": 1, "add": [{"id": "bone_pile", "at": "wall"}, {"id": "bone_pile", "at": "wall"}]}],
   "A hollow floored knee-deep in bones: every step crunches and anything listening knows where you are.",
   cover=[{"at": [0.06, 0.35], "kind": "high"}], ambush=[{"at": [0.5, 0.45], "kind": "under_bones"}],
   clue=[{"at": [0.5, 0.06], "kind": "named_bones"}])

bp("lair_nest", ["nest"], ["room"], CHAMBER,
   [ent("s", 0.5, 4.0, main=True), ent("e", 0.75, 2.4, optional=True)],
   [{"id": "lair_great_nest", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "egg_clutch", "at": [0.2, 0.68]},
    {"id": "egg_clutch", "at": [0.8, 0.68]}, {"id": "lair_bedding_hollow", "at": [0.5, 0.3]},
    {"id": "bone_pile", "at": [0.0, 0.9], "anchor": "wall:w", "min_side": 11.0}],
   [],
   [[0.5, 0.85], [0.3, 0.75], [0.7, 0.75]], [{"at": [0.2, 0.8], "kind": "eggs"}, {"at": [0.5, 0.62], "kind": "nest_lining"}],
   ch(age={"remove": ["lair_carcass"], "add": [{"id": "rubble", "at": "wall", "min_side": 11.0}]},
      flood={"water": 0.4, "remove": ["lair_dung"], "add": [{"id": "boulder", "at": "wall", "min_side": 12.0}]},
      occ={"great_beast": {"add": [{"id": "lair_claw_marks", "at": "wall"}, {"id": "bone_pile", "at": "wall", "min_side": 11.0}]}}),
   [{"id": "brooding", "weight": 3}, {"id": "hatched", "weight": 1, "remove": ["egg_clutch"], "add": [{"id": "bones_named", "at": [0.2, 0.68]}]}],
   "A nest the size of a cottage filling the back of the chamber, woven of branches, fur and the gear of the dead, eggs warm at its edge. Not a place to fight: the nest is the room.",
   fight=False, cover=[{"at": [0.5, 0.06], "kind": "low"}], ambush=[{"at": [0.15, 0.7], "kind": "behind_nest"}],
   clue=[{"at": [0.5, 0.1], "kind": "woven_gear"}])

bp("lair_wallow", ["wallow", "drinking_pool"], ["room"], CHAMBER,
   [ent("s", 0.5, 4.0, main=True), ent("n", 0.7, 3.0), ent("w", 0.3, 2.4)],
   [{"id": "lair_wallow", "at": [0.5, 0.4]}, {"id": "pool", "at": [0.75, 0.25]},
    {"id": "lair_rubbing_stone", "at": [0.0, 0.85], "anchor": "wall:w", "min_side": 12.0},
    {"id": "root_mass", "at": [1.0, 0.7], "facing": "w", "anchor": "wall:e", "min_side": 11.25}],
   [{"at": [0.75, 0.25], "kind": "pool_shimmer", "h": 0.0}],
   [[0.5, 0.85], [0.5, 0.2], [0.25, 0.5]], [{"at": [0.5, 0.4], "kind": "in_mud"}],
   ch(flood={"water": 0.6, "remove": ["lair_dung"]}),
   [{"id": "mud", "weight": 3}, {"id": "spring", "weight": 1, "add": [{"id": "pool", "at": [0.25, 0.25]}]}],
   "A spring-fed mud wallow churned by something huge: the mud drags at your boots, and the beast comes here to drink.",
   sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.08, 0.85], "kind": "high"}],
   ambush=[{"at": [0.5, 0.4], "kind": "in_mud"}], clue=[{"at": [0.5, 0.4], "kind": "prints"}])

bp("lair_carcass_store", ["carcass_store"], ["room"], CHAMBER,
   [ent("s", 0.5, 4.0, main=True), ent("e", 0.35, 2.4)],
   [{"id": "horse_bones", "at": [0.3, 0.2]}, {"id": "bones_named", "at": [0.7, 0.1]},
    {"id": "lair_carcass", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w", "min_side": 11.75},
    {"id": "lair_carcass", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w", "min_side": 11.75},
    {"id": "lair_carcass", "at": [0.35, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 11.75},
    {"id": "lair_carcass", "at": [0.7, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 11.75},
    {"id": "bone_pile", "at": [1.0, 0.88], "anchor": "wall:e", "min_side": 10.5},
    {"id": "lair_dung", "at": [1.0, 0.62], "anchor": "wall:e", "min_side": 12.0}],
   [],
   [[0.5, 0.85], [0.5, 0.35], [0.75, 0.5]], [{"at": [0.1, 0.3], "kind": "carcass"}, {"at": [0.7, 0.1], "kind": "carcass"}],
   ch(), [{"id": "larder", "weight": 3}, {"id": "cart_and_horse", "weight": 1, "add": [{"id": "cart", "at": "wall"}]}],
   "Carcasses dragged in and wedged against the walls to ripen: deer, cattle, a horse still in its harness.",
   cover=[{"at": [0.35, 0.05], "kind": "low"}], ambush=[{"at": [0.08, 0.5], "kind": "among_carcasses"}],
   clue=[{"at": [0.7, 0.05], "kind": "harness_brand"}])

bp("lair_whelp_den", ["whelp_den"], ["side", "room"], ([9, 12], [9, 12], [4.0, 5.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.3, 1.6, optional=True)],
   [{"id": "lair_bedding_hollow", "at": [0.5, 0.3]}, {"id": "bones_named", "at": [0.12, 0.12]},
    {"id": "bone_pile", "at": [0.0, 0.08], "anchor": "wall:w", "min_side": 10.5},
    {"id": "bone_pile", "at": [1.0, 0.5], "anchor": "wall:e", "min_side": 10.5},
    {"id": "egg_clutch", "at": [1.0, 0.1], "anchor": "wall:e", "min_side": 11.0}],
   [],
   [[0.5, 0.8], [0.5, 0.35]], [{"at": [0.5, 0.3], "kind": "whelp_bedding"}],
   ch(), [{"id": "litter", "weight": 3}, {"id": "abandoned", "weight": 1, "remove": ["egg_clutch"], "add": [{"id": "rubble", "at": "wall"}]}],
   "A side den where the young sleep in a heap; they are small only next to their mother.",
   ambush=[{"at": [0.06, 0.2], "kind": "litter"}], clue=[{"at": [0.5, 0.3], "kind": "shed_fur"}])

bp("lair_victims_hoard", ["victims_hoard"], ["reward", "secret"], ([8, 12], [8, 12], [4.0, 6.0]),
   [ent("s", 0.5, 2.2, main=True)],
   [{"id": "lair_hoard_mound", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "chest", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"},
    {"id": "armour_stand", "at": [0.92, 0.6]}, {"id": "bone_pile", "at": [0.92, 0.85]}],
   [],
   [[0.5, 0.85], [0.5, 0.6]], [{"at": [0.5, 0.5], "kind": "hoard"}, {"at": [0.1, 0.6], "kind": "chest"}],
   ch(), [{"id": "mound", "weight": 3}, {"id": "scattered", "weight": 1, "add": [{"id": "loot_pile", "at": "wall"}]}],
   "Everything the beast's victims carried, kicked into one heap: coin, steel, a knight's shield with the arms half scraped off.",
   fight=False, clue=[{"at": [0.5, 0.1], "kind": "shield_arms"}])

bp("lair_hunters_camp", ["dead_hunters_camp"], ["key", "room"], ([9, 12], [9, 12], [4.0, 5.0]),
   [ent("s", 0.5, 2.6, main=True), ent("n", 0.15, 2.0, optional=True)],
   [{"id": "hearth_fire", "at": [0.5, 0.3]}, {"id": "bedroll", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"},
    {"id": "bedroll", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"},
    {"id": "map_table", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e", "min_side": 11.0},
    {"id": "sack_pile", "at": [1.0, 0.9], "facing": "w", "anchor": "wall:e"}, {"id": "palisade", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}],
   [{"at": [0.5, 0.3], "kind": "cold_embers", "h": 0.3}],
   [[0.5, 0.85], [0.5, 0.45]], [{"at": [0.9, 0.3], "kind": "map_table"}, {"at": [0.9, 0.85], "kind": "packs"}],
   ch(occ={"great_beast": {"add": [{"id": "bone_midden", "at": "wall"}], "remove": ["hearth_fire", "map_table"]}}),
   [{"id": "camp", "weight": 3}, {"id": "overrun", "weight": 1, "remove": ["palisade"], "add": [{"id": "bone_pile", "at": "wall"}]}],
   "The last camp of a hunting party: a stake wall facing the dark, bedrolls round a dead fire, the leader's map. The key to the old tunnel is on her belt.",
   cover=[{"at": [0.5, 0.05], "kind": "high"}], ambush=[{"at": [0.1, 0.1], "kind": "behind_palisade"}],
   clue=[{"at": [0.9, 0.3], "kind": "hunt_journal"}])

bp("lair_boulder_choke", ["boulder_choke"], ["lever"], ([9, 13], [9, 13], [4.0, 6.0]),
   [ent("s", 0.5, 3.5, main=True), ent("n", 0.5, 3.5)],
   [{"id": "boulder", "at": [0.0, 0.1], "anchor": "wall:w", "min_side": 10.75}, {"id": "boulder", "at": [0.0, 0.3], "anchor": "wall:w", "min_side": 12.0},
    {"id": "boulder", "at": [1.0, 0.85], "anchor": "wall:e", "min_side": 12.0},
    {"id": "collapsed_beam", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}, {"id": "lever", "at": [0.94, 0.5]},
    {"id": "rubble", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w", "min_side": 11.0}],
   [],
   [[0.5, 0.85], [0.5, 0.15]], [{"at": [0.8, 0.3], "kind": "wedge"}],
   ch(), [{"id": "wedged", "weight": 3}, {"id": "roped", "weight": 1, "add": [{"id": "chains", "at": [0.85, 0.3]}]}],
   "Boulders the hunters piled on a shelf above the tunnel, held by one wedged beam: knock it out and the way shuts.",
   sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.08, 0.1], "kind": "high"}],
   ambush=[{"at": [0.15, 0.2], "kind": "behind_boulder"}], clue=[{"at": [0.94, 0.5], "kind": "hunter_mark"}])

bp("lair_great_den", ["great_den"], ["boss"], ([13, 18], [13, 18], [5.5, 6.0]),
   [ent("s", 0.5, 5.0, main=True), ent("e", 0.8, 2.4, optional=True)],
   [{"id": "lair_bedding_hollow", "at": [0.5, 0.3]}, {"id": "lair_claw_marks", "at": [0.25, 0.0], "anchor": "wall:n"},
    {"id": "chest", "at": [0.92, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "bones_named", "at": [0.08, 0.3]},
    {"id": "lair_hoard_mound", "at": [0.15, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 17.0},
    {"id": "loot_pile", "at": [0.75, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 14.5},
    {"id": "lair_rubbing_stone", "at": [0.0, 0.8], "anchor": "wall:w", "min_side": 16.0},
    {"id": "bone_midden", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w", "min_side": 16.0},
    {"id": "bone_midden", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e", "min_side": 16.0},
    {"id": "boulder", "at": [1.0, 0.55], "anchor": "wall:e", "min_side": 16.0}],
   [{"at": [0.5, 0.0], "kind": "hoard_glint", "h": 1.0}],
   [[0.5, 0.75], [0.25, 0.5], [0.75, 0.5]], [{"at": [0.15, 0.2], "kind": "hoard"}, {"at": [0.08, 0.3], "kind": "in_bones"}],
   ch(), [{"id": "hoard_den", "weight": 3}, {"id": "bone_den", "weight": 1, "add": [{"id": "bone_pile", "at": [0.0, 0.55], "anchor": "wall:w", "min_side": 14.5},
                                                                          {"id": "bone_pile", "at": [0.1, 1.0], "anchor": "wall:s", "min_side": 14.5}]}],
   "The great den: a hollow vast enough for the beast to turn round in, its bed scraped in the floor, its hoard heaped in the far corner.",
   sight=[[[0.5, 1.0], [0.5, 0.05]]], cover=[{"at": [0.06, 0.8], "kind": "high"}, {"at": [0.94, 0.55], "kind": "high"}],
   ambush=[{"at": [0.5, 0.3], "kind": "sleeping_beast"}], clue=[{"at": [0.25, 0.0], "kind": "claw_marks"}])

bp("lair_old_tunnel", ["old_tunnel"], ["secret"], ([6, 9], [9, 14], [3.0, 3.5]),
   [ent("s", 0.5, 2.0, main=True), ent("n", 0.5, 1.4)],
   [{"id": "timber_frame", "at": [0.5, 0.3]}, {"id": "timber_frame", "at": [0.5, 0.7]}, {"id": "rubble", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
    {"id": "chest", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}, {"id": "torch_sconce", "at": [0.98, 0.5]}],
   [{"at": [0.98, 0.5], "kind": "dead_sconce", "h": 1.6}],
   [[0.5, 0.85], [0.5, 0.15]], [{"at": [0.88, 0.2], "kind": "chest"}],
   ch(), [{"id": "shored", "weight": 2}, {"id": "fallen", "weight": 1, "remove": ["timber_frame"], "add": [{"id": "collapsed_beam", "at": "wall"}]}],
   "An older, narrower tunnel from before the beast, too tight for it: timber-framed, cut by someone who came here first.",
   fight=False, sight=[[[0.5, 1.0], [0.5, 0.0]]], clue=[{"at": [0.0, 0.2], "kind": "miner_mark"}])

bp("lair_scree_den", ["upper_den", "deeper_den"], ["stair_up", "stair_down"], CHAMBER,
   [ent("s", 0.5, 4.0, main=True), ent("n", 0.7, 3.5)],
   [{"id": "lair_scree_slope", "at": [0.7, 0.5]}, {"id": "boulder", "at": [0.0, 0.15], "anchor": "wall:w", "min_side": 12.0},
    {"id": "boulder", "at": [0.0, 0.6], "anchor": "wall:w", "min_side": 12.0},
    {"id": "bone_pile", "at": [1.0, 0.9], "anchor": "wall:e", "min_side": 10.5}, {"id": "lair_claw_marks", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"}],
   [],
   [[0.5, 0.85], [0.7, 0.15], [0.4, 0.5]], [{"at": [0.85, 0.85], "kind": "bones"}],
   ch(), [{"id": "scree", "weight": 3}, {"id": "raised_den", "weight": 1, "add": [{"id": "lair_bedding_hollow", "at": [0.35, 0.3]}]}],
   "A slope of scree worn into a ramp by the beast's going up and down between dens.",
   cover=[{"at": [0.08, 0.15], "kind": "high"}], ambush=[{"at": [0.12, 0.35], "kind": "behind_boulder"}],
   clue=[{"at": [1.0, 0.4], "kind": "claw_marks"}])

bp("lair_bone_field", ["bone_field"], ["set_piece"], ([9, 15], [9, 15], [4.0, 6.0]),
   [ent("s", 0.5, 5.0, main=True), ent("n", 0.5, 3.0), ent("e", 0.6, 3.0), ent("w", 0.4, 3.0)],
   [{"id": "lair_bone_floor", "at": [0.5, 0.5]}, {"id": "bones_named", "at": [0.2, 0.2]}, {"id": "bones_named", "at": [0.8, 0.8]},
    {"id": "horse_bones", "at": [0.75, 0.3]},
    {"id": "bone_midden", "at": [0.12, 0.12], "min_side": 12.0}, {"id": "bone_midden", "at": [0.88, 0.15], "min_side": 12.0},
    {"id": "bone_midden", "at": [0.88, 0.88], "min_side": 14.0},
    {"id": "lair_carcass", "at": [0.15, 0.88], "min_side": 13.0}, {"id": "statue", "at": [0.28, 0.0], "anchor": "wall:n", "min_side": 10.5},
    {"id": "banner", "at": [0.25, 0.0], "anchor": "wall:n"}],
   [],
   [[0.5, 0.85], [0.5, 0.15], [0.2, 0.5], [0.8, 0.5]], [{"at": [0.3, 0.3], "kind": "under_bones"}, {"at": [0.28, 0.12], "kind": "statue_foot"}],
   ch(), [{"id": "old_battle", "weight": 3}, {"id": "herd_bones", "weight": 1, "remove": ["banner", "statue"], "add": [{"id": "horse_bones", "at": [0.3, 0.75]}, {"id": "horse_bones", "at": [0.6, 0.2]}]}],
   "A cavern floor white with the bones of everything it has killed, an old army's banner and a broken statue among them.",
   sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.4], [1.0, 0.6]]],
   cover=[{"at": [0.12, 0.12], "kind": "low"}, {"at": [0.88, 0.88], "kind": "low"}, {"at": [0.28, 0.06], "kind": "high"}],
   ambush=[{"at": [0.88, 0.25], "kind": "behind_midden"}], clue=[{"at": [0.25, 0.0], "kind": "banner"}])

bp("lair_rubbing_stone", ["rubbing_stone"], ["side", "room"], ([9, 13], [9, 13], [4.0, 6.0]),
   [ent("s", 0.5, 3.0, main=True), ent("n", 0.5, 2.4), ent("e", 0.5, 2.4, optional=True)],
   [{"id": "lair_rubbing_stone", "at": [0.0, 0.12], "anchor": "wall:w", "min_side": 10.0},
    {"id": "lair_claw_marks", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"},
    {"id": "lair_dung", "at": [0.9, 0.0], "anchor": "wall:n", "min_side": 11.0},
    {"id": "bone_pile", "at": [0.2, 1.0], "anchor": "wall:s", "min_side": 10.5}],
   [],
   [[0.5, 0.85], [0.5, 0.2]], [{"at": [0.2, 0.15], "kind": "shed_scales"}],
   ch(age={"remove": ["lair_carcass"], "add": [{"id": "rubble", "at": "wall", "min_side": 12.0}]},
      occ={"great_beast": {"add": [{"id": "lair_claw_marks", "at": "wall"}, {"id": "bone_pile", "at": "wall", "min_side": 12.0}]}}),
   [{"id": "stone", "weight": 3}, {"id": "two_stones", "weight": 1, "add": [{"id": "lair_rubbing_stone", "at": [1.0, 0.85], "anchor": "wall:e", "min_side": 12.0}]}],
   "A pillar of rock polished smooth where the beast rubs itself, hair and scale caught in every crack: it marks its ground here.",
   cover=[{"at": [0.1, 0.12], "kind": "high"}], ambush=[{"at": [0.15, 0.25], "kind": "behind_stone"}],
   clue=[{"at": [0.1, 0.12], "kind": "shed_scales"}])
PROPS = {
    "lair_hoard_mound": {"size": [5.0, 3.5, 1.8], "blocks": True, "cover": "high", "light": False, "climb": True},
    "lair_carcass": {"size": [3.5, 1.8, 1.4], "blocks": True, "cover": "low", "light": False, "climb": True},
    "lair_claw_marks": {"size": [3.0, 0.1, 2.5], "blocks": False, "cover": "", "light": False, "climb": False},
    "lair_wallow": {"size": [8.0, 6.0, 0.0], "blocks": False, "cover": "", "light": False, "climb": False},
    "lair_great_nest": {"size": [7.0, 5.0, 1.5], "blocks": True, "cover": "low", "light": False, "climb": True},
    "lair_bedding_hollow": {"size": [6.0, 5.0, 0.3], "blocks": False, "cover": "", "light": False, "climb": False},
    "lair_bone_floor": {"size": [8.0, 8.0, 0.3], "blocks": False, "cover": "", "light": False, "climb": False},
    "lair_dung": {"size": [1.8, 1.6, 0.6], "blocks": True, "cover": "low", "light": False, "climb": False},
    "lair_rubbing_stone": {"size": [2.0, 2.0, 3.0], "blocks": True, "cover": "high", "light": False, "climb": False},
    "lair_scree_slope": {"size": [4.0, 8.0, 4.0], "blocks": False, "cover": "", "light": False, "climb": True},
}

doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": KIND, "props": PROPS,
  "programme": {"built_for": "a great beast's den",
  "wild_origin": "Water opened this rock, and a great beast dug and rubbed the caves wide enough to fit it. The hunters who came for it stayed as bones",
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


def fit_wall_adds(doc):
    """Fight and boss rooms keep a clear disc and a clear square at their middle (B04, B10, B11): a blocking prop
    that goes to a free wall slot ("at": "wall") in a change or variant comes only once the room's smaller side
    leaves room for it, side >= clear + 2 x its depth (sets "min_side" unless the placement has one)."""
    base = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "data", "themes", "fantasy", "dungeons")
    vocab = {}
    for p in [os.path.join(base, "props.json")] + sorted(glob.glob(os.path.join(base, "blueprints", "*.json"))):
        with open(p, encoding="utf-8") as f:
            vocab.update(json.load(f).get("props", {}))   # the game merges every file's props
    vocab.update(doc["props"])
    for bp in doc["blueprints"]:
        bp["change"] = json.loads(json.dumps(bp["change"]))   # the change blocks are shared between blueprints
        bp["variants"] = json.loads(json.dumps(bp["variants"]))
        boss = "boss" in bp["roles"]
        if not (bp.get("fight") or boss):
            continue
        clear = 12.0 if boss else 8.0
        adds = [p for v in bp["variants"] for p in v.get("add", [])]
        for k, c in bp["change"].items():
            if isinstance(c, dict):
                for blk in (c.values() if k == "occupant" else [c]):
                    if isinstance(blk, dict):
                        adds += blk.get("add", [])
        for p in adds:
            rec = vocab[p.get("prop", p.get("id"))]
            if p.get("at") != "wall" or "min_side" in p or not p.get("blocks", rec["blocks"]):
                continue
            depth = math.ceil(float(rec["size"][1]) * 4.0 - 1e-6) / 4.0   # on the validator's 0.25 m grid
            side = clear + 2.0 * depth
            if side > min(bp["size"]["w"][0], bp["size"]["d"][0]):
                p["min_side"] = side
    return doc


sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(fit_wall_adds(doc)), sys.stdout, indent=1)
print()
