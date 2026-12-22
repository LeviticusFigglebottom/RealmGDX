"""Authoring source of data/themes/fantasy/dungeons/blueprints/sunken_temple.json (run: python3 -I -B this.py > out).

A sunken temple was built by a priesthood of the waters: a portico on the steps, a cloister ring of washing
rooms, cells, a scriptorium and offering rooms, and the sanctum sunk in the middle round its sacred pool. The
land fell and the water came in. Cults reclaim the rites, the drowned keep the cloister, beasts nest in the dry
corners. Pools and still water everywhere; high, cool, pillared rooms.
"""
import json, sys

KIND = "sunken_temple"


def ch(age=None, flood=None, fire=None, occ=None):
    return {"age": age or {"remove": ["candles"], "add": [{"id": "silt_drift", "at": [0.5, 0.75]}, {"id": "rubble", "at": "wall"}]},
            "flood": flood or {"water": 0.6, "remove": ["candles", "brazier"], "add": [{"id": "kelp_mass", "at": "wall"}]},
            "fire": fire or {"char": True, "remove": ["tapestry", "scroll_rack"]},
            "occupant": occ or dict(OCC)}


CULT = {"add": [{"id": "ritual_circle", "at": [0.5, 0.5]}, {"id": "candles", "at": [0.5, 0.25]}, {"id": "idol", "at": "wall"}]}
DROWNED = {"add": [{"id": "kelp_mass", "at": "wall"}, {"id": "silt_drift", "at": [0.45, 0.6]}], "remove": ["candles", "brazier", "fire_bowl"]}
BEASTS = {"add": [{"id": "nest", "at": "wall"}], "remove": ["candles"]}
OCC = {"cult": CULT, "drowned": DROWNED, "beasts": BEASTS}


def occ(**over):
    o = dict(OCC)
    o.update(over)
    return o


def bp(id, purposes, roles, fight, size, entrances, props, lights, sight, cover, patrol, ambush, loot, clue_spots,
       change, variants, doc, stretch=1.3):
    return {"id": id, "kinds": [KIND], "purposes": purposes, "roles": roles, "fight": fight,
            "size": size, "mirror": True, "turn": True, "stretch": stretch,
            "entrances": entrances, "props": props, "lights": lights, "sight": sight, "cover": cover,
            "patrol": patrol, "ambush": ambush, "loot": loot, "clue_spots": clue_spots, "change": change,
            "variants": variants, "doc": doc}


S_MAIN = {"side": "s", "at": 0.5, "w": 3.0, "main": True}
N_DOOR = {"side": "n", "at": 0.5, "w": 3.0}
E_DOOR = {"side": "e", "at": 0.5, "w": 2.2}
W_DOOR = {"side": "w", "at": 0.5, "w": 2.2}
AXIS = [[0.5, 1.0], [0.5, 0.0]]

PROPS = {
    "stepped_pool": {"size": [6.0, 6.0, 0.0], "blocks": False, "cover": "", "light": False, "climb": False,
                     "doc": "a sacred pool sunk in the floor, three shallow steps down to waist-deep water"},
    "font": {"size": [1.4, 1.4, 1.1], "blocks": True, "cover": "low", "light": False, "climb": False,
             "doc": "a carved stone font on a foot, a shell-shaped bowl"},
    "kelp_mass": {"size": [1.6, 1.0, 1.8], "blocks": True, "cover": "high", "light": False, "climb": False,
                  "doc": "a slick heap of weed and drowned growth left where the water stood"},
    "silt_drift": {"size": [3.0, 2.0, 0.3], "blocks": False, "cover": "", "light": False, "climb": False,
                   "doc": "a bank of grey silt over the floor, footprints show in it"},
    "water_spout": {"size": [0.8, 0.4, 1.6], "blocks": False, "cover": "", "light": False, "climb": False,
                    "doc": "a carved mouth in the wall that spills a thin fall of water"},
}

B = []
B.append(bp("temple_portico", ["flooded_portico"], ["entrance"], True, {"w": [16, 20], "d": [13, 17], "h": [7, 10]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, N_DOOR],
  [{"id": "pillar", "at": [0.1, 0.8]}, {"id": "pillar", "at": [0.3, 0.8]}, {"id": "pillar", "at": [0.7, 0.8]}, {"id": "pillar", "at": [0.9, 0.8]},
   {"id": "statue", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "statue", "at": [0.75, 0.0], "anchor": "wall:n"},
   {"id": "font", "at": [0.0, 0.4], "anchor": "wall:w"}, {"id": "water_spout", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"},
   {"id": "fire_bowl", "at": [0.35, 0.06]}, {"id": "fire_bowl", "at": [0.65, 0.06]}],
  [{"at": [0.35, 0.06], "kind": "fire_bowl", "h": 1.0}, {"at": [0.65, 0.06], "kind": "fire_bowl", "h": 1.0}, {"at": [0.5, 0.95], "kind": "daylight", "h": 6.0}],
  [AXIS], [{"at": [0.3, 0.8], "kind": "high"}, {"at": [0.7, 0.8], "kind": "high"}],
  [[0.5, 0.9], [0.5, 0.3], [0.2, 0.5], [0.8, 0.5]], [{"at": [0.1, 0.9], "kind": "behind_pillar"}, {"at": [0.25, 0.12], "kind": "behind_statue"}],
  [{"at": [0.06, 0.4], "kind": "font"}], [{"at": [0.5, 0.0], "kind": "dedication"}, {"at": [1.0, 0.4], "kind": "water_marks"}],
  ch(flood={"water": 0.8, "remove": ["fire_bowl"], "add": [{"id": "kelp_mass", "at": "wall"}]}),
  [{"id": "four_columns", "weight": 3}, {"id": "fallen_column", "weight": 1, "remove": ["pillar"],
       "add": [{"id": "pillar", "at": [0.1, 0.8]}, {"id": "pillar", "at": [0.9, 0.8]}, {"id": "collapsed_beam", "at": [0.3, 0.68], "facing": "e"}]},
   {"id": "two_fonts", "weight": 1, "add": [{"id": "font", "at": [1.0, 0.2], "anchor": "wall:e"}]}],
  "The portico at the head of the temple steps: a row of columns behind the doors, the god's two guardians at the far wall, a font for the first washing."))

B.append(bp("temple_ablutions", ["ablution_pool"], ["room", "side"], True, {"w": [13, 16], "d": [13, 16], "h": [5, 8]},
  [S_MAIN, E_DOOR],
  [{"id": "stepped_pool", "at": [0.5, 0.42]}, {"id": "basin", "at": [0.0, 0.2], "anchor": "wall:w"}, {"id": "basin", "at": [0.0, 0.45], "anchor": "wall:w"},
   {"id": "basin", "at": [0.0, 0.7], "anchor": "wall:w"}, {"id": "bath", "at": [0.5, 0.0], "anchor": "wall:n"},
   {"id": "water_spout", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "bench", "at": [1.0, 0.85], "facing": "w", "anchor": "wall:e"}, {"id": "candles", "at": [0.85, 0.1]}],
  [{"at": [0.85, 0.1], "kind": "candles", "h": 0.6}, {"at": [0.5, 0.42], "kind": "water_shimmer", "h": 0.0}],
  [AXIS], [{"at": [0.5, 0.04], "kind": "low"}], [[0.5, 0.85], [0.25, 0.42], [0.75, 0.42]], [{"at": [0.94, 0.06], "kind": "corner"}],
  [{"at": [0.5, 0.42], "kind": "pool_floor"}], [{"at": [0.25, 0.0], "kind": "spout_carving"}],
  ch(occ=occ(drowned={"add": [{"id": "kelp_mass", "at": "wall"}, {"id": "egg_clutch", "at": [0.85, 0.6]}], "remove": ["candles"]})),
  [{"id": "one_pool", "weight": 3}, {"id": "two_baths", "weight": 1, "add": [{"id": "bath", "at": [1.0, 0.35], "facing": "w", "anchor": "wall:e"}]}],
  "The ablutions: a stepped pool in the floor, washing basins down one wall, a bath under the spout; every priest washed here before the rites."))

B.append(bp("temple_priests_cells", ["priests_cell", "novice_dormitory"], ["room", "side"], True, {"w": [12, 15], "d": [12, 15], "h": [4, 6]},
  [S_MAIN, W_DOOR],
  [{"id": "cot", "at": [1.0, 0.15], "facing": "w", "anchor": "wall:e"}, {"id": "cot", "at": [1.0, 0.35], "facing": "w", "anchor": "wall:e"},
   {"id": "cot", "at": [1.0, 0.55], "facing": "w", "anchor": "wall:e"}, {"id": "cot", "at": [1.0, 0.75], "facing": "w", "anchor": "wall:e"},
   {"id": "chest", "at": [0.3, 0.0], "anchor": "wall:n"}, {"id": "desk", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"},
   {"id": "shrine_niche", "at": [0.6, 0.0], "anchor": "wall:n"}, {"id": "candles", "at": [0.6, 0.06]}],
  [{"at": [0.6, 0.06], "kind": "candles", "h": 0.8}], [AXIS], [{"at": [0.3, 0.04], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.2, 0.6]], [{"at": [0.06, 0.9], "kind": "corner"}],
  [{"at": [0.3, 0.06], "kind": "chest"}, {"at": [0.08, 0.2], "kind": "desk"}], [{"at": [0.08, 0.2], "kind": "rule_book"}],
  ch(),
  [{"id": "four_cots", "weight": 3}, {"id": "screened", "weight": 1, "add": [{"id": "tapestry", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}]}],
  "Priests' cells under one vault: cots in a row down one wall, a chest and a shrine on the far wall, the rule book on the desk."))

B.append(bp("temple_offering_room", ["offering_room", "vestry"], ["room"], True, {"w": [12, 15], "d": [12, 15], "h": [5, 7]},
  [S_MAIN, E_DOOR],
  [{"id": "altar", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "offering_bowl", "at": [0.3, 0.06]}, {"id": "offering_bowl", "at": [0.7, 0.06]},
   {"id": "shelf", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "chest", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"},
   {"id": "tapestry", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}, {"id": "candles", "at": [0.4, 0.12]}, {"id": "candles", "at": [0.6, 0.12]}],
  [{"at": [0.4, 0.12], "kind": "candles", "h": 0.8}, {"at": [0.6, 0.12], "kind": "candles", "h": 0.8}],
  [AXIS], [{"at": [0.5, 0.05], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.8, 0.6]], [{"at": [0.06, 0.06], "kind": "corner"}],
  [{"at": [0.5, 0.1], "kind": "offerings"}, {"at": [0.07, 0.6], "kind": "vestment_chest"}], [{"at": [0.5, 0.0], "kind": "offering_list"}],
  ch(),
  [{"id": "plain", "weight": 3}, {"id": "heaped", "weight": 1, "add": [{"id": "loot_pile", "at": [0.88, 0.85]}]}],
  "Where the faithful left gifts: a low altar on the far wall heaped with bowls, the vestments chest and shelves to one side."))

B.append(bp("temple_idol_chamber", ["idol_chamber"], ["room"], True, {"w": [13, 16], "d": [14, 18], "h": [7, 10]},
  [S_MAIN],
  [{"id": "plinth", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "idol", "at": [0.5, 0.0], "anchor": "wall:n", "blocks": False},
   {"id": "statue", "at": [0.0, 0.1], "anchor": "wall:w"}, {"id": "statue", "at": [1.0, 0.1], "anchor": "wall:e"},
   {"id": "fire_bowl", "at": [0.3, 0.08]}, {"id": "fire_bowl", "at": [0.7, 0.08]}, {"id": "carved_relief", "at": [0.0, 0.55], "facing": "e", "anchor": "wall:w"},
   {"id": "carved_relief", "at": [1.0, 0.55], "facing": "w", "anchor": "wall:e"}, {"id": "offering_bowl", "at": [0.5, 0.12]}],
  [{"at": [0.3, 0.08], "kind": "fire_bowl", "h": 1.0}, {"at": [0.7, 0.08], "kind": "fire_bowl", "h": 1.0}],
  [AXIS], [{"at": [0.5, 0.04], "kind": "low"}], [[0.5, 0.85], [0.5, 0.25]], [{"at": [0.1, 0.2], "kind": "behind_statue"}, {"at": [0.9, 0.2], "kind": "behind_statue"}],
  [{"at": [0.5, 0.12], "kind": "offering"}], [{"at": [0.0, 0.55], "kind": "relief"}, {"at": [0.5, 0.0], "kind": "idol_base"}],
  ch(occ=occ(cult={"add": [{"id": "ritual_circle", "at": [0.5, 0.55]}, {"id": "candles", "at": [0.5, 0.35]}, {"id": "bone_pile", "at": "wall"}]})),
  [{"id": "one_idol", "weight": 3}, {"id": "defaced", "weight": 1, "remove": ["idol"], "add": [{"id": "rubble", "at": [0.5, 0.2]}]}],
  "The idol chamber: the god's image on a plinth at the far wall between two guardians, fire bowls before it, the tales of the god cut down both walls."))

B.append(bp("temple_scriptorium", ["scriptorium"], ["room"], True, {"w": [13, 16], "d": [13, 16], "h": [5, 7]},
  [S_MAIN, W_DOOR],
  [{"id": "desk", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}, {"id": "desk", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"},
   {"id": "desk", "at": [1.0, 0.6], "facing": "w", "anchor": "wall:e"}, {"id": "scroll_rack", "at": [0.25, 0.0], "anchor": "wall:n"},
   {"id": "scroll_rack", "at": [0.55, 0.0], "anchor": "wall:n"}, {"id": "lectern", "at": [0.85, 0.06]}, {"id": "bookcase", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"},
   {"id": "candles", "at": [0.9, 0.3]}],
  [{"at": [0.9, 0.3], "kind": "candles", "h": 1.0}, {"at": [0.5, 0.0], "kind": "light_slot", "h": 4.0}],
  [AXIS], [{"at": [0.94, 0.4], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.75, 0.75]], [{"at": [0.06, 0.06], "kind": "behind_bookcase"}],
  [{"at": [0.85, 0.1], "kind": "lectern_book"}, {"at": [0.25, 0.05], "kind": "scrolls"}], [{"at": [0.85, 0.06], "kind": "tide_tables"}, {"at": [0.05, 0.25], "kind": "misshelved_book"}],
  ch(flood={"water": 0.4, "remove": ["candles", "scroll_rack"], "add": [{"id": "silt_drift", "at": [0.5, 0.5]}]}),
  [{"id": "plain", "weight": 3}, {"id": "copying_table", "weight": 1, "add": [{"id": "table", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w"}]}],
  "The scriptorium: copyists' desks down one wall under the light slot, scroll racks on the far wall, the tide tables open on the lectern."))

B.append(bp("temple_refectory", ["refectory"], ["room"], True, {"w": [13, 16], "d": [14, 18], "h": [4, 6]},
  [S_MAIN, E_DOOR],
  [{"id": "long_table", "at": [0.0, 0.45], "facing": "e", "anchor": "wall:w"}, {"id": "bench", "at": [0.15, 0.45], "facing": "w"},
   {"id": "hearth", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "cauldron", "at": [0.8, 0.06]}, {"id": "shelf", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"},
   {"id": "barrel", "at": [0.94, 0.85]}, {"id": "lectern", "at": [0.9, 0.75]}],
  [{"at": [0.5, 0.04], "kind": "hearth", "h": 0.8}], [AXIS], [{"at": [0.06, 0.45], "kind": "low"}],
  [[0.5, 0.85], [0.5, 0.3], [0.6, 0.6]], [{"at": [0.06, 0.06], "kind": "corner"}], [{"at": [0.94, 0.25], "kind": "shelf"}],
  [{"at": [0.9, 0.75], "kind": "reading"}],
  ch(occ=occ(beasts={"add": [{"id": "nest", "at": "wall"}, {"id": "bone_midden", "at": "wall"}], "remove": ["candles"]})),
  [{"id": "plain", "weight": 3}, {"id": "two_tables", "weight": 1, "remove": ["lectern", "shelf"], "add": [{"id": "long_table", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}]}],
  "The refectory: one long table and its bench down a wall, the hearth and pot at the end, a lectern for the reading at meals."))

B.append(bp("temple_drowned_cell", ["drowned_cell", "penitent_cell"], ["side"], False, {"w": [5, 7], "d": [6, 8], "h": [3.5, 5]},
  [{"side": "s", "at": 0.5, "w": 2.0, "main": True}],
  [{"id": "cot", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "chains", "at": [0.9, 0.2]}, {"id": "shrine_niche", "at": [0.5, 0.0], "anchor": "wall:n"},
   {"id": "drain_grate", "at": [0.6, 0.55]}],
  [{"at": [0.5, 0.04], "kind": "votive", "h": 1.2}], [AXIS], [{"at": [0.25, 0.97], "kind": "high"}], [[0.5, 0.75], [0.6, 0.35]], [{"at": [0.9, 0.1], "kind": "corner"}],
  [{"at": [0.1, 0.3], "kind": "under_cot"}], [{"at": [0.95, 0.5], "kind": "scratched_prayer"}],
  ch(flood={"water": 0.9, "remove": ["cot"]}, occ=occ(beasts={"add": [{"id": "egg_clutch", "at": [0.85, 0.75]}]}, cult={"add": [{"id": "candles", "at": [0.5, 0.3]}]})),
  [{"id": "plain", "weight": 3}, {"id": "flooded", "weight": 1, "remove": ["cot"], "add": [{"id": "kelp_mass", "at": [0.0, 0.3], "anchor": "wall:w"}]}],
  "A penitent's cell off the cloister, below the waterline now: a cot, a chain on the wall, a niche for the votive."))

B.append(bp("temple_treasury", ["temple_treasury"], ["reward"], False, {"w": [8, 11], "d": [8, 11], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 2.2, "main": True}],
  [{"id": "strongbox", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "strongbox", "at": [0.75, 0.0], "anchor": "wall:n"},
   {"id": "chest", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}, {"id": "plinth", "at": [0.5, 0.35]}, {"id": "shelf", "at": [1.0, 0.45], "facing": "w", "anchor": "wall:e"},
   {"id": "candles", "at": [0.5, 0.05]}],
  [{"at": [0.5, 0.05], "kind": "candles", "h": 0.6}], [AXIS], [{"at": [0.5, 0.35], "kind": "low"}], [[0.5, 0.85], [0.3, 0.6]], [{"at": [0.1, 0.12], "kind": "corner"}],
  [{"at": [0.5, 0.35], "kind": "reliquary"}, {"at": [0.25, 0.08], "kind": "strongbox"}, {"at": [0.75, 0.08], "kind": "strongbox"}],
  [{"at": [0.5, 0.0], "kind": "inventory_tablet"}],
  ch(occ=occ(beasts={"add": [{"id": "web_mass", "at": "wall"}]})),
  [{"id": "plain", "weight": 3}, {"id": "gilded", "weight": 1, "add": [{"id": "loot_pile", "at": [0.9, 0.85]}]}],
  "The temple treasury: strongboxes of the god's gold, the reliquary on its plinth, an inventory cut in stone over the door."))

B.append(bp("temple_idol_cache", ["idol_cache"], ["secret"], False, {"w": [5, 7], "d": [5, 7], "h": [3.5, 4.5]},
  [{"side": "s", "at": 0.5, "w": 2.0, "main": True}],
  [{"id": "idol", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "chest", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}, {"id": "candles", "at": [0.85, 0.15]}],
  [{"at": [0.85, 0.15], "kind": "candles", "h": 0.5}], [AXIS], [{"at": [0.5, 0.08], "kind": "high"}], [[0.5, 0.75], [0.6, 0.4]], [{"at": [0.85, 0.85], "kind": "behind_door"}],
  [{"at": [0.1, 0.5], "kind": "chest"}, {"at": [0.5, 0.25], "kind": "idol_eyes"}], [{"at": [0.5, 0.0], "kind": "older_god"}],
  ch(occ=occ(beasts={"add": [{"id": "web_mass", "at": "wall"}]}, drowned={"add": [{"id": "silt_drift", "at": [0.5, 0.6]}]})),
  [{"id": "plain", "weight": 3}, {"id": "two_idols", "weight": 1, "add": [{"id": "statue", "at": [1.0, 0.5], "anchor": "wall:e"}]}],
  "A walled-up niche where the priests hid an older god's idol and its jewelled eyes."))

B.append(bp("temple_high_priest", ["high_priest_cell"], ["key"], True, {"w": [12, 15], "d": [12, 15], "h": [5, 7]},
  [S_MAIN, E_DOOR],
  [{"id": "bed", "at": [0.0, 0.15], "facing": "e", "anchor": "wall:w"}, {"id": "desk", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "chair", "at": [0.5, 0.12]},
   {"id": "bookcase", "at": [0.8, 0.0], "anchor": "wall:n"}, {"id": "strongbox", "at": [0.0, 0.45], "facing": "e", "anchor": "wall:w"},
   {"id": "tapestry", "at": [0.0, 0.75], "facing": "e", "anchor": "wall:w"}, {"id": "basin", "at": [1.0, 0.85], "anchor": "wall:e"}, {"id": "candles", "at": [0.35, 0.05]}],
  [{"at": [0.35, 0.05], "kind": "candles", "h": 0.9}], [AXIS], [{"at": [0.5, 0.04], "kind": "low"}],
  [[0.5, 0.85], [0.5, 0.3], [0.75, 0.55]], [{"at": [0.94, 0.06], "kind": "behind_bookcase"}],
  [{"at": [0.06, 0.45], "kind": "key_box"}, {"at": [0.5, 0.06], "kind": "desk"}], [{"at": [0.5, 0.04], "kind": "diary"}, {"at": [0.0, 0.75], "kind": "tapestry"}],
  ch(),
  [{"id": "plain", "weight": 3}, {"id": "private_shrine", "weight": 1, "add": [{"id": "shrine_niche", "at": [1.0, 0.35], "facing": "w", "anchor": "wall:e"}, {"id": "candles", "at": [0.94, 0.35]}]}],
  "The high priest's lodging: bed, desk and books, a strongbox where the sanctum key was kept, the diary that tells of the flood."))

B.append(bp("temple_sluice_room", ["sluice_wheel"], ["lever"], True, {"w": [12, 15], "d": [12, 15], "h": [5, 8]},
  [S_MAIN, {"side": "w", "at": 0.3, "w": 2.2}],
  [{"id": "sluice", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "valve_wheel", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "valve_wheel", "at": [0.75, 0.0], "anchor": "wall:n"},
   {"id": "drain_grate", "at": [0.5, 0.2]}, {"id": "drain_grate", "at": [0.5, 0.5]}, {"id": "counterweight", "at": [1.0, 0.3], "anchor": "wall:e"},
   {"id": "water_spout", "at": [1.0, 0.65], "facing": "w", "anchor": "wall:e"}, {"id": "lantern_post", "at": [0.08, 0.85]}],
  [{"at": [0.08, 0.85], "kind": "lantern", "h": 2.0}], [AXIS], [{"at": [0.94, 0.3], "kind": "low"}],
  [[0.5, 0.85], [0.5, 0.3]], [{"at": [0.94, 0.06], "kind": "behind_counterweight"}], [{"at": [0.25, 0.06], "kind": "wheel_key"}],
  [{"at": [0.5, 0.0], "kind": "water_marks"}, {"at": [0.25, 0.0], "kind": "wheel_marks"}],
  ch(flood={"water": 0.7, "remove": ["lantern_post"]}),
  [{"id": "two_wheels", "weight": 3}, {"id": "seized", "weight": 1, "add": [{"id": "kelp_mass", "at": [1.0, 0.85], "anchor": "wall:e"}]}],
  "The sluice room: the wheels that let the sacred water in and out of the sanctum, a grated channel down the floor, the counterweight on the wall."))

B.append(bp("temple_inner_sanctum", ["inner_sanctum"], ["hall"], True, {"w": [18, 22], "d": [24, 30], "h": [9, 14]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, {"side": "e", "at": 0.75, "w": 2.2}, {"side": "w", "at": 0.75, "w": 2.2}, {"side": "n", "at": 0.5, "w": 2.2, "optional": True}],
  [{"id": "stepped_pool", "at": [0.5, 0.45]}, {"id": "pillar", "at": [0.12, 0.15]}, {"id": "pillar", "at": [0.88, 0.15]}, {"id": "pillar", "at": [0.12, 0.4]},
   {"id": "pillar", "at": [0.88, 0.4]}, {"id": "pillar", "at": [0.12, 0.6]}, {"id": "pillar", "at": [0.88, 0.6]},
   {"id": "altar", "at": [0.3, 0.0], "anchor": "wall:n"}, {"id": "statue", "at": [0.7, 0.0], "anchor": "wall:n"},
   {"id": "fire_bowl", "at": [0.3, 0.9]}, {"id": "fire_bowl", "at": [0.7, 0.9]}, {"id": "water_spout", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}],
  [{"at": [0.3, 0.9], "kind": "fire_bowl", "h": 1.0}, {"at": [0.7, 0.9], "kind": "fire_bowl", "h": 1.0}, {"at": [0.5, 0.45], "kind": "oculus", "h": 12.0}],
  [AXIS, [[0.0, 0.75], [1.0, 0.75]]], [{"at": [0.12, 0.4], "kind": "high"}, {"at": [0.88, 0.6], "kind": "high"}],
  [[0.5, 0.85], [0.25, 0.45], [0.5, 0.15], [0.75, 0.45]], [{"at": [0.06, 0.5], "kind": "behind_pillar"}, {"at": [0.94, 0.25], "kind": "behind_pillar"}],
  [{"at": [0.3, 0.06], "kind": "altar"}, {"at": [0.5, 0.45], "kind": "pool_floor"}], [{"at": [0.5, 0.0], "kind": "tide_carving"}, {"at": [0.0, 0.3], "kind": "spout"}],
  ch(flood={"water": 1.0, "remove": ["fire_bowl"], "add": [{"id": "kelp_mass", "at": "wall"}]}),
  [{"id": "six_pillars", "weight": 3}, {"id": "dry_pool", "weight": 1, "add": [{"id": "silt_drift", "at": [0.5, 0.45]}, {"id": "rubble", "at": [0.12, 0.85]}]},
   {"id": "two_altars", "weight": 1, "remove": ["statue"], "add": [{"id": "altar", "at": [0.7, 0.0], "anchor": "wall:n"}]}],
  "The inner sanctum sunk in the cloister's heart: the sacred pool under an oculus, pillars round it, the altar at the far end.",
  stretch=1.2))

B.append(bp("temple_drowned_altar", ["drowned_altar"], ["boss"], True, {"w": [22, 26], "d": [24, 30], "h": [9, 14]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}],
  [{"id": "dais", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "altar", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "stepped_pool", "at": [0.5, 0.55]},
   {"id": "pillar", "at": [0.06, 0.2]}, {"id": "pillar", "at": [0.94, 0.2]}, {"id": "pillar", "at": [0.06, 0.5]}, {"id": "pillar", "at": [0.94, 0.5]},
   {"id": "pillar", "at": [0.06, 0.8]}, {"id": "pillar", "at": [0.94, 0.8]}, {"id": "statue", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "statue", "at": [0.75, 0.0], "anchor": "wall:n"},
   {"id": "water_spout", "at": [0.0, 0.35], "facing": "e", "anchor": "wall:w"}, {"id": "water_spout", "at": [1.0, 0.35], "facing": "w", "anchor": "wall:e"}],
  [{"at": [0.5, 0.55], "kind": "pool_glow", "h": 0.0}, {"at": [0.5, 0.05], "kind": "altar_lamp", "h": 2.0}],
  [AXIS], [{"at": [0.06, 0.5], "kind": "high"}, {"at": [0.94, 0.5], "kind": "high"}, {"at": [0.5, 0.04], "kind": "low"}],
  [[0.5, 0.25], [0.25, 0.55], [0.75, 0.55], [0.5, 0.8]], [{"at": [0.03, 0.1], "kind": "behind_pillar"}, {"at": [0.5, 0.55], "kind": "under_water"}],
  [{"at": [0.5, 0.06], "kind": "altar"}], [{"at": [0.5, 0.0], "kind": "flood_prophecy"}],
  ch(flood={"water": 1.2, "remove": [], "add": [{"id": "kelp_mass", "at": "wall"}]}),
  [{"id": "six_pillars", "weight": 3}, {"id": "broken_roof", "weight": 1, "add": [{"id": "rubble_heap", "at": "wall"}, {"id": "collapsed_beam", "at": [0.2, 0.3], "facing": "e"}]}],
  "The drowned altar: the god's altar on a dais at the far end, a great pool before it, water spilling from the walls; a wide floor round the pool to fight on."))

B.append(bp("temple_cloister_stair", ["upper_cloister", "lower_cloister"], ["stair_up", "stair_down"], True, {"w": [13, 16], "d": [13, 16], "h": [6, 9]},
  [S_MAIN, {"side": "e", "at": 0.7, "w": 2.2}],
  [{"id": "stair_flight", "at": [0.0, 0.3], "facing": "n", "anchor": "wall:w"}, {"id": "pillar", "at": [0.3, 0.15]}, {"id": "pillar", "at": [0.3, 0.45]},
   {"id": "statue", "at": [0.8, 0.0], "anchor": "wall:n"}, {"id": "font", "at": [1.0, 0.25], "anchor": "wall:e"}, {"id": "candles", "at": [0.6, 0.05]}],
  [{"at": [0.6, 0.05], "kind": "candles", "h": 0.6}, {"at": [0.1, 0.1], "kind": "light_shaft", "h": 6.0}],
  [AXIS, [[0.1, 0.8], [0.1, 0.0]]], [{"at": [0.3, 0.45], "kind": "high"}],
  [[0.5, 0.85], [0.6, 0.35], [0.15, 0.7]], [{"at": [0.35, 0.3], "kind": "behind_pillar"}], [{"at": [0.94, 0.25], "kind": "font"}],
  [{"at": [0.8, 0.0], "kind": "statue_base"}],
  ch(),
  [{"id": "plain", "weight": 3}, {"id": "arcaded", "weight": 1, "add": [{"id": "pillar", "at": [0.3, 0.75]}]}],
  "A stair between the cloister and the sanctum level: the flight against one wall behind an arcade, a font at the landing."))

B.append(bp("temple_mirror_pool", ["mirror_pool"], ["set_piece"], True, {"w": [20, 24], "d": [20, 26], "h": [10, 16]},
  [{"side": "s", "at": 0.5, "w": 3.5, "main": True}, {"side": "n", "at": 0.5, "w": 2.2}],
  [{"id": "pool", "at": [0.5, 0.5]}, {"id": "stepped_pool", "at": [0.5, 0.5]},
   {"id": "mirror_stand", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "mirror_stand", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
   {"id": "mirror_stand", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}, {"id": "mirror_stand", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"},
   {"id": "mirror_stand", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e"}, {"id": "mirror_stand", "at": [1.0, 0.8], "facing": "w", "anchor": "wall:e"},
   {"id": "statue", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "statue", "at": [0.8, 0.0], "anchor": "wall:n"}],
  [{"at": [0.5, 0.5], "kind": "light_shaft", "h": 14.0}, {"at": [0.5, 0.5], "kind": "pool_reflection", "h": 0.0}],
  [AXIS, [[0.0, 0.5], [1.0, 0.5]]], [{"at": [0.2, 0.04], "kind": "high"}, {"at": [0.8, 0.04], "kind": "high"}],
  [[0.5, 0.85], [0.2, 0.5], [0.5, 0.15], [0.8, 0.5]], [{"at": [0.1, 0.06], "kind": "behind_statue"}, {"at": [0.5, 0.5], "kind": "reflection"}],
  [{"at": [0.5, 0.5], "kind": "pool_floor"}], [{"at": [0.0, 0.5], "kind": "mirror_angle"}, {"at": [0.5, 0.0], "kind": "wall"}],
  ch(fire={"char": True, "remove": ["mirror_stand"]}, occ=occ(drowned={"add": [{"id": "kelp_mass", "at": "wall"}, {"id": "kelp_mass", "at": "wall"}], "remove": []})),
  [{"id": "six_mirrors", "weight": 3}, {"id": "shattered", "weight": 1, "remove": ["mirror_stand"], "add": [{"id": "rubble", "at": "wall"}, {"id": "mirror_stand", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}]}],
  "The mirror pool: a great still pool under a light shaft, mirrors on both walls turning the light down onto the water; you see the room twice."))

B.append(bp("temple_colonnade", ["colonnade", "cloister_walk"], ["set_piece", "room"], True, {"w": [14, 17], "d": [26, 34], "h": [7, 11]},
  [{"side": "s", "at": 0.5, "w": 3.5, "main": True}, {"side": "n", "at": 0.5, "w": 3.5}, {"side": "e", "at": 0.5, "w": 2.2}, {"side": "w", "at": 0.5, "w": 2.2}],
  [{"id": "pillar", "at": [0.16, 0.5], "repeat": {"along": "v", "n": [5, 6], "span": 0.76}},
   {"id": "pillar", "at": [0.84, 0.5], "repeat": {"along": "v", "n": [5, 6], "span": 0.76}},
   {"id": "statue", "at": [0.0, 0.25], "anchor": "wall:w"}, {"id": "statue", "at": [1.0, 0.75], "anchor": "wall:e"},
   {"id": "fire_bowl", "at": [0.5, 0.06]}, {"id": "water_spout", "at": [0.0, 0.75], "facing": "e", "anchor": "wall:w"}],
  [{"at": [0.5, 0.06], "kind": "fire_bowl", "h": 1.0}, {"at": [0.5, 0.5], "kind": "clerestory", "h": 9.0}],
  [AXIS, [[0.0, 0.5], [1.0, 0.5]]], [{"at": [0.16, 0.3], "kind": "high"}, {"at": [0.84, 0.7], "kind": "high"}],
  [[0.5, 0.9], [0.5, 0.1], [0.3, 0.4], [0.7, 0.6]], [{"at": [0.08, 0.12], "kind": "behind_pillar"}, {"at": [0.92, 0.88], "kind": "behind_pillar"}],
  [{"at": [0.06, 0.25], "kind": "statue_base"}], [{"at": [0.0, 0.75], "kind": "spout"}, {"at": [1.0, 0.25], "kind": "wall"}],
  ch(occ=occ(beasts={"add": [{"id": "web_mass", "at": "wall"}, {"id": "egg_clutch", "at": [0.3, 0.15]}], "remove": ["fire_bowl"]})),
  [{"id": "double_row", "weight": 3}, {"id": "roofless", "weight": 1, "add": [{"id": "rubble_heap", "at": "wall"}, {"id": "silt_drift", "at": [0.5, 0.6]}]}],
  "The colonnade: a long processional walk between two rows of columns, aisles behind them, statues of the god's saints in the aisles.",
  stretch=1.2))

doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": KIND,
  "programme": {"built_for": "a priesthood of the waters, to keep the god's sacred pool and wash the faithful",
    "rooms": [
      {"purpose": "flooded_portico", "count": [1, 1], "zone": "entry", "roles": ["entrance"], "required": True},
      {"purpose": "ablution_pool", "count": [1, 2], "zone": "entry", "roles": ["room", "side"], "required": True},
      {"purpose": "cloister_walk", "count": [0, 4], "zone": "any", "roles": ["room"]},
      {"purpose": "colonnade", "count": [0, 1], "zone": "entry", "roles": ["set_piece"]},
      {"purpose": "priests_cell", "count": [1, 4], "zone": "mid", "roles": ["room", "side"]},
      {"purpose": "novice_dormitory", "count": [0, 1], "zone": "entry", "roles": ["room"]},
      {"purpose": "refectory", "count": [0, 1], "zone": "mid", "roles": ["room"]},
      {"purpose": "scriptorium", "count": [0, 1], "zone": "mid", "roles": ["room"]},
      {"purpose": "offering_room", "count": [1, 2], "zone": "any", "roles": ["room"]},
      {"purpose": "vestry", "count": [0, 1], "zone": "mid", "roles": ["room"]},
      {"purpose": "idol_chamber", "count": [0, 2], "zone": "mid", "roles": ["room"]},
      {"purpose": "drowned_cell", "count": [0, 6], "zone": "any", "roles": ["side"]},
      {"purpose": "penitent_cell", "count": [0, 3], "zone": "deep", "roles": ["side"]},
      {"purpose": "high_priest_cell", "count": [0, 1], "zone": "mid", "roles": ["key"]},
      {"purpose": "sluice_wheel", "count": [0, 2], "zone": "any", "roles": ["lever"]},
      {"purpose": "temple_treasury", "count": [0, 2], "zone": "deep", "roles": ["reward"]},
      {"purpose": "idol_cache", "count": [0, 3], "zone": "any", "roles": ["secret"]},
      {"purpose": "upper_cloister", "count": [0, 1], "zone": "entry", "roles": ["stair_up"]},
      {"purpose": "lower_cloister", "count": [0, 1], "zone": "deep", "roles": ["stair_down"]},
      {"purpose": "mirror_pool", "count": [0, 1], "zone": "mid", "roles": ["set_piece"]},
      {"purpose": "inner_sanctum", "count": [1, 1], "zone": "deep", "roles": ["hall"], "required": True},
      {"purpose": "drowned_altar", "count": [1, 1], "zone": "deep", "roles": ["boss"], "required": True}],
    "near": [["ablution_pool", "flooded_portico"], ["colonnade", "flooded_portico"], ["refectory", "priests_cell"], ["scriptorium", "priests_cell"],
             ["vestry", "offering_room"], ["high_priest_cell", "inner_sanctum"], ["temple_treasury", "high_priest_cell"],
             ["sluice_wheel", "inner_sanctum"], ["idol_chamber", "offering_room"], ["drowned_altar", "inner_sanctum"]],
    "far": [["scriptorium", "ablution_pool"], ["penitent_cell", "flooded_portico"], ["temple_treasury", "flooded_portico"],
            ["refectory", "drowned_altar"], ["scriptorium", "sluice_wheel"]],
    "reuse": {"cult": {"inner_sanctum": "rite_pool", "idol_chamber": "new_idol", "scriptorium": "heresy_library", "drowned_altar": "altar_of_the_deep"},
              "drowned": {"ablution_pool": "spawning_pool", "priests_cell": "drowned_roost", "mirror_pool": "drowned_court", "drowned_cell": "drowned_roost"},
              "beasts": {"refectory": "den", "drowned_cell": "nest", "idol_cache": "web_nest"}}},
  "props": PROPS,
  "blueprints": B}
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(doc), sys.stdout, indent=1)
print()
