"""Authoring source of data/themes/fantasy/dungeons/blueprints/sunken_temple.json (run: python3 -I -B this.py > out).

A sunken temple was built by a priesthood of the waters: a portico on the steps, a cloister ring of washing
rooms, cells, a scriptorium and offering rooms, and the sanctum sunk in the middle round its sacred pool. The
land fell and the water came in. Cults reclaim the rites, the drowned keep the cloister, beasts nest in the dry
corners. Pools and still water everywhere; high, cool, pillared rooms.
"""
import json, sys

KIND = "sunken_temple"


def ch(age=None, flood=None, fire=None, occ=None):
    return {"age": age or {"remove": ["candles"], "add": [{"id": "silt_drift", "at": [0.5, 0.75]}, {"id": "rubble", "at": "wall", "min_side": 11.0}]},
            "flood": flood or {"water": 0.6, "remove": ["candles", "brazier"], "add": [{"id": "kelp_mass", "at": "wall", "min_side": 10.5}]},
            "fire": fire or {"char": True, "remove": ["tapestry", "scroll_rack"]},
            "occupant": occ or dict(OCC)}


# A fight room keeps its middle clear (the generator's clear disc): what a change brings that blocks comes only once
# the room is wide enough for it along a wall (min_side); flat things come at every size.
CULT = {"add": [{"id": "ritual_circle", "at": [0.5, 0.5]}, {"id": "candles", "at": [0.5, 0.25]}, {"id": "idol", "at": "wall", "min_side": 10.5}]}
DROWNED = {"add": [{"id": "kelp_mass", "at": "wall", "min_side": 10.5}, {"id": "silt_drift", "at": [0.45, 0.6]}], "remove": ["candles", "brazier", "fire_bowl"]}
BEASTS = {"add": [{"id": "egg_clutch", "at": "wall", "min_side": 11.0}, {"id": "nest", "at": "wall", "min_side": 13.0}], "remove": ["candles"]}
OCC = {"cult": CULT, "drowned": DROWNED, "beasts": BEASTS}


def wide(s, *ps):
    """Furniture that comes only once the room's smaller side reaches s metres (the generator stretched it)."""
    return [dict(p, min_side=s) for p in ps]


def no_min_side(change):
    """A room that is not a fight room has no clear disc: the change's furniture comes at every size."""
    out = {}
    for k, c in change.items():
        if not isinstance(c, dict):
            out[k] = c
        elif k == "occupant":
            out[k] = {f: dict(b, add=[{a: v for a, v in p.items() if a != "min_side"} for p in b.get("add", [])]) if isinstance(b, dict) else b
                      for f, b in c.items()}
        else:
            out[k] = dict(c, add=[{a: v for a, v in p.items() if a != "min_side"} for p in c["add"]]) if "add" in c else dict(c)
    return out


def occ(**over):
    o = dict(OCC)
    o.update(over)
    return o


def bp(id, purposes, roles, fight, size, entrances, props, lights, sight, cover, patrol, ambush, loot, clue_spots,
       change, variants, doc, stretch=1.3):
    return {"id": id, "kinds": [KIND], "purposes": purposes, "roles": roles, "fight": fight,
            "size": size, "mirror": True, "turn": True, "stretch": stretch,
            "entrances": entrances, "props": props, "lights": lights, "sight": sight, "cover": cover,
            "patrol": patrol, "ambush": ambush, "loot": loot, "clue_spots": clue_spots,
            "change": change if fight or "boss" in roles else no_min_side(change),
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
B.append(bp("temple_portico", ["flooded_portico"], ["entrance"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, N_DOOR],
  [{"id": "fire_bowl", "at": [0.22, 0.0], "anchor": "wall:n"}, {"id": "fire_bowl", "at": [0.78, 0.0], "anchor": "wall:n"},
   {"id": "water_spout", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"}, {"id": "carved_relief", "at": [0.5, 0.0], "anchor": "wall:n"}]
  + wide(10.5, {"id": "statue", "at": [0.1, 0.0], "anchor": "wall:n"}, {"id": "statue", "at": [0.9, 0.0], "anchor": "wall:n"})
  + wide(11.0, {"id": "font", "at": [0.0, 0.3], "anchor": "wall:w"}, {"id": "pillar", "at": [0.08, 0.9]}, {"id": "pillar", "at": [0.92, 0.9]})
  + wide(12.0, {"id": "pillar", "at": [0.3, 0.9]}, {"id": "pillar", "at": [0.7, 0.9]}),
  [{"at": [0.22, 0.06], "kind": "fire_bowl", "h": 1.0}, {"at": [0.78, 0.06], "kind": "fire_bowl", "h": 1.0}, {"at": [0.5, 0.95], "kind": "daylight", "h": 4.0}],
  [AXIS], [{"at": [0.08, 0.9], "kind": "high"}, {"at": [0.92, 0.9], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.3], [0.2, 0.5], [0.8, 0.5]], [{"at": [0.1, 0.8], "kind": "behind_pillar"}, {"at": [0.1, 0.12], "kind": "behind_statue"}],
  [{"at": [0.06, 0.3], "kind": "font"}], [{"at": [0.5, 0.0], "kind": "dedication"}, {"at": [1.0, 0.4], "kind": "water_marks"}],
  ch(flood={"water": 0.8, "remove": ["fire_bowl"], "add": [{"id": "kelp_mass", "at": "wall", "min_side": 10.5}]}),
  [{"id": "four_columns", "weight": 3}, {"id": "fallen_column", "weight": 1, "remove": ["pillar"],
       "add": wide(11.0, {"id": "pillar", "at": [0.08, 0.9]}, {"id": "pillar", "at": [0.92, 0.9]})
              + wide(12.0, {"id": "collapsed_beam", "at": [0.3, 0.88]})},
   {"id": "two_fonts", "weight": 1, "add": wide(11.0, {"id": "font", "at": [1.0, 0.2], "anchor": "wall:e"})}],
  "The portico at the head of the temple steps: the god's tale cut on the far wall with a fire bowl either side, guardians and a font for the first washing where the porch is wide, columns behind the doors."))

B.append(bp("temple_ablutions", ["ablution_pool"], ["room", "side"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, E_DOOR],
  [{"id": "stepped_pool", "at": [0.5, 0.42]}, {"id": "bath", "at": [0.18, 0.0], "anchor": "wall:n"},
   {"id": "water_spout", "at": [0.18, 0.0], "anchor": "wall:n"}, {"id": "bench", "at": [1.0, 0.85], "facing": "w", "anchor": "wall:e"}, {"id": "candles", "at": [0.85, 0.1]}]
  + wide(11.0, {"id": "basin", "at": [0.0, 0.2], "anchor": "wall:w"}, {"id": "basin", "at": [0.0, 0.45], "anchor": "wall:w"},
         {"id": "basin", "at": [0.0, 0.7], "anchor": "wall:w"}),
  [{"at": [0.85, 0.1], "kind": "candles", "h": 0.6}, {"at": [0.5, 0.42], "kind": "water_shimmer", "h": 0.0}],
  [AXIS], [{"at": [0.18, 0.04], "kind": "low"}], [[0.5, 0.85], [0.25, 0.42], [0.75, 0.42]], [{"at": [0.94, 0.06], "kind": "corner"}],
  [{"at": [0.5, 0.42], "kind": "pool_floor"}], [{"at": [0.18, 0.0], "kind": "spout_carving"}],
  ch(occ=occ(drowned={"add": [{"id": "kelp_mass", "at": "wall", "min_side": 10.5}, {"id": "egg_clutch", "at": [0.88, 0.08], "min_side": 11.0}], "remove": ["candles"]})),
  [{"id": "one_pool", "weight": 3}, {"id": "two_baths", "weight": 1, "add": wide(11.0, {"id": "bath", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"})}],
  "The ablutions: a stepped pool in the floor, a bath under the spout, washing basins down one wall where it is long; every priest washed here before the rites."))

B.append(bp("temple_priests_cells", ["priests_cell", "novice_dormitory"], ["room", "side"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, W_DOOR],
  [{"id": "cot", "at": [1.0, 0.14], "anchor": "wall:e"}, {"id": "cot", "at": [1.0, 0.86], "anchor": "wall:e"},
   {"id": "desk", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "chest", "at": [0.7, 0.0], "anchor": "wall:n"},
   {"id": "shrine_niche", "at": [0.45, 0.0], "anchor": "wall:n"}, {"id": "candles", "at": [0.45, 0.06]}]
  + wide(11.0, {"id": "cot", "at": [1.0, 0.38], "anchor": "wall:e"}, {"id": "cot", "at": [1.0, 0.62], "anchor": "wall:e"}),
  [{"at": [0.45, 0.06], "kind": "candles", "h": 0.8}], [AXIS], [{"at": [0.7, 0.04], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.2, 0.6]], [{"at": [0.06, 0.9], "kind": "corner"}],
  [{"at": [0.7, 0.08], "kind": "chest"}, {"at": [0.2, 0.08], "kind": "desk"}], [{"at": [0.2, 0.04], "kind": "rule_book"}],
  ch(),
  [{"id": "four_cots", "weight": 3}, {"id": "screened", "weight": 1, "add": [{"id": "tapestry", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}]}],
  "Priests' cells under one vault: cots in a row down one wall, a chest and a shrine on the far wall, the rule book on the desk."))

B.append(bp("temple_offering_room", ["offering_room", "vestry"], ["room"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [S_MAIN, E_DOOR],
  [{"id": "offering_bowl", "at": [0.3, 0.06]}, {"id": "offering_bowl", "at": [0.7, 0.06]}, {"id": "offering_bowl", "at": [0.5, 0.04]},
   {"id": "shelf", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "chest", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"},
   {"id": "tapestry", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}, {"id": "candles", "at": [0.4, 0.12]}, {"id": "candles", "at": [0.6, 0.12]}]
  + wide(10.5, {"id": "altar", "at": [0.5, 0.0], "anchor": "wall:n"}),
  [{"at": [0.4, 0.12], "kind": "candles", "h": 0.8}, {"at": [0.6, 0.12], "kind": "candles", "h": 0.8}],
  [AXIS], [{"at": [0.5, 0.05], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.8, 0.6]], [{"at": [0.06, 0.06], "kind": "corner"}],
  [{"at": [0.5, 0.1], "kind": "offerings"}, {"at": [0.07, 0.8], "kind": "vestment_chest"}], [{"at": [0.5, 0.0], "kind": "offering_list"}],
  ch(),
  [{"id": "plain", "weight": 3}, {"id": "heaped", "weight": 1, "add": wide(11.0, {"id": "loot_pile", "at": [0.88, 0.85]})}],
  "Where the faithful left gifts: bowls heaped at the far wall, on a low altar where the room is wide; the vestments chest and shelves to one side."))

B.append(bp("temple_idol_chamber", ["idol_chamber"], ["room"], True, {"w": [9, 12], "d": [9, 13], "h": [4, 6]},
  [S_MAIN],
  [{"id": "carved_relief", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "fire_bowl", "at": [0.22, 0.0], "anchor": "wall:n"}, {"id": "fire_bowl", "at": [0.78, 0.0], "anchor": "wall:n"},
   {"id": "carved_relief", "at": [0.0, 0.55], "facing": "e", "anchor": "wall:w"},
   {"id": "carved_relief", "at": [1.0, 0.55], "facing": "w", "anchor": "wall:e"}, {"id": "offering_bowl", "at": [0.5, 0.12]}]
  + wide(10.0, {"id": "plinth", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "idol", "at": [0.5, 0.0], "anchor": "wall:n", "blocks": False})
  + wide(11.0, {"id": "statue", "at": [0.0, 0.1], "anchor": "wall:w"}, {"id": "statue", "at": [1.0, 0.1], "anchor": "wall:e"}),
  [{"at": [0.22, 0.06], "kind": "fire_bowl", "h": 1.0}, {"at": [0.78, 0.06], "kind": "fire_bowl", "h": 1.0}],
  [AXIS], [{"at": [0.5, 0.04], "kind": "low"}], [[0.5, 0.85], [0.5, 0.25]], [{"at": [0.1, 0.2], "kind": "behind_statue"}, {"at": [0.9, 0.2], "kind": "behind_statue"}],
  [{"at": [0.5, 0.12], "kind": "offering"}], [{"at": [0.0, 0.55], "kind": "relief"}, {"at": [0.5, 0.0], "kind": "idol_base"}],
  ch(occ=occ(cult={"add": [{"id": "ritual_circle", "at": [0.5, 0.55]}, {"id": "candles", "at": [0.5, 0.35]}, {"id": "bone_pile", "at": "wall", "min_side": 11.0}]})),
  [{"id": "one_idol", "weight": 3}, {"id": "defaced", "weight": 1, "remove": ["idol"], "add": wide(11.0, {"id": "rubble", "at": [0.15, 0.9]})}],
  "The idol chamber: the god cut on the far wall, his image on a plinth before it where the room is wide, guardians either side, fire bowls before it, the tales of the god down both walls."))

B.append(bp("temple_scriptorium", ["scriptorium"], ["room"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, W_DOOR],
  [{"id": "desk", "at": [1.0, 0.15], "facing": "w", "anchor": "wall:e"}, {"id": "desk", "at": [1.0, 0.85], "facing": "w", "anchor": "wall:e"},
   {"id": "scroll_rack", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "scroll_rack", "at": [0.55, 0.0], "anchor": "wall:n"},
   {"id": "lectern", "at": [0.85, 0.0], "anchor": "wall:n"}, {"id": "candles", "at": [0.9, 0.3]}]
  + wide(10.5, {"id": "bookcase", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"})
  + wide(11.0, {"id": "desk", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e"}),
  [{"at": [0.9, 0.3], "kind": "candles", "h": 1.0}, {"at": [0.5, 0.0], "kind": "light_slot", "h": 3.5}],
  [AXIS], [{"at": [0.94, 0.15], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.75, 0.6]], [{"at": [0.06, 0.06], "kind": "behind_bookcase"}],
  [{"at": [0.85, 0.08], "kind": "lectern_book"}, {"at": [0.25, 0.05], "kind": "scrolls"}], [{"at": [0.85, 0.04], "kind": "tide_tables"}, {"at": [0.05, 0.2], "kind": "misshelved_book"}],
  ch(flood={"water": 0.4, "remove": ["candles", "scroll_rack"], "add": [{"id": "silt_drift", "at": [0.5, 0.5]}]}),
  [{"id": "plain", "weight": 3}, {"id": "copying_table", "weight": 1, "add": wide(11.0, {"id": "table", "at": [0.0, 0.75], "facing": "e", "anchor": "wall:w"})}],
  "The scriptorium: copyists' desks down one wall under the light slot, scroll racks on the far wall, the tide tables open on the lectern."))

B.append(bp("temple_refectory", ["refectory"], ["room"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, E_DOOR],
  [{"id": "hearth", "at": [0.14, 0.0], "anchor": "wall:n"}, {"id": "bench", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "cauldron", "at": [0.8, 0.0], "anchor": "wall:n"},
   {"id": "shelf", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}]
  + wide(10.5, {"id": "lectern", "at": [0.92, 0.75]}, {"id": "barrel", "at": [0.95, 0.0], "anchor": "wall:n"})
  + wide(11.0, {"id": "long_table", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}),
  [{"at": [0.14, 0.04], "kind": "hearth", "h": 0.8}], [AXIS], [{"at": [0.06, 0.5], "kind": "low"}],
  [[0.5, 0.85], [0.5, 0.3], [0.6, 0.6]], [{"at": [0.06, 0.06], "kind": "corner"}], [{"at": [0.94, 0.25], "kind": "shelf"}],
  [{"at": [0.92, 0.75], "kind": "reading"}],
  ch(occ=occ(beasts={"add": [{"id": "egg_clutch", "at": "wall", "min_side": 11.0}, {"id": "bone_midden", "at": "wall", "min_side": 12.0}], "remove": ["candles"]})),
  [{"id": "plain", "weight": 3}, {"id": "two_tables", "weight": 1, "remove": ["lectern", "shelf"], "add": wide(11.0, {"id": "long_table", "at": [1.0, 0.8], "facing": "w", "anchor": "wall:e"})}],
  "The refectory: a bench under the far wall, the hearth and pot at either end, the long table down a wall where the hall is long, a lectern for the reading at meals."))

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

B.append(bp("temple_high_priest", ["high_priest_cell"], ["key"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [S_MAIN, E_DOOR],
  [{"id": "bed", "at": [0.0, 0.15], "anchor": "wall:w"}, {"id": "desk", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "chair", "at": [0.25, 0.12]},
   {"id": "bookcase", "at": [0.75, 0.0], "anchor": "wall:n"}, {"id": "strongbox", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w"},
   {"id": "tapestry", "at": [0.0, 0.45], "facing": "e", "anchor": "wall:w"}, {"id": "candles", "at": [0.4, 0.05]}]
  + wide(11.0, {"id": "basin", "at": [1.0, 0.85], "anchor": "wall:e"}),
  [{"at": [0.4, 0.05], "kind": "candles", "h": 0.9}], [AXIS], [{"at": [0.25, 0.04], "kind": "low"}],
  [[0.5, 0.85], [0.5, 0.3], [0.75, 0.55]], [{"at": [0.94, 0.06], "kind": "behind_bookcase"}],
  [{"at": [0.06, 0.7], "kind": "key_box"}, {"at": [0.25, 0.08], "kind": "desk"}], [{"at": [0.25, 0.04], "kind": "diary"}, {"at": [0.0, 0.45], "kind": "tapestry"}],
  ch(),
  [{"id": "plain", "weight": 3}, {"id": "private_shrine", "weight": 1, "add": [{"id": "shrine_niche", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}, {"id": "candles", "at": [0.94, 0.25]}]}],
  "The high priest's lodging: bed, desk and books, a strongbox where the sanctum key was kept, the diary that tells of the flood."))

B.append(bp("temple_sluice_room", ["sluice_wheel"], ["lever"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [S_MAIN, {"side": "w", "at": 0.3, "w": 2.2}],
  [{"id": "sluice", "at": [0.28, 0.0], "anchor": "wall:n"}, {"id": "valve_wheel", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "valve_wheel", "at": [0.75, 0.0], "anchor": "wall:n"},
   {"id": "drain_grate", "at": [0.28, 0.2]}, {"id": "drain_grate", "at": [0.4, 0.5]}, {"id": "water_spout", "at": [1.0, 0.65], "facing": "w", "anchor": "wall:e"},
   {"id": "lantern_post", "at": [0.08, 0.85]}]
  + wide(10.5, {"id": "counterweight", "at": [1.0, 0.3], "anchor": "wall:e"}),
  [{"at": [0.08, 0.85], "kind": "lantern", "h": 2.0}], [AXIS], [{"at": [0.94, 0.3], "kind": "low"}],
  [[0.5, 0.85], [0.5, 0.3]], [{"at": [0.94, 0.06], "kind": "behind_counterweight"}], [{"at": [0.5, 0.06], "kind": "wheel_key"}],
  [{"at": [0.28, 0.0], "kind": "water_marks"}, {"at": [0.5, 0.0], "kind": "wheel_marks"}],
  ch(flood={"water": 0.7, "remove": ["lantern_post"]}),
  [{"id": "two_wheels", "weight": 3}, {"id": "seized", "weight": 1, "add": wide(11.0, {"id": "kelp_mass", "at": [1.0, 0.85], "anchor": "wall:e"})}],
  "The sluice room: the wheels that let the sacred water in and out of the sanctum, a grated channel down the floor, the counterweight on the wall."))

B.append(bp("temple_inner_sanctum", ["inner_sanctum"], ["hall"], True, {"w": [9, 14], "d": [9, 14], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, {"side": "e", "at": 0.75, "w": 2.2}, {"side": "w", "at": 0.75, "w": 2.2}, {"side": "n", "at": 0.5, "w": 2.2, "optional": True}],
  [{"id": "stepped_pool", "at": [0.5, 0.45]}, {"id": "fire_bowl", "at": [0.1, 0.0], "anchor": "wall:n"}, {"id": "fire_bowl", "at": [0.9, 0.0], "anchor": "wall:n"},
   {"id": "water_spout", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}]
  + wide(10.5, {"id": "altar", "at": [0.29, 0.0], "anchor": "wall:n"}, {"id": "statue", "at": [0.7, 0.0], "anchor": "wall:n"})
  + wide(11.0, {"id": "pillar", "at": [0.12, 0.15]}, {"id": "pillar", "at": [0.88, 0.15]})
  + wide(12.0, {"id": "pillar", "at": [0.12, 0.4]}, {"id": "pillar", "at": [0.88, 0.4]}, {"id": "pillar", "at": [0.12, 0.6]}, {"id": "pillar", "at": [0.88, 0.6]}),
  [{"at": [0.1, 0.06], "kind": "fire_bowl", "h": 1.0}, {"at": [0.9, 0.06], "kind": "fire_bowl", "h": 1.0}, {"at": [0.5, 0.45], "kind": "oculus", "h": 4.0}],
  [AXIS, [[0.0, 0.75], [1.0, 0.75]]], [{"at": [0.12, 0.15], "kind": "high"}, {"at": [0.88, 0.6], "kind": "high"}],
  [[0.5, 0.85], [0.25, 0.45], [0.5, 0.15], [0.75, 0.45]], [{"at": [0.06, 0.5], "kind": "behind_pillar"}, {"at": [0.94, 0.25], "kind": "behind_pillar"}],
  [{"at": [0.29, 0.1], "kind": "altar"}, {"at": [0.5, 0.45], "kind": "pool_floor"}], [{"at": [0.5, 0.0], "kind": "tide_carving"}, {"at": [0.0, 0.3], "kind": "spout"}],
  ch(flood={"water": 1.0, "remove": ["fire_bowl"], "add": [{"id": "kelp_mass", "at": "wall", "min_side": 10.5}]}),
  [{"id": "six_pillars", "weight": 3}, {"id": "dry_pool", "weight": 1, "add": [{"id": "silt_drift", "at": [0.5, 0.45]}, {"id": "rubble", "at": [0.12, 0.3], "min_side": 13.0}]},
   {"id": "two_altars", "weight": 1, "remove": ["statue"], "add": wide(10.5, {"id": "altar", "at": [0.71, 0.0], "anchor": "wall:n"})}],
  "The inner sanctum sunk in the cloister's heart: the sacred pool under an oculus, the altar at the far end, pillars round the pool where the hall is wide.",
  stretch=1.2))

B.append(bp("temple_drowned_altar", ["drowned_altar"], ["boss"], True, {"w": [13, 16], "d": [13, 17], "h": [5.5, 6]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}],
  [{"id": "dais", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "offering_bowl", "at": [0.5, 0.05]}, {"id": "stepped_pool", "at": [0.5, 0.55]},
   {"id": "pillar", "at": [0.06, 0.0], "anchor": "wall:n"}, {"id": "pillar", "at": [0.2, 0.0], "anchor": "wall:n"},
   {"id": "pillar", "at": [0.8, 0.0], "anchor": "wall:n"}, {"id": "pillar", "at": [0.94, 0.0], "anchor": "wall:n"},
   {"id": "water_spout", "at": [0.0, 0.35], "facing": "e", "anchor": "wall:w"}, {"id": "water_spout", "at": [1.0, 0.35], "facing": "w", "anchor": "wall:e"}]
  + wide(14.0, {"id": "pillar", "at": [0.0, 0.5], "anchor": "wall:w", "repeat": {"along": "v", "n": [3, 4], "span": 0.6}},
         {"id": "pillar", "at": [1.0, 0.5], "anchor": "wall:e", "repeat": {"along": "v", "n": [3, 4], "span": 0.6}})
  + wide(14.5, {"id": "altar", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "statue", "at": [0.3, 0.0], "anchor": "wall:n"},
         {"id": "statue", "at": [0.7, 0.0], "anchor": "wall:n"}),
  [{"at": [0.5, 0.55], "kind": "pool_glow", "h": 0.0}, {"at": [0.5, 0.05], "kind": "altar_lamp", "h": 2.0}],
  [AXIS], [{"at": [0.06, 0.03], "kind": "high"}, {"at": [0.94, 0.03], "kind": "high"}, {"at": [0.5, 0.04], "kind": "low"}],
  [[0.5, 0.25], [0.25, 0.55], [0.75, 0.55], [0.5, 0.8]], [{"at": [0.13, 0.08], "kind": "behind_pillar"}, {"at": [0.5, 0.55], "kind": "under_water"}],
  [{"at": [0.5, 0.06], "kind": "altar"}], [{"at": [0.5, 0.0], "kind": "flood_prophecy"}],
  ch(age={"remove": ["candles"], "add": [{"id": "silt_drift", "at": [0.5, 0.75]}, {"id": "rubble", "at": [0.85, 0.92], "min_side": 15.5}]},
     flood={"water": 1.2, "remove": []},
     occ=occ(cult={"add": [{"id": "ritual_circle", "at": [0.5, 0.5]}, {"id": "candles", "at": [0.5, 0.25]}, {"id": "idol", "at": [0.13, 0.0], "anchor": "wall:n"}]},
             drowned={"add": [{"id": "silt_drift", "at": [0.45, 0.6]}, {"id": "kelp_mass", "at": [0.87, 0.0], "facing": "e", "anchor": "wall:n", "min_side": 16.0}], "remove": ["candles"]},
             beasts={"add": [{"id": "bones_named", "at": [0.3, 0.2]}, {"id": "egg_clutch", "at": [1.0, 0.12], "anchor": "wall:e", "min_side": 15.0}], "remove": ["candles"]})),
  [{"id": "six_pillars", "weight": 3}, {"id": "broken_roof", "weight": 1,
    "add": [{"id": "silt_drift", "at": [0.3, 0.3]}, {"id": "rubble", "at": [0.15, 0.92], "min_side": 15.5}, {"id": "collapsed_beam", "at": [0.075, 0.5], "facing": "e", "min_side": 15.0}]}],
  "The drowned altar: the god's dais at the far end between columns, the altar and its guardians on it where the hall is wide, a great pool before it, water spilling from the walls; a wide floor round the pool to fight on."))

B.append(bp("temple_cloister_stair", ["upper_cloister", "lower_cloister"], ["stair_up", "stair_down"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [S_MAIN, {"side": "e", "at": 0.7, "w": 2.2}],
  [{"id": "stair_flight", "at": [0.0, 0.3], "facing": "n", "anchor": "wall:w"}, {"id": "pillar", "at": [0.28, 0.0], "anchor": "wall:n"},
   {"id": "candles", "at": [0.6, 0.05]}]
  + wide(10.5, {"id": "statue", "at": [0.8, 0.0], "anchor": "wall:n"})
  + wide(11.0, {"id": "font", "at": [1.0, 0.25], "anchor": "wall:e"}),
  [{"at": [0.6, 0.05], "kind": "candles", "h": 0.6}, {"at": [0.1, 0.1], "kind": "light_shaft", "h": 4.0}],
  [AXIS, [[0.1, 0.8], [0.1, 0.0]]], [{"at": [0.28, 0.04], "kind": "high"}],
  [[0.5, 0.85], [0.6, 0.35], [0.15, 0.7]], [{"at": [0.35, 0.1], "kind": "behind_pillar"}], [{"at": [0.94, 0.25], "kind": "font"}],
  [{"at": [0.8, 0.0], "kind": "statue_base"}],
  ch(),
  [{"id": "plain", "weight": 3}, {"id": "arcaded", "weight": 1, "add": wide(11.0, {"id": "pillar", "at": [0.28, 0.9]})}],
  "A stair between the cloister and the sanctum level: the flight against one wall behind a column, a font at the landing."))

B.append(bp("temple_mirror_pool", ["mirror_pool"], ["set_piece"], True, {"w": [9, 14], "d": [9, 14], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 3.5, "main": True}, {"side": "n", "at": 0.5, "w": 2.2}],
  [{"id": "pool", "at": [0.5, 0.5]}, {"id": "stepped_pool", "at": [0.5, 0.5]},
   {"id": "mirror_stand", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "mirror_stand", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
   {"id": "mirror_stand", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}, {"id": "mirror_stand", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"},
   {"id": "mirror_stand", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e"}, {"id": "mirror_stand", "at": [1.0, 0.8], "facing": "w", "anchor": "wall:e"}]
  + wide(10.5, {"id": "statue", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "statue", "at": [0.8, 0.0], "anchor": "wall:n"}),
  [{"at": [0.5, 0.5], "kind": "light_shaft", "h": 4.0}, {"at": [0.5, 0.5], "kind": "pool_reflection", "h": 0.0}],
  [AXIS, [[0.0, 0.5], [1.0, 0.5]]], [{"at": [0.2, 0.04], "kind": "high"}, {"at": [0.8, 0.04], "kind": "high"}],
  [[0.5, 0.85], [0.2, 0.5], [0.5, 0.15], [0.8, 0.5]], [{"at": [0.1, 0.06], "kind": "behind_statue"}, {"at": [0.5, 0.5], "kind": "reflection"}],
  [{"at": [0.5, 0.5], "kind": "pool_floor"}], [{"at": [0.0, 0.5], "kind": "mirror_angle"}, {"at": [0.5, 0.0], "kind": "wall"}],
  ch(fire={"char": True, "remove": ["mirror_stand"]},
     occ=occ(drowned={"add": [{"id": "kelp_mass", "at": [0.1, 1.0], "anchor": "wall:s", "min_side": 10.5}, {"id": "kelp_mass", "at": [0.9, 1.0], "anchor": "wall:s", "min_side": 10.5}], "remove": []},
             cult={"add": [{"id": "ritual_circle", "at": [0.5, 0.5]}, {"id": "candles", "at": [0.5, 0.25]}, {"id": "idol", "at": [0.25, 1.0], "anchor": "wall:s", "min_side": 10.5}]},
             beasts={"add": [{"id": "egg_clutch", "at": [0.75, 1.0], "anchor": "wall:s", "min_side": 11.0}], "remove": ["candles"]})),
  [{"id": "six_mirrors", "weight": 3}, {"id": "shattered", "weight": 1, "remove": ["mirror_stand"],
    "add": [{"id": "rubble", "at": [0.0, 0.2], "anchor": "wall:w", "min_side": 11.0}, {"id": "mirror_stand", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}]}],
  "The mirror pool: a great still pool under a light shaft, mirrors on both walls turning the light down onto the water; you see the room twice."))

B.append(bp("temple_colonnade", ["colonnade", "cloister_walk"], ["set_piece", "room"], True, {"w": [9, 13], "d": [9, 14], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 3.5, "main": True}, {"side": "n", "at": 0.5, "w": 3.5}, {"side": "e", "at": 0.5, "w": 2.2}, {"side": "w", "at": 0.5, "w": 2.2}],
  [{"id": "fire_bowl", "at": [0.15, 0.0], "anchor": "wall:n"}, {"id": "fire_bowl", "at": [0.85, 0.0], "anchor": "wall:n"},
   {"id": "water_spout", "at": [0.0, 0.75], "facing": "e", "anchor": "wall:w"}]
  + wide(11.0, *[{"id": "pillar", "at": [u, v], "anchor": a} for u, a in ((0.0, "wall:w"), (1.0, "wall:e")) for v in (0.12, 0.35, 0.65, 0.88)])
  + wide(12.0, {"id": "statue", "at": [0.3, 0.0], "anchor": "wall:n"}, {"id": "statue", "at": [0.7, 0.0], "anchor": "wall:n"}),
  [{"at": [0.15, 0.06], "kind": "fire_bowl", "h": 1.0}, {"at": [0.85, 0.06], "kind": "fire_bowl", "h": 1.0}, {"at": [0.5, 0.5], "kind": "clerestory", "h": 4.0}],
  [AXIS, [[0.0, 0.5], [1.0, 0.5]]], [{"at": [0.04, 0.35], "kind": "high"}, {"at": [0.96, 0.65], "kind": "high"}],
  [[0.5, 0.9], [0.5, 0.1], [0.3, 0.4], [0.7, 0.6]], [{"at": [0.08, 0.2], "kind": "behind_pillar"}, {"at": [0.92, 0.8], "kind": "behind_pillar"}],
  [{"at": [0.3, 0.08], "kind": "statue_base"}], [{"at": [0.0, 0.75], "kind": "spout"}, {"at": [1.0, 0.25], "kind": "wall"}],
  ch(occ=occ(beasts={"add": [{"id": "web_mass", "at": "wall"}, {"id": "egg_clutch", "at": [0.2, 1.0], "anchor": "wall:s", "min_side": 11.0}], "remove": ["fire_bowl"]})),
  [{"id": "double_row", "weight": 3}, {"id": "roofless", "weight": 1,
    "add": [{"id": "rubble_heap", "at": [0.8, 1.0], "anchor": "wall:s", "min_side": 13.0}, {"id": "silt_drift", "at": [0.5, 0.6]}]}],
  "The colonnade: a processional walk with the god's fire at the far end, rows of columns down both walls where it is wide, statues of the god's saints by the far door.",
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
