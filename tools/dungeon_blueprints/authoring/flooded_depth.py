"""Authoring source of data/themes/fantasy/dungeons/blueprints/flooded_depth.json (run: python3 -I -B this.py > out).

A flooded depth was formed, not built: an underground river ate a great hollow out of the limestone. Wellfolk and
fenfolk cut pump galleries, shrines and a village on its ledges to draw its water; then the river rose and drowned
them. Big volumes: the drowned lake, causeways across it, ledges you look down from, a waterfall.
"""
import json, sys

KIND = "flooded_depth"


def ent(side, at=0.5, w=2.0, main=False, optional=False):
    e = {"side": side, "at": at, "w": w}
    if main:
        e["main"] = True
    if optional:
        e["optional"] = True
    return e


DROWNED = {"add": [{"id": "bone_pile", "at": "wall"}, {"id": "flood_weed", "at": "wall"}], "remove": ["torch_sconce", "campfire", "lantern_post"]}
BEASTS = {"add": [{"id": "egg_clutch", "at": "wall"}], "remove": ["lantern_post", "torch_sconce"]}
CULT = {"add": [{"id": "ritual_circle", "at": [0.5, 0.6]}, {"id": "candles", "at": "wall"}]}


def ch(age=None, flood=None, fire=None, occ=None):
    o = {"drowned": DROWNED, "beasts": BEASTS, "cult": CULT}
    o.update(occ or {})
    return {"age": age or {"remove": ["torch_sconce", "lantern_post"], "add": [{"id": "stalagmite", "at": "wall"}]},
            "flood": flood or {"water": 0.7, "remove": ["candles", "campfire", "torch_sconce"], "add": [{"id": "flood_weed", "at": "wall"}]},
            "fire": fire or {"char": True, "remove": ["flood_weed", "sack_pile"]},
            "occupant": o}


B = []


def bp(id, purposes, roles, size, entrances, props, lights, patrol, loot, change, variants, doc, fight=False, sight=None,
       cover=None, ambush=None, clue=None, stretch=1.25):
    B.append({"id": id, "kinds": [KIND], "purposes": purposes, "roles": roles, "fight": fight,
              "size": {"w": size[0], "d": size[1], "h": size[2]}, "mirror": True, "turn": True, "stretch": stretch,
              "entrances": entrances, "props": props, "lights": lights,
              "sight": sight or [[[0.5, 1.0], [0.5, 0.1]]], "cover": cover or [], "patrol": patrol,
              "ambush": ambush or [], "loot": loot, "clue_spots": clue or [], "change": change, "variants": variants,
              "doc": doc})


bp("flood_dripping_shaft", ["dripping_shaft"], ["entrance"], ([12, 16], [12, 16], [8.0, 14.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.5, 2.4), ent("e", 0.7, 1.4, optional=True)],
   [{"id": "stair_flight", "at": [0.0, 0.5], "facing": "n", "anchor": "wall:w"}, {"id": "pool", "at": [0.75, 0.25]},
    {"id": "stalagmite", "at": [0.95, 0.05]}, {"id": "flood_weed", "at": [1.0, 0.45], "facing": "w", "anchor": "wall:e"},
    {"id": "lantern_post", "at": [0.25, 0.92]}],
   [{"at": [0.5, 0.0], "kind": "daylight_shaft", "h": 12.0}, {"at": [0.25, 0.92], "kind": "lantern", "h": 2.0}],
   [[0.5, 0.8], [0.5, 0.3], [0.75, 0.55]], [{"at": [0.75, 0.25], "kind": "drip_pool"}],
   ch(), [{"id": "wet_steps", "weight": 3}, {"id": "rope_down", "weight": 2, "remove": ["stair_flight"], "add": [{"id": "ladder", "at": [0.1, 0.5]}]}],
   "A shaft dripping down from the surface well, wet steps cut down its side, a drip pool where the light lands.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]]], ambush=[{"at": [0.92, 0.1], "kind": "behind_stalagmite"}],
   clue=[{"at": [0.0, 0.2], "kind": "well_mark"}])

bp("flood_lake_causeway", ["drowned_lake", "causeway"], ["hall", "junction"], ([30, 40], [30, 40], [12.0, 18.0]),
   [ent("s", 0.5, 3.5, main=True), ent("n", 0.5, 3.0), ent("e", 0.75, 2.2), ent("w", 0.75, 2.2)],
   [{"id": "flood_lake", "at": [0.2, 0.3]}, {"id": "flood_lake", "at": [0.8, 0.3]},
    {"id": "bridge_deck", "at": [0.5, 0.3]}, {"id": "stalagmite", "at": [0.06, 0.9]}, {"id": "stalagmite", "at": [0.94, 0.9]},
    {"id": "lantern_post", "at": [0.45, 0.55]}, {"id": "lantern_post", "at": [0.55, 0.05]}],
   [{"at": [0.45, 0.55], "kind": "lantern", "h": 2.0}, {"at": [0.55, 0.05], "kind": "lantern", "h": 2.0}, {"at": [0.5, 0.3], "kind": "water_glow", "h": 0.0}],
   [[0.5, 0.85], [0.5, 0.55], [0.5, 0.1], [0.2, 0.75], [0.8, 0.75]], [{"at": [0.5, 0.3], "kind": "causeway_wreck"}],
   ch(flood={"water": 0.9, "remove": ["lantern_post", "bridge_deck"]}),
   [{"id": "causeway", "weight": 3}, {"id": "islands", "weight": 2, "add": [{"id": "flood_island", "at": [0.2, 0.3]}, {"id": "flood_island", "at": [0.8, 0.3]}]},
    {"id": "broken_causeway", "weight": 1, "remove": ["bridge_deck"], "add": [{"id": "rubble", "at": [0.5, 0.45]}]}],
   "The drowned lake: black water to either side of a causeway the wellfolk built straight across it, lanterns at each end. You see the far shore long before you reach it.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.75], [1.0, 0.75]], [[0.1, 0.9], [0.9, 0.05]]],
   cover=[{"at": [0.06, 0.9], "kind": "high"}, {"at": [0.94, 0.9], "kind": "high"}],
   ambush=[{"at": [0.2, 0.3], "kind": "under_water"}, {"at": [0.8, 0.3], "kind": "under_water"}],
   clue=[{"at": [0.55, 0.05], "kind": "causeway_stone"}])

bp("flood_lake_shore", ["drowned_lake", "island"], ["hall", "room"], ([28, 36], [28, 36], [12.0, 16.0]),
   [ent("s", 0.3, 3.5, main=True), ent("n", 0.15, 2.4), ent("w", 0.5, 2.2)],
   [{"id": "flood_lake", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}, {"id": "flood_lake", "at": [1.0, 0.75], "facing": "w", "anchor": "wall:e"},
    {"id": "flood_island", "at": [0.8, 0.5]}, {"id": "flood_boat", "at": [0.55, 0.5], "facing": "e"},
    {"id": "stalagmite", "at": [0.04, 0.15]}, {"id": "stalagmite", "at": [0.04, 0.85]}, {"id": "lantern_post", "at": [0.5, 0.05]}],
   [{"at": [0.5, 0.05], "kind": "lantern", "h": 2.0}, {"at": [0.8, 0.5], "kind": "island_glow", "h": 1.0}],
   [[0.3, 0.85], [0.3, 0.5], [0.3, 0.15], [0.5, 0.65]], [{"at": [0.55, 0.42], "kind": "boat"}, {"at": [0.5, 0.15], "kind": "shore_wrack"}],
   ch(flood={"water": 0.9, "remove": ["lantern_post", "flood_boat"]}),
   [{"id": "shore", "weight": 3}, {"id": "reeds", "weight": 1, "add": [{"id": "flood_weed", "at": "wall"}, {"id": "flood_weed", "at": "wall"}]}],
   "A wide shingle shore along the drowned lake, a boat drawn up, an island of rock just out in the water with something on it.",
   fight=True, sight=[[[0.3, 1.0], [0.8, 0.5]], [[0.1, 0.5], [1.0, 0.5]]],
   cover=[{"at": [0.55, 0.5], "kind": "low"}], ambush=[{"at": [0.9, 0.2], "kind": "under_water"}],
   clue=[{"at": [0.0, 0.5], "kind": "flood_line"}])

bp("flood_ledge_overlook", ["ledge", "overlook"], ["room", "side"], ([14, 20], [13, 16], [6.0, 10.0]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.6, 2.0), ent("w", 0.6, 1.4, optional=True)],
   [{"id": "flood_drop", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "chasm_rail", "at": [0.3, 0.25]}, {"id": "chasm_rail", "at": [0.7, 0.25]},
    {"id": "stalagmite", "at": [0.04, 0.9]}, {"id": "sack_pile", "at": [1.0, 0.85], "facing": "w", "anchor": "wall:e"}],
   [{"at": [0.5, 0.0], "kind": "lake_glow_below", "h": -6.0}],
   [[0.5, 0.85], [0.3, 0.4], [0.7, 0.4]], [{"at": [0.9, 0.85], "kind": "sack"}],
   ch(), [{"id": "railed", "weight": 2}, {"id": "bare_edge", "weight": 2, "remove": ["chasm_rail"]},
          {"id": "cut_seats", "weight": 1, "add": [{"id": "bench", "at": "wall"}]}],
   "A ledge on the lake wall: an old wellfolk rail along the edge and the whole drowned lake spread out below.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.1, 0.25], [0.9, 0.25]]], cover=[{"at": [0.3, 0.22], "kind": "low"}],
   ambush=[{"at": [0.05, 0.9], "kind": "behind_stalagmite"}], clue=[{"at": [0.0, 0.5], "kind": "tide_marks"}])

bp("flood_grotto", ["grotto"], ["room"], ([13, 18], [13, 18], [5.0, 9.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.3, 2.0), ent("e", 0.4, 1.4, optional=True)],
   [{"id": "pool", "at": [0.75, 0.2]}, {"id": "stalagmite", "at": [0.06, 0.06]}, {"id": "stalagmite", "at": [0.94, 0.94]},
    {"id": "crystal_cluster", "at": [0.06, 0.6]}, {"id": "flood_weed", "at": [1.0, 0.6], "facing": "w", "anchor": "wall:e"}],
   [{"at": [0.06, 0.6], "kind": "crystal", "h": 1.0}, {"at": [0.75, 0.2], "kind": "pool_glow", "h": 0.0}],
   [[0.5, 0.8], [0.5, 0.35], [0.3, 0.55]], [{"at": [0.75, 0.2], "kind": "pool"}, {"at": [0.1, 0.6], "kind": "crystal"}],
   ch(), [{"id": "still", "weight": 3}, {"id": "dripstone", "weight": 2, "add": [{"id": "stalagmite", "at": "wall"}, {"id": "stalagmite", "at": "wall"}]}],
   "A water-carved grotto, a clear still pool, crystals catching what little light there is.",
   fight=True, cover=[{"at": [0.06, 0.06], "kind": "high"}], ambush=[{"at": [0.75, 0.2], "kind": "in_pool"}],
   clue=[{"at": [0.0, 0.3], "kind": "carved_fish"}])

bp("flood_drowned_room", ["drowned_room"], ["room"], ([12, 16], [12, 16], [4.0, 6.0]),
   [ent("s", 0.5, 2.2, main=True), ent("w", 0.4, 1.4)],
   [{"id": "shelf", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"}, {"id": "barrel", "at": [0.9, 0.7]},
    {"id": "barrel", "at": [0.95, 0.8]}, {"id": "table", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "drain_grate", "at": [0.5, 0.55]}, {"id": "flood_weed", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}],
   [{"at": [0.5, 0.55], "kind": "water_shimmer", "h": 0.0}],
   [[0.5, 0.8], [0.3, 0.35], [0.7, 0.35]], [{"at": [0.9, 0.3], "kind": "shelf"}, {"at": [0.5, 0.1], "kind": "table"}],
   ch(), [{"id": "store", "weight": 2}, {"id": "dwelling", "weight": 2, "add": [{"id": "bed", "at": "wall"}, {"id": "chest", "at": "wall"}]}],
   "A square wellfolk room cut in the rock, knee-deep now: a table, shelves, barrels floating loose.",
   fight=True, ambush=[{"at": [0.1, 0.1], "kind": "under_water"}], clue=[{"at": [0.5, 0.0], "kind": "tally"}])

bp("flood_pump_gallery", ["pump_gallery"], ["room"], ([16, 22], [12, 15], [5.0, 7.0]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.5, 2.0), ent("w", 0.5, 2.0)],
   [{"id": "flood_pump", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n", "repeat": {"along": "u", "n": [3, 4], "span": 0.7}},
    {"id": "walkway_rail", "at": [0.5, 0.25]}, {"id": "valve_wheel", "at": [0.06, 0.12]}, {"id": "tool_rack", "at": [0.25, 1.0], "facing": "n", "anchor": "wall:s"},
    {"id": "lantern_post", "at": [0.94, 0.9]}],
   [{"at": [0.94, 0.9], "kind": "lantern", "h": 2.0}],
   [[0.5, 0.85], [0.2, 0.55], [0.8, 0.55]], [{"at": [0.25, 0.9], "kind": "tools"}, {"at": [0.08, 0.2], "kind": "valve"}],
   ch(), [{"id": "chain_pumps", "weight": 3}, {"id": "seized", "weight": 1, "add": [{"id": "rubble", "at": "wall"}]}],
   "A row of wellfolk chain pumps over a sump, a railed walkway before them: here they lifted the water to the town.",
   fight=True, sight=[[[0.0, 0.5], [1.0, 0.5]]], cover=[{"at": [0.5, 0.25], "kind": "low"}],
   ambush=[{"at": [0.95, 0.1], "kind": "behind_pump"}], clue=[{"at": [0.06, 0.12], "kind": "valve_marks"}])

bp("flood_air_pocket", ["air_pocket"], ["side"], ([7, 10], [8, 11], [3.0, 4.0]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "flood_deep_water", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "bone_pile", "at": [0.0, 0.75], "facing": "e", "anchor": "wall:w"},
    {"id": "bones_named", "at": [0.7, 0.75]}],
   [], [[0.5, 0.85], [0.6, 0.65]], [{"at": [0.7, 0.75], "kind": "drowned_pack"}],
   ch(flood={"water": 1.0, "remove": ["bones_named"]}),
   [{"id": "dome", "weight": 2}, {"id": "crystal_dome", "weight": 1, "add": [{"id": "crystal_cluster", "at": "wall"}]}],
   "A dome of trapped air above the water: you surface into it gasping. Someone else got here once and did not get out.",
   sight=[[[0.5, 1.0], [0.5, 0.0]]], clue=[{"at": [0.7, 0.75], "kind": "last_words"}])

bp("flood_sunken_hoard", ["sunken_hoard"], ["reward", "secret"], ([8, 11], [8, 11], [3.5, 5.0]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "chest", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "strongbox", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"},
    {"id": "flood_boat", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e"}, {"id": "pool", "at": [0.45, 0.55]}],
   [{"at": [0.45, 0.55], "kind": "water_glow", "h": 0.0}],
   [[0.5, 0.85], [0.45, 0.35]], [{"at": [0.5, 0.12], "kind": "chest"}, {"at": [0.1, 0.3], "kind": "strongbox"}, {"at": [0.8, 0.5], "kind": "wreck"}],
   ch(), [{"id": "wreck", "weight": 2}, {"id": "tithe_store", "weight": 2, "remove": ["flood_boat"], "add": [{"id": "loot_pile", "at": "wall"}]}],
   "What the wellfolk saved when the water came, and the boat that did not get it out.",
   clue=[{"at": [0.5, 0.0], "kind": "owner_mark"}])

bp("flood_drowned_shrine", ["drowned_shrine"], ["key", "room"], ([12, 16], [13, 18], [6.0, 9.0]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.7, 1.4, optional=True)],
   [{"id": "altar", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "basin", "at": [0.25, 0.06]},
    {"id": "statue", "at": [0.06, 0.4]}, {"id": "statue", "at": [0.94, 0.4]}, {"id": "carved_relief", "at": [0.5, 0.0], "anchor": "wall:n"},
    {"id": "offering_bowl", "at": [0.65, 0.12]}, {"id": "candles", "at": [0.35, 0.12]}],
   [{"at": [0.35, 0.12], "kind": "candles", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.35]], [{"at": [0.5, 0.1], "kind": "altar"}, {"at": [0.25, 0.12], "kind": "basin"}],
   ch(occ={"cult": {"add": [{"id": "ritual_circle", "at": [0.5, 0.55]}, {"id": "idol", "at": "wall"}], "remove": ["statue"]}}),
   [{"id": "statues", "weight": 3}, {"id": "fallen_statue", "weight": 1, "remove": ["statue"], "add": [{"id": "rubble", "at": "wall"}]}],
   "The well-mother's shrine: an altar under her carving, a basin of the first water, statues to either side. Her key opened the floodgates.",
   fight=True, cover=[{"at": [0.06, 0.4], "kind": "high"}, {"at": [0.94, 0.4], "kind": "high"}],
   ambush=[{"at": [0.06, 0.25], "kind": "behind_statue"}], clue=[{"at": [0.5, 0.0], "kind": "relief"}])

bp("flood_floodgate_wheel", ["floodgate_wheel"], ["lever"], ([12, 16], [12, 15], [6.0, 9.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.2, 2.0)],
   [{"id": "sluice", "at": [0.6, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "valve_wheel", "at": [0.85, 0.04]},
    {"id": "winch", "at": [1.0, 0.45], "facing": "w", "anchor": "wall:e"}, {"id": "counterweight", "at": [0.06, 0.6]},
    {"id": "chains", "at": [0.4, 0.04]}, {"id": "lantern_post", "at": [0.06, 0.9]}],
   [{"at": [0.06, 0.9], "kind": "lantern", "h": 2.0}],
   [[0.5, 0.85], [0.5, 0.35]], [{"at": [0.85, 0.12], "kind": "wheel"}],
   ch(), [{"id": "wheel", "weight": 3}, {"id": "levered", "weight": 1, "add": [{"id": "lever", "at": [0.3, 0.05]}]}],
   "The floodgate: a great wheel that raises the sluice and lets the lake drain a tier, or brings it back.",
   fight=True, ambush=[{"at": [0.94, 0.9], "kind": "corner"}], clue=[{"at": [0.6, 0.0], "kind": "level_marks"}])

bp("flood_deep_pool", ["deep_pool"], ["boss"], ([24, 32], [26, 34], [10.0, 16.0]),
   [ent("s", 0.5, 3.5, main=True), ent("e", 0.8, 2.0, optional=True)],
   [{"id": "flood_lake", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "stalagmite", "at": [0.04, 0.5]}, {"id": "stalagmite", "at": [0.96, 0.5]},
    {"id": "statue", "at": [0.05, 0.06]}, {"id": "statue", "at": [0.95, 0.06]}, {"id": "lantern_post", "at": [0.04, 0.95]}],
   [{"at": [0.5, 0.2], "kind": "pool_glow", "h": 0.0}, {"at": [0.04, 0.95], "kind": "lantern", "h": 2.0}],
   [[0.5, 0.7], [0.25, 0.55], [0.75, 0.55]], [{"at": [0.5, 0.55], "kind": "pool_edge"}, {"at": [0.05, 0.15], "kind": "statue_hand"}],
   ch(occ={"cult": {"add": [{"id": "ritual_circle", "at": [0.5, 0.65]}, {"id": "altar", "at": "wall"}]}}),
   [{"id": "pool", "weight": 3}, {"id": "stepping_stones", "weight": 1, "add": [{"id": "flood_island", "at": [0.4, 0.15]}, {"id": "flood_island", "at": [0.6, 0.2]}]}],
   "The deep pool at the bottom of everything: black water under the far wall where the thing comes up, a wide wet shore to stand and fight on.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.1]]], cover=[{"at": [0.04, 0.5], "kind": "high"}, {"at": [0.96, 0.5], "kind": "high"}],
   ambush=[{"at": [0.5, 0.15], "kind": "under_water"}], clue=[{"at": [0.05, 0.06], "kind": "statue"}])

bp("flood_dry_cave", ["dry_cave"], ["secret"], ([7, 10], [7, 10], [3.0, 4.5]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "bedroll", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "campfire", "at": [0.5, 0.35]},
    {"id": "chest", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"}, {"id": "sack_pile", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}],
   [{"at": [0.5, 0.35], "kind": "cold_fire", "h": 0.3}],
   [[0.5, 0.8], [0.3, 0.55]], [{"at": [0.88, 0.3], "kind": "chest"}, {"at": [0.5, 0.1], "kind": "sack"}],
   ch(), [{"id": "camp", "weight": 2}, {"id": "hermit", "weight": 1, "add": [{"id": "bookcase", "at": "wall"}]}],
   "A cave above the waterline that stayed dry: the last of the wellfolk camped here and waited.",
   clue=[{"at": [0.1, 0.3], "kind": "journal"}])

bp("flood_ledge_stair", ["upper_ledge", "lower_ledge"], ["stair_up", "stair_down"], ([10, 14], [12, 16], [8.0, 12.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.75, 2.4)],
   [{"id": "stair_flight", "at": [0.75, 0.45], "facing": "n"}, {"id": "flood_drop", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
    {"id": "chasm_rail", "at": [0.36, 0.5], "facing": "e"}, {"id": "lantern_post", "at": [0.95, 0.9]}],
   [{"at": [0.95, 0.9], "kind": "lantern", "h": 2.0}],
   [[0.6, 0.85], [0.75, 0.15]], [{"at": [0.9, 0.6], "kind": "pack"}],
   ch(), [{"id": "cut_steps", "weight": 3}, {"id": "rope_ladder", "weight": 1, "remove": ["stair_flight"], "add": [{"id": "ladder", "at": [0.9, 0.3]}]}],
   "Steps cut down the lake wall from one ledge tier to the next, the drop open on one side.",
   sight=[[[0.6, 1.0], [0.0, 0.5]]], ambush=[{"at": [0.9, 0.05], "kind": "top_of_steps"}])

bp("flood_waterfall", ["waterfall"], ["set_piece"], ([24, 32], [22, 30], [14.0, 22.0]),
   [ent("s", 0.5, 3.5, main=True), ent("e", 0.75, 2.2), ent("w", 0.75, 2.2)],
   [{"id": "flood_waterfall", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "flood_lake", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "boulder", "at": [0.1, 0.12]}, {"id": "boulder", "at": [0.9, 0.12]},
    {"id": "stalagmite", "at": [0.04, 0.6]}, {"id": "stalagmite", "at": [0.96, 0.6]}],
   [{"at": [0.5, 0.05], "kind": "spray_glow", "h": 6.0}],
   [[0.5, 0.85], [0.3, 0.6], [0.7, 0.6]], [{"at": [0.1, 0.22], "kind": "behind_falls"}],
   ch(), [{"id": "plunge", "weight": 3}, {"id": "cave_behind", "weight": 1, "add": [{"id": "chest", "at": [0.12, 0.0], "facing": "s", "anchor": "wall:n"}]}],
   "A river falling out of the dark into a plunge pool: you hear it for three rooms before you see it, and the spray soaks everything.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.1, 0.12], "kind": "high"}, {"at": [0.9, 0.12], "kind": "high"}],
   ambush=[{"at": [0.3, 0.05], "kind": "behind_falls"}], clue=[{"at": [0.0, 0.3], "kind": "flood_line"}])

bp("flood_drowned_village", ["drowned_village"], ["set_piece"], ([28, 36], [28, 36], [10.0, 14.0]),
   [ent("s", 0.5, 3.5, main=True), ent("n", 0.5, 2.4), ent("e", 0.5, 2.0)],
   [{"id": "flood_drowned_hut", "at": [0.12, 0.12]}, {"id": "flood_drowned_hut", "at": [0.88, 0.12]},
    {"id": "flood_drowned_hut", "at": [0.12, 0.6]}, {"id": "flood_drowned_hut", "at": [0.88, 0.75]},
    {"id": "well", "at": [0.5, 0.25]}, {"id": "flood_boat", "at": [0.3, 0.9], "facing": "e"}, {"id": "lantern_post", "at": [0.65, 0.25]}],
   [{"at": [0.65, 0.25], "kind": "drowned_lantern", "h": 2.0}],
   [[0.5, 0.85], [0.5, 0.5], [0.3, 0.35], [0.7, 0.35]], [{"at": [0.2, 0.12], "kind": "hut"}, {"at": [0.88, 0.85], "kind": "hut"}],
   ch(), [{"id": "four_huts", "weight": 3}, {"id": "collapsed", "weight": 1, "remove": ["lantern_post"], "add": [{"id": "rubble_heap", "at": "wall"}]}],
   "A wellfolk village on the old shore, roofs just above the water, the village well in the middle of what was the green.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.4], [1.0, 0.4]]],
   cover=[{"at": [0.12, 0.12], "kind": "high"}, {"at": [0.88, 0.12], "kind": "high"}, {"at": [0.12, 0.6], "kind": "high"}],
   ambush=[{"at": [0.12, 0.45], "kind": "inside_hut"}, {"at": [0.88, 0.6], "kind": "inside_hut"}],
   clue=[{"at": [0.5, 0.25], "kind": "well_names"}])

bp("flood_boat_landing", ["boat_landing", "causeway"], ["room", "junction"], ([14, 18], [14, 18], [6.0, 10.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.5, 2.4), ent("e", 0.5, 2.0)],
   [{"id": "flood_deep_water", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}, {"id": "flood_boat", "at": [0.36, 0.15]},
    {"id": "barrel", "at": [0.94, 0.1]}, {"id": "crate", "at": [0.94, 0.9]}, {"id": "lantern_post", "at": [0.94, 0.35]}],
   [{"at": [0.94, 0.35], "kind": "lantern", "h": 2.0}],
   [[0.6, 0.8], [0.6, 0.35], [0.75, 0.5]], [{"at": [0.4, 0.15], "kind": "boat"}, {"at": [0.94, 0.15], "kind": "barrel"}],
   ch(), [{"id": "jetty", "weight": 3}, {"id": "sunk_boat", "weight": 1, "remove": ["flood_boat"], "add": [{"id": "collapsed_beam", "at": "wall"}]}],
   "A landing where the wellfolk boats tied up, deep water lapping one side, barrels for the crossing.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.36, 0.15], "kind": "low"}],
   ambush=[{"at": [0.1, 0.5], "kind": "under_water"}], clue=[{"at": [1.0, 0.5], "kind": "ferry_board"}])

PROPS = {
    "flood_lake": {"size": [12.0, 12.0, 0.0], "blocks": True, "cover": "", "light": False, "climb": False},
    "flood_deep_water": {"size": [6.0, 4.0, 0.0], "blocks": True, "cover": "", "light": False, "climb": False},
    "flood_drop": {"size": [12.0, 3.0, 0.0], "blocks": True, "cover": "", "light": False, "climb": False},
    "flood_waterfall": {"size": [8.0, 2.0, 14.0], "blocks": False, "cover": "", "light": False, "climb": False},
    "flood_drowned_hut": {"size": [4.0, 4.0, 3.0], "blocks": True, "cover": "high", "light": False, "climb": True},
    "flood_boat": {"size": [1.4, 3.6, 0.8], "blocks": True, "cover": "low", "light": False, "climb": True},
    "flood_pump": {"size": [1.6, 1.2, 2.4], "blocks": True, "cover": "high", "light": False, "climb": False},
    "flood_island": {"size": [3.0, 3.0, 1.0], "blocks": False, "cover": "", "light": False, "climb": True},
    "flood_weed": {"size": [2.0, 0.4, 1.8], "blocks": False, "cover": "", "light": False, "climb": False},
}

doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": KIND, "props": PROPS,
  "programme": {"built_for": "formed by an underground river hollowing the limestone; wellfolk cut pumps, shrines and a village on its ledges to draw its water, until the river rose and drowned them",
    "rooms": [
      {"purpose": "dripping_shaft", "count": [1, 1], "zone": "entry", "roles": ["entrance"], "required": True},
      {"purpose": "drowned_lake", "count": [1, 2], "zone": "any", "roles": ["hall"], "required": True},
      {"purpose": "causeway", "count": [0, 4], "zone": "any", "roles": ["junction"]},
      {"purpose": "ledge", "count": [1, 6], "zone": "any", "roles": ["room"], "required": True},
      {"purpose": "overlook", "count": [0, 2], "zone": "any", "roles": ["room", "side"]},
      {"purpose": "grotto", "count": [0, 4], "zone": "any", "roles": ["room"]},
      {"purpose": "drowned_room", "count": [0, 4], "zone": "mid", "roles": ["room"]},
      {"purpose": "pump_gallery", "count": [0, 2], "zone": "entry", "roles": ["room"]},
      {"purpose": "boat_landing", "count": [0, 2], "zone": "any", "roles": ["room"]},
      {"purpose": "island", "count": [0, 3], "zone": "mid", "roles": ["room"]},
      {"purpose": "air_pocket", "count": [0, 4], "zone": "any", "roles": ["side"]},
      {"purpose": "sunken_hoard", "count": [0, 3], "zone": "deep", "roles": ["reward", "secret"]},
      {"purpose": "drowned_shrine", "count": [0, 1], "zone": "mid", "roles": ["key", "room"]},
      {"purpose": "floodgate_wheel", "count": [0, 2], "zone": "any", "roles": ["lever"]},
      {"purpose": "dry_cave", "count": [0, 2], "zone": "any", "roles": ["secret"]},
      {"purpose": "upper_ledge", "count": [0, 1], "zone": "entry", "roles": ["stair_up"]},
      {"purpose": "lower_ledge", "count": [0, 1], "zone": "deep", "roles": ["stair_down"]},
      {"purpose": "waterfall", "count": [0, 1], "zone": "any", "roles": ["set_piece"]},
      {"purpose": "drowned_village", "count": [0, 1], "zone": "mid", "roles": ["set_piece"]},
      {"purpose": "deep_pool", "count": [1, 1], "zone": "deep", "roles": ["boss"], "required": True}],
    "near": [["pump_gallery", "dripping_shaft"], ["floodgate_wheel", "drowned_lake"], ["causeway", "drowned_lake"],
             ["boat_landing", "drowned_lake"], ["overlook", "drowned_lake"], ["island", "drowned_lake"],
             ["drowned_room", "drowned_village"], ["drowned_shrine", "drowned_village"], ["sunken_hoard", "deep_pool"]],
    "far": [["dry_cave", "dripping_shaft"], ["deep_pool", "dripping_shaft"], ["sunken_hoard", "pump_gallery"]],
    "reuse": {"drowned": {"pump_gallery": "drowned_watch", "drowned_village": "drowned_village", "drowned_shrine": "flood_altar",
                          "dry_cave": "hoard_hole"},
              "beasts": {"grotto": "lair", "air_pocket": "nest", "island": "basking_rock", "deep_pool": "feeding_pool"},
              "cult": {"drowned_shrine": "drowning_altar", "deep_pool": "offering_pool", "waterfall": "baptism_falls",
                       "ledge": "watch_ledge"}}},
  "blueprints": B}
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(doc), sys.stdout, indent=1)
print()
