"""Authoring source of data/themes/fantasy/dungeons/blueprints/cave.json (run: python3 -I -B this.py > out)."""
import json, sys

KIND = "cave"

def W(pid, side, at, facing=None, **kw):
    """A prop against a wall: side n/s/e/w, `at` the position along that wall (u for n/s, v for e/w)."""
    face = facing or {"n": "s", "s": "n", "e": "w", "w": "e"}[side]
    uv = {"n": [at, 0.0], "s": [at, 1.0], "e": [1.0, at], "w": [0.0, at]}[side]
    return dict({"id": pid, "at": uv, "facing": face, "anchor": "wall:" + side}, **kw)

def P(pid, u, v, facing="n", **kw):
    return dict({"id": pid, "at": [u, v], "facing": facing}, **kw)

def F(pid):
    return {"id": pid, "at": "wall"}

def MAIN(w=3.0):
    return {"side": "s", "at": 0.5, "w": w, "main": True}

def E(side, at=0.5, w=2.2, **kw):
    return dict({"side": side, "at": at, "w": w}, **kw)

# what later occupants do to any chamber of a cave (nobody built it; they only move in)
BEASTS = {"add": [F("bone_midden"), F("bone_pile")]}
GOBLINS = {"add": [F("campfire"), F("sack_pile"), F("bone_pile")], "remove": ["fungus_cluster"]}
BANDITS = {"add": [F("bedroll"), F("campfire"), F("crate")]}
VERMIN = {"add": [F("egg_clutch"), F("web_mass")]}

def occ(**over):
    o = {"beasts": BEASTS, "goblins": GOBLINS, "bandits": BANDITS, "vermin": VERMIN}
    o.update(over)
    return o

SMALL = {"beasts": {"add": [F("bone_pile")]}, "goblins": {"add": [F("sack_pile")]}, "bandits": {"add": [F("bedroll")]},
         "vermin": {"add": [F("egg_clutch")]}}

def ch(age=None, flood=None, fire=None, small=False, **over):
    return {"age": age or {"add": [F("rubble"), F("stalagmite")]},
            "flood": flood or {"water": 0.5, "remove": ["fungus_cluster", "bedroll"]},
            "fire": fire or {"char": True, "remove": ["fungus_cluster", "web_mass", "root_mass"]},
            "occupant": dict(SMALL, **over) if small else occ(**over)}

# Fight rooms fit the PC generator's 9-11.75 m rooms (boss 13-14.5 m; B11, B12): at the smallest size only thin things
# along the walls and the heavy stone in two corners; more comes with "min_side" as the chamber is stretched. A change's
# blocking prop goes to the room's one spare spot (changes never meet, so they share it), placed from MS m.
MS = 11.0

def S(pid, spot, ms=MS):
    """A blocking prop at a fight room's spare spot (u, v, anchor, facing), placed from ms m."""
    u, v, anchor, facing = spot
    return {"id": pid, "at": [u, v], "facing": facing, "anchor": anchor, "min_side": ms}

def M(r, ms=MS):
    """A placement that comes only once the room's smaller side reaches ms m."""
    return dict(r, min_side=ms)

def fch(spot, ms=MS, age=None, flood=None, **over):
    """ch() for a fight room: every blocking add at the spare spot."""
    o = {"beasts": {"add": [S("bone_pile", spot, ms), F("bones_named")]},
         "goblins": {"add": [S("campfire", spot, ms), F("bedroll")], "remove": ["fungus_cluster"]},
         "bandits": {"add": [S("campfire", spot, ms), F("bedroll")]},
         "vermin": {"add": [S("egg_clutch", spot, ms)]}}
    o.update(over)
    return {"age": age or {"add": [S("rubble", spot, ms)]},
            "flood": flood or {"water": 0.5, "remove": ["fungus_cluster", "bedroll"]},
            "fire": {"char": True, "remove": ["fungus_cluster", "web_mass", "root_mass"]},
            "occupant": o}


def R(id, purposes, roles, size, props, lights, patrol, loot, doc, fight=True, ents=None, sight=None, cover=None,
      ambush=None, clues=None, change=None, variants=None, stretch=1.4):
    return {"id": id, "kinds": [KIND], "purposes": purposes, "roles": roles, "fight": fight,
            "size": {"w": size[0], "d": size[1], "h": size[2]}, "mirror": True, "turn": True, "stretch": stretch,
            "entrances": ents or [MAIN()], "props": props, "lights": lights,
            "sight": sight or [[[0.5, 1.0], [0.5, 0.0]]], "cover": cover or [], "patrol": patrol,
            "ambush": ambush or [], "loot": loot, "clue_spots": clues or [{"at": [0.0, 0.3], "kind": "draught"}],
            "change": change or ch(), "variants": variants, "doc": doc}

PROPS = {
    "guano_heap": {"size": [2.4, 2.0, 0.5], "blocks": True, "cover": "low", "light": False, "climb": True},
    "sink_hole": {"size": [3.0, 3.0, 0.0], "blocks": True, "cover": "", "light": False, "climb": False},
    "chasm_edge": {"size": [10.0, 4.0, 0.0], "blocks": True, "cover": "", "light": False, "climb": False},
    "flowstone": {"size": [2.4, 0.8, 2.4], "blocks": True, "cover": "high", "light": False, "climb": True},
}

DARK = [{"at": [0.5, 0.3], "kind": "glowworms", "h": 3.0}]  # no fire: only the faint roof glow

B = []
B.append(R("cave_mouth", ["cave_mouth"], ["entrance"], ([9, 12], [9, 12], [4, 6]),
  [M(W("boulder", "e", 0.8)), M(W("stalagmite", "e", 0.2)), W("stalagmite", "w", 0.2), W("stalagmite", "w", 0.75),
   M(W("root_mass", "n", 0.15)), W("flowstone", "n", 0.82), W("bones_named", "s", 0.15, "n")],
  [{"at": [0.5, 0.95], "kind": "daylight", "h": 4.0}], [[0.5, 0.85], [0.5, 0.35], [0.7, 0.4]],
  [{"at": [0.12, 0.3], "kind": "behind_stalagmite"}],
  "The cave mouth: daylight falling in over stalagmites, flowstone and (in a wider mouth) roots and a fallen boulder, the floor running back into the dark.",
  ents=[MAIN(4.0), E("n", 0.45, 3.0)], cover=[{"at": [0.06, 0.2], "kind": "high"}, {"at": [0.06, 0.75], "kind": "high"}],
  ambush=[{"at": [0.1, 0.1], "kind": "behind_stalagmite"}, {"at": [0.9, 0.8], "kind": "behind_boulder"}],
  clues=[{"at": [0.15, 0.0], "kind": "roots"}],
  change=fch((1.0, 0.5, "wall:e", "w")),
  variants=[{"id": "plain", "weight": 3}, {"id": "overhung", "weight": 1, "remove": ["flowstone"], "add": [M(W("root_mass", "n", 0.82))]},
            {"id": "boulder_strewn", "weight": 1, "remove": ["flowstone"], "add": [M(W("boulder", "n", 0.82))]}]))
B.append(R("cave_rising_passage", ["rising_passage"], ["stair_up"], ([6, 9], [9, 13], [3.5, 6]),
  [W("rubble", "w", 0.3), W("rubble", "w", 0.65), W("stalagmite", "e", 0.2), W("stalagmite", "e", 0.85), W("flowstone", "e", 0.5)],
  DARK, [[0.55, 0.85], [0.55, 0.15]], [{"at": [0.5, 0.5], "kind": "dropped_pack"}],
  "A passage climbing toward the surface over its own fallen stone, flowstone down one wall.",
  fight=False, ents=[MAIN(2.4), E("n", 0.55, 2.2)], sight=[[[0.55, 1.0], [0.55, 0.0]]],
  ambush=[{"at": [0.85, 0.65], "kind": "behind_flowstone"}], change=ch(age={"add": [F("rubble")]}, small=True),
  variants=[{"id": "plain", "weight": 2}, {"id": "rooty", "weight": 1, "add": [W("root_mass", "n", 0.18)]}]))
B.append(R("cave_sinkhole", ["sinkhole"], ["stair_down"], ([9, 12], [9, 12], [4, 6]),
  [P("sink_hole", 0.5, 0.35), P("ladder", 0.5, 0.55, "s"), W("stalagmite", "n", 0.12), W("stalagmite", "n", 0.88),
   W("boulder", "w", 0.75), W("rubble", "e", 0.75, "w")],
  DARK, [[0.5, 0.85], [0.2, 0.4], [0.8, 0.4]], [{"at": [0.25, 0.35], "kind": "lip"}],
  "A sinkhole in the floor dropping to the next level; a rope (or a ladder someone left) at the lip.",
  fight=False, ents=[MAIN(2.4), E("e", 0.35)], sight=[[[0.5, 1.0], [0.5, 0.2]]], ambush=[{"at": [0.12, 0.12], "kind": "corner"}],
  clues=[{"at": [0.5, 0.35], "kind": "draught_from_below"}], change=ch(small=True),
  variants=[{"id": "plain", "weight": 2}, {"id": "funnel", "weight": 1, "add": [F("rubble")]}]))
B.append(R("cave_grotto", ["grotto", "fungus_grotto"], ["room"], ([9, 12], [9, 12], [4, 6]),
  [W("stalagmite", "n", 0.2), W("stalagmite", "n", 0.8), W("stalagmite", "w", 0.25), M(W("stalagmite", "e", 0.7)),
   M(W("boulder", "w", 0.8)), M(W("fungus_cluster", "n", 0.5), 10.5), W("bones_named", "e", 0.3)],
  [{"at": [0.5, 0.04], "kind": "fungus_glow", "h": 0.8}, {"at": [0.2, 0.04], "kind": "fungus_glow", "h": 0.8}],
  [[0.5, 0.8], [0.35, 0.4], [0.65, 0.4]], [{"at": [0.5, 0.08], "kind": "crevice"}],
  "A grotto off the way: stalagmites round its edge, pale fungus glowing on the wet stone, a boulder in one corner once the grotto is wide.",
  cover=[{"at": [0.06, 0.25], "kind": "high"}], ambush=[{"at": [0.1, 0.1], "kind": "behind_stalagmite"}],
  change=fch((1.0, 0.07, "wall:e", "s")),
  variants=[{"id": "plain", "weight": 2},
            {"id": "fungus_garden", "weight": 2, "add": [M(W("fungus_cluster", "s", 0.15, "n")), M(W("fungus_cluster", "s", 0.85, "n")), M(W("fungus_cluster", "w", 0.5))]},
            {"id": "drip_pool", "weight": 1, "add": [P("pool", 0.5, 0.5)]}]))
B.append(R("cave_dripstone_hall", ["dripstone_hall"], ["room"], ([9, 12], [9, 14], [4, 6]),
  [W("stalagmite", "n", 0.18), M(W("stalagmite", "n", 0.32), 10.5), M(W("stalagmite", "n", 0.68), 10.5), W("stalagmite", "n", 0.82),
   W("flowstone", "w", 0.17), M(W("flowstone", "e", 0.5)), P("pool", 0.5, 0.45)],
  DARK, [[0.5, 0.85], [0.5, 0.45], [0.3, 0.2], [0.7, 0.2]], [{"at": [0.06, 0.2], "kind": "flowstone_crack"}],
  "A hall of dripstone: a row of stalagmites along the far wall (thicker as the hall widens), flowstone down the sides, a pool where the drips land.",
  ents=[MAIN(), E("e", 0.15), E("w", 0.85)], sight=[[[0.5, 1.0], [0.5, 0.05]], [[0.0, 0.85], [1.0, 0.15]]],
  cover=[{"at": [0.18, 0.05], "kind": "high"}, {"at": [0.82, 0.05], "kind": "high"}, {"at": [0.05, 0.2], "kind": "high"}],
  ambush=[{"at": [0.25, 0.08], "kind": "behind_stalagmite"}, {"at": [0.75, 0.08], "kind": "behind_stalagmite"}],
  change=fch((1.0, 0.8, "wall:e", "w")),
  variants=[{"id": "plain", "weight": 3}, {"id": "curtained", "weight": 1, "add": [M(W("flowstone", "n", 0.5), 10.5)]},
            {"id": "dry", "weight": 1, "remove": ["pool"], "add": [M(W("rubble", "w", 0.5, "e"))]}]))
B.append(R("cave_bat_roost", ["bat_roost"], ["room"], ([9, 12], [9, 12], [4, 6]),
  [M(W("guano_heap", "n", 0.2)), M(W("guano_heap", "n", 0.8)), W("stalagmite", "w", 0.75), M(W("stalagmite", "e", 0.4)),
   W("bones_named", "e", 0.75), M(W("rubble", "w", 0.5, "e"))],
  DARK, [[0.5, 0.8], [0.5, 0.35]], [{"at": [0.3, 0.1], "kind": "guano"}],
  "A high chamber where the bats hang: the reek, the rustle overhead, guano heaped under the roost once the chamber is wide.",
  ents=[MAIN(), E("w", 0.15)], cover=[{"at": [0.06, 0.75], "kind": "high"}], ambush=[{"at": [0.5, 0.1], "kind": "from_above"}],
  clues=[{"at": [0.5, 0.0], "kind": "bats_leave_this_way"}],
  change=fch((0.5, 0.0, "wall:n", "s")),
  variants=[{"id": "plain", "weight": 2}, {"id": "deep_guano", "weight": 1, "add": [M(W("guano_heap", "w", 0.8))], "remove": ["stalagmite"]}]))
B.append(R("cave_pool_cave", ["pool_cave", "spring"], ["room", "side"], ([9, 12], [9, 12], [4, 6]),
  [P("pool", 0.5, 0.3), M(W("flowstone", "n", 0.5), 10.5), W("stalagmite", "n", 0.15), W("stalagmite", "w", 0.75),
   M(W("stalagmite", "e", 0.45)), M(W("fungus_cluster", "s", 0.85, "n")), M(W("boulder", "w", 0.2))],
  [{"at": [0.85, 0.96], "kind": "fungus_glow", "h": 0.8}], [[0.5, 0.8], [0.3, 0.55], [0.7, 0.55]],
  [{"at": [0.5, 0.3], "kind": "underwater"}],
  "A still pool under flowstone falls, cold enough to hurt; the spring that feeds it ticks somewhere in the rock.",
  cover=[{"at": [0.06, 0.75], "kind": "high"}], ambush=[{"at": [0.5, 0.3], "kind": "under_water"}],
  clues=[{"at": [0.5, 0.0], "kind": "water_sound"}],
  change=fch((0.8, 0.0, "wall:n", "s"), flood={"water": 1.0, "remove": ["fungus_cluster"]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "two_pools", "weight": 1, "add": [P("pool", 0.5, 0.65)]}]))
B.append(R("cave_crystal_pocket", ["crystal_pocket"], ["room"], ([9, 12], [9, 12], [4, 6]),
  [W("crystal_cluster", "n", 0.2), M(W("crystal_cluster", "n", 0.5), 10.5), W("crystal_cluster", "n", 0.8), W("crystal_cluster", "w", 0.2),
   M(W("crystal_cluster", "e", 0.35)), W("crystal_cluster", "w", 0.8), M(W("boulder", "e", 0.8))],
  [{"at": [0.2, 0.04], "kind": "crystal_glow", "h": 1.0}, {"at": [0.04, 0.8], "kind": "crystal_glow", "h": 1.0}],
  [[0.5, 0.8], [0.5, 0.35]], [{"at": [0.2, 0.1], "kind": "crystal"}, {"at": [0.1, 0.8], "kind": "crystal"}],
  "A pocket lined with crystal that throws back any light; the kind of place things that like shiny stones come to.",
  ents=[MAIN(2.4)], cover=[{"at": [0.05, 0.2], "kind": "high"}], ambush=[{"at": [0.1, 0.1], "kind": "glare"}],
  clues=[{"at": [0.5, 0.0], "kind": "chipped_crystal"}],
  change=fch((0.35, 0.0, "wall:n", "s"), goblins={"add": [S("loot_pile", (0.35, 0.0, "wall:n", "s")), F("bones_named")], "remove": ["crystal_cluster"]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "geode", "weight": 1, "add": [M(W("crystal_cluster", "s", 0.2, "n")), M(W("crystal_cluster", "s", 0.8, "n"))]}]))
B.append(R("cave_crawlspace", ["crawlspace", "bone_nook"], ["side"], ([6, 9], [6, 9], [3, 3.5]),
  [W("rubble", "w", 0.3), W("bone_pile", "n", 0.7), W("stalagmite", "e", 0.5)],
  DARK, [[0.5, 0.8], [0.5, 0.45]], [{"at": [0.6, 0.25], "kind": "bones"}],
  "A low crawl ending in a nook where something drags its kills, or where a draught leads on.",
  fight=False, ents=[MAIN(2.0), E("n", 0.3, 1.4)], ambush=[{"at": [0.85, 0.15], "kind": "low_crevice"}],
  change=ch(age={"add": [F("rubble")]}, small=True, beasts={"add": [F("bone_pile"), F("bone_pile")]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "bone_nook", "weight": 1, "add": [W("bones_named", "s", 0.2, "n")]}]))
B.append(R("cave_lost_cache", ["lost_cache", "sealed_grotto"], ["reward", "secret"], ([7, 10], [7, 10], [3, 5]),
  [W("chest", "n", 0.3), W("sack_pile", "n", 0.72), W("crystal_cluster", "e", 0.4), W("bedroll", "w", 0.55, "e")],
  [{"at": [0.95, 0.4], "kind": "crystal_glow", "h": 1.0}], [[0.5, 0.8], [0.5, 0.45]],
  [{"at": [0.3, 0.12], "kind": "chest"}, {"at": [0.72, 0.15], "kind": "sack"}],
  "Someone's cache in a dry pocket, or a grotto walled up behind loose stone: a chest, sacks, a bedroll never slept in again.",
  fight=False, ents=[MAIN(2.0)], clues=[{"at": [0.5, 1.0], "kind": "stacked_stones"}], change=ch(age={"add": [F("rubble")]}, small=True),
  variants=[{"id": "cache", "weight": 2}, {"id": "sealed", "weight": 1, "add": [W("rubble", "s", 0.15, "n")]}]))
B.append(R("cave_fallen_explorer", ["fallen_explorer"], ["key"], ([9, 12], [9, 12], [4, 6]),
  [W("collapsed_beam", "n", 0.2), M(W("rubble", "n", 0.78), 10.5), W("bones_named", "n", 0.15), W("bedroll", "w", 0.4, "e"), M(W("campfire", "w", 0.75)),
   W("sack_pile", "e", 0.2), W("plan_fragment", "e", 0.6), W("stalagmite", "e", 0.85)],
  DARK, [[0.5, 0.8], [0.5, 0.4]], [{"at": [0.2, 0.12], "kind": "body"}, {"at": [0.9, 0.2], "kind": "pack"}],
  "Where an explorer's luck ran out under a roof fall: the fallen beam, his pack, the key and his last notes still on him; his cold fire once the chamber is wide.",
  cover=[{"at": [0.2, 0.04], "kind": "low"}], ambush=[{"at": [0.85, 0.1], "kind": "behind_rubble"}],
  clues=[{"at": [0.95, 0.6], "kind": "notes"}], change=fch((0.0, 0.35, "wall:w", "e")),
  variants=[{"id": "plain", "weight": 2}, {"id": "dug_out", "weight": 1, "remove": ["collapsed_beam"], "add": [W("timber_prop", "n", 0.25)]}]))
B.append(R("cave_boulder_choke", ["boulder_choke"], ["lever"], ([9, 12], [9, 12], [4, 6]),
  [M(W("boulder", "n", 0.82)), W("lever", "n", 0.55), W("timber_prop", "n", 0.65), M(W("rubble", "e", 0.4, "w")),
   W("stalagmite", "w", 0.75), M(W("boulder", "e", 0.8))],
  DARK, [[0.5, 0.8], [0.5, 0.35]], [{"at": [0.55, 0.06], "kind": "wedge"}],
  "A choke where boulders hang wedged in a cleft; knock out the timber wedge and the way below opens (or closes).",
  ents=[MAIN(), E("w", 0.15)], cover=[{"at": [0.06, 0.75], "kind": "high"}], ambush=[{"at": [0.9, 0.1], "kind": "corner"}],
  clues=[{"at": [0.65, 0.0], "kind": "wedge_marks"}], change=fch((0.25, 0.0, "wall:n", "s")),
  variants=[{"id": "plain", "weight": 2}, {"id": "roped", "weight": 1, "add": [W("chains", "n", 0.45)]}]))
B.append(R("cave_great_cavern", ["great_cavern"], ["boss"], ([13, 16], [13, 16], [5, 6]),
  [W("stalagmite", "n", 0.1), W("stalagmite", "n", 0.27), W("stalagmite", "n", 0.73), W("stalagmite", "n", 0.9),
   M(W("boulder", "w", 0.2), 14.5), W("flowstone", "w", 0.85), W("bones_named", "n", 0.5), M(W("bone_pile", "n", 0.5), 14.5),
   P("pool", 0.5, 0.75)],
  [{"at": [0.04, 0.85], "kind": "crystal_glow", "h": 1.0}, {"at": [0.9, 0.04], "kind": "crystal_glow", "h": 1.0}],
  [[0.5, 0.85], [0.3, 0.45], [0.7, 0.45], [0.5, 0.25]], [{"at": [0.5, 0.08], "kind": "hoard"}],
  "The great cavern at the bottom of the cave: a roof lost in the dark, stalagmites along the back like a ruined hall, the owner's bones heaped at the back.",
  ents=[MAIN(4.0), E("e", 0.45, 3.0)], sight=[[[0.5, 1.0], [0.5, 0.05]], [[0.0, 0.5], [1.0, 0.5]]],
  cover=[{"at": [0.27, 0.04], "kind": "high"}, {"at": [0.73, 0.04], "kind": "high"}, {"at": [0.04, 0.85], "kind": "high"}],
  ambush=[{"at": [0.1, 0.06], "kind": "behind_stalagmite"}, {"at": [0.9, 0.06], "kind": "behind_stalagmite"}],
  clues=[{"at": [0.5, 0.0], "kind": "claw_marks"}],
  change=fch((0.38, 0.0, "wall:n", "s"), 14.5, age={"add": [S("stalagmite", (0.38, 0.0, "wall:n", "s"), 14.5)]},
             vermin={"add": [S("web_mass", (0.38, 0.0, "wall:n", "s"), 14.5), F("bones_named")]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "dry", "weight": 1, "remove": ["pool"], "add": [M(W("flowstone", "w", 0.5), 14.5)]}]))
B.append(R("cave_underground_lake", ["underground_lake"], ["set_piece"], ([9, 12], [9, 14], [4, 6]),
  [P("pool", 0.3, 0.25), P("pool", 0.7, 0.25), P("pool", 0.5, 0.4), P("pool", 0.3, 0.55), P("pool", 0.7, 0.55),
   W("stalagmite", "w", 0.2), M(W("stalagmite", "e", 0.2)), M(W("boulder", "w", 0.8)), M(W("flowstone", "n", 0.5), 10.5),
   M(W("fungus_cluster", "n", 0.85), 10.5), W("crystal_cluster", "n", 0.15)],
  [{"at": [0.85, 0.04], "kind": "fungus_glow", "h": 0.8}, {"at": [0.15, 0.04], "kind": "crystal_glow", "h": 1.0}],
  [[0.5, 0.85], [0.2, 0.45], [0.8, 0.45]], [{"at": [0.5, 0.4], "kind": "lake_bed"}, {"at": [0.15, 0.1], "kind": "shore"}],
  "A black lake filling most of the chamber, shallow at the near shore; the far bank glints and the water hides the floor.",
  ents=[MAIN(3.5), E("e", 0.55)], cover=[{"at": [0.05, 0.2], "kind": "high"}],
  ambush=[{"at": [0.5, 0.35], "kind": "under_water"}], clues=[{"at": [0.5, 0.0], "kind": "water_line"}],
  change=fch((0.29, 0.0, "wall:n", "s"), flood={"water": 1.6, "remove": ["fungus_cluster"]}),
  variants=[{"id": "lake", "weight": 3}, {"id": "low_water", "weight": 1, "remove": ["pool"], "add": [P("pool", 0.5, 0.3)]}]))
B.append(R("cave_chasm", ["chasm"], ["set_piece"], ([9, 12], [9, 12], [4, 6]),
  [W("walkway_rail", "e", 0.25, "w"), W("walkway_rail", "e", 0.75, "w"), M(W("stalagmite", "w", 0.15)), M(W("stalagmite", "w", 0.8)),
   W("stalagmite", "n", 0.2), M(W("boulder", "n", 0.8)), M(W("flowstone", "w", 0.65)), W("ladder", "e", 0.5, "w")],
  DARK, [[0.4, 0.85], [0.4, 0.4], [0.2, 0.6]], [{"at": [0.9, 0.5], "kind": "ledge"}],
  "The brink of a chasm: the chamber's far side opens on a drop whose far wall is lost in the dark, a rail of old timbers along the edge, a ladder bolted at the brink going down.",
  ents=[MAIN(3.0), E("w", 0.35)], sight=[[[0.4, 1.0], [0.4, 0.0]]], cover=[{"at": [0.2, 0.04], "kind": "high"}],
  ambush=[{"at": [0.1, 0.1], "kind": "behind_stalagmite"}], clues=[{"at": [0.95, 0.5], "kind": "updraught"}],
  change=fch((0.45, 0.0, "wall:n", "s")),
  variants=[{"id": "plain", "weight": 2}, {"id": "bridged", "weight": 1, "add": [W("bridge_deck", "e", 0.5, "w")]}]))
doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": KIND,
  "programme": {"built_for": "shelter",
  "wild_origin": "Nobody built this: water cut it through the rock, and every creature since has used it for shelter",
    "rooms": [
      {"purpose": "cave_mouth", "count": [1, 1], "zone": "entry", "roles": ["entrance"], "required": True},
      {"purpose": "rising_passage", "count": [0, 1], "zone": "entry", "roles": ["stair_up"]},
      {"purpose": "bat_roost", "count": [0, 2], "zone": "entry", "roles": ["room"]},
      {"purpose": "grotto", "count": [1, 8], "zone": "any", "roles": ["room"], "required": True},
      {"purpose": "fungus_grotto", "count": [0, 2], "zone": "mid", "roles": ["room"]},
      {"purpose": "dripstone_hall", "count": [0, 3], "zone": "any", "roles": ["room"]},
      {"purpose": "pool_cave", "count": [0, 3], "zone": "mid", "roles": ["room"]},
      {"purpose": "spring", "count": [0, 1], "zone": "any", "roles": ["room", "side"]},
      {"purpose": "crystal_pocket", "count": [0, 2], "zone": "deep", "roles": ["room"]},
      {"purpose": "crawlspace", "count": [0, 6], "zone": "any", "roles": ["side"]},
      {"purpose": "bone_nook", "count": [0, 4], "zone": "any", "roles": ["side"]},
      {"purpose": "fallen_explorer", "count": [0, 1], "zone": "mid", "roles": ["key"]},
      {"purpose": "boulder_choke", "count": [0, 2], "zone": "any", "roles": ["lever"]},
      {"purpose": "lost_cache", "count": [0, 3], "zone": "deep", "roles": ["reward"]},
      {"purpose": "sealed_grotto", "count": [0, 3], "zone": "any", "roles": ["secret"]},
      {"purpose": "sinkhole", "count": [0, 1], "zone": "deep", "roles": ["stair_down"]},
      {"purpose": "chasm", "count": [0, 1], "zone": "mid", "roles": ["set_piece"]},
      {"purpose": "underground_lake", "count": [0, 1], "zone": "deep", "roles": ["set_piece"]},
      {"purpose": "great_cavern", "count": [1, 1], "zone": "deep", "roles": ["boss"], "required": True}],
    "near": [["bat_roost", "cave_mouth"], ["spring", "pool_cave"], ["pool_cave", "underground_lake"], ["lost_cache", "fallen_explorer"],
             ["fungus_grotto", "spring"], ["bone_nook", "great_cavern"], ["rising_passage", "cave_mouth"]],
    "far": [["cave_mouth", "great_cavern"], ["sealed_grotto", "cave_mouth"], ["crystal_pocket", "cave_mouth"]],
    "reuse": {"beasts": {"grotto": "den", "bone_nook": "kill_pile", "great_cavern": "lair"},
              "goblins": {"dripstone_hall": "warren_hall", "cave_mouth": "lookout", "crystal_pocket": "shiny_hoard"},
              "bandits": {"grotto": "hideout", "lost_cache": "stash", "cave_mouth": "watch_fire"},
              "vermin": {"bat_roost": "nest", "crawlspace": "nest"}}},
  "props": PROPS,
  "blueprints": B}
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(doc), sys.stdout, indent=1)
print()
