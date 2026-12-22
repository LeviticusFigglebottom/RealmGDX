"""Authoring source of data/themes/fantasy/dungeons/blueprints/spire.json (run: python3 -I -B this.py > out).

A spire was raised by a mage for study and power: a vestibule and guard room at the foot, the stair well
climbing through every storey, a library well away from the laboratory's fires, the master's bedchamber and
the observatory high up, the sanctum across the top. Later a cult takes the circles over, the master's
constructs keep their rounds without him, the dead of failed works linger. Rooms are round-walled, lined,
cluttered at the walls and tall; you climb, not descend.
"""
import json, sys

KIND = "spire"


def ch(age=None, flood=None, fire=None, occ=None):
    return {"age": age or {"remove": ["candles"], "add": [{"id": "rubble", "at": "wall"}, {"id": "web_mass", "at": "wall"}]},
            "flood": flood or {"water": 0.15, "remove": ["candles", "brazier"]},
            "fire": fire or {"char": True, "remove": ["bookcase", "scroll_rack", "tapestry"]},
            "occupant": occ or dict(OCC)}


CULT = {"add": [{"id": "ritual_circle", "at": [0.5, 0.5]}, {"id": "candles", "at": [0.5, 0.3]}, {"id": "idol", "at": "wall"}]}
CONSTRUCTS = {"add": [{"id": "construct_frame", "at": "wall"}, {"id": "plinth", "at": "wall"}]}
DEAD = {"add": [{"id": "bone_pile", "at": "wall"}], "remove": ["candles", "brazier"]}
OCC = {"cult": CULT, "constructs": CONSTRUCTS, "restless_dead": DEAD}


def occ(**over):
    o = dict(OCC)
    o.update(over)
    return o


def bp(id, purposes, roles, fight, size, entrances, props, lights, sight, cover, patrol, ambush, loot, clue_spots,
       change, variants, doc, stretch=1.25):
    return {"id": id, "kinds": [KIND], "purposes": purposes, "roles": roles, "fight": fight,
            "size": size, "mirror": True, "turn": True, "stretch": stretch,
            "entrances": entrances, "props": props, "lights": lights, "sight": sight, "cover": cover,
            "patrol": patrol, "ambush": ambush, "loot": loot, "clue_spots": clue_spots, "change": change,
            "variants": variants, "doc": doc}


S_MAIN = {"side": "s", "at": 0.5, "w": 2.6, "main": True}
N_DOOR = {"side": "n", "at": 0.5, "w": 2.2}
E_DOOR = {"side": "e", "at": 0.5, "w": 2.0}
W_DOOR = {"side": "w", "at": 0.5, "w": 2.0}
AXIS = [[0.5, 1.0], [0.5, 0.0]]

PROPS = {
    "orrery_machine": {"size": [4.0, 4.0, 3.5], "blocks": True, "cover": "high", "light": False, "climb": True,
                       "doc": "a brass orrery of rings and spheres on a geared drum; turning it works the spire's wards"},
    "star_telescope": {"size": [1.4, 2.6, 2.6], "blocks": True, "cover": "", "light": False, "climb": False,
                       "doc": "a long brass telescope on a geared mount, aimed through a slot in the dome"},
    "spiral_stair": {"size": [3.6, 3.6, 4.0], "blocks": True, "cover": "high", "light": False, "climb": False,
                     "doc": "a stone newel stair winding up (or down) through the floor; entered from its open side"},
    "wizard_wardrobe": {"size": [1.8, 0.7, 2.3], "blocks": True, "cover": "", "light": False, "climb": False,
                        "doc": "a tall carved wardrobe of robes"},
    "construct_frame": {"size": [1.2, 1.2, 2.4], "blocks": True, "cover": "high", "light": False, "climb": False,
                        "doc": "a dormant construct standing in its frame, or an unfinished one"},
    "alembic_bench": {"size": [2.2, 0.9, 1.6], "blocks": True, "cover": "low", "light": True, "climb": False,
                      "doc": "a bench of glass stills and burners, faintly bubbling"},
    "glyph_ward": {"size": [3.0, 3.0, 0.0], "blocks": False, "cover": "", "light": True, "climb": False,
                   "doc": "a ward of glyphs inlaid in the floor"},
}

B = []
B.append(bp("spire_vestibule", ["vestibule"], ["entrance"], True, {"w": [12, 15], "d": [12, 15], "h": [6, 9]},
  [{"side": "s", "at": 0.5, "w": 2.6, "main": True}, N_DOOR, E_DOOR],
  [{"id": "armour_stand", "at": [0.3, 0.0], "anchor": "wall:n"}, {"id": "armour_stand", "at": [0.7, 0.0], "anchor": "wall:n"},
   {"id": "bench", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "mirror_stand", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w"},
   {"id": "lantern_post", "at": [0.12, 0.88]}, {"id": "lantern_post", "at": [0.88, 0.88]}, {"id": "glyph_ward", "at": [0.5, 0.55]},
   {"id": "tapestry", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}],
  [{"at": [0.12, 0.88], "kind": "lantern", "h": 2.0}, {"at": [0.88, 0.88], "kind": "lantern", "h": 2.0}, {"at": [0.5, 0.55], "kind": "ward_glow", "h": 0.0}],
  [AXIS], [{"at": [0.3, 0.04], "kind": "high"}, {"at": [0.7, 0.04], "kind": "high"}], [[0.5, 0.85], [0.5, 0.25], [0.8, 0.5]], [{"at": [0.15, 0.08], "kind": "behind_armour"}],
  [{"at": [0.07, 0.3], "kind": "under_bench"}], [{"at": [0.5, 0.55], "kind": "ward_glyphs"}, {"at": [0.0, 0.7], "kind": "mirror"}],
  ch(occ=occ(constructs={"add": [{"id": "construct_frame", "at": [0.2, 0.12]}, {"id": "construct_frame", "at": [0.8, 0.12]}]})),
  [{"id": "two_guardians", "weight": 3}, {"id": "bare", "weight": 1, "remove": ["armour_stand", "tapestry"], "add": [{"id": "crate", "at": "wall"}]}],
  "The tower door's vestibule: two suits of armour by the inner door, a bench and a mirror, a ward ring in the floor that knows who comes in."))

B.append(bp("spire_guard_room", ["guard_room"], ["room", "side"], True, {"w": [11, 14], "d": [11, 14], "h": [4, 6]},
  [S_MAIN, W_DOOR],
  [{"id": "table", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"}, {"id": "chair", "at": [0.8, 0.3]}, {"id": "weapon_rack", "at": [0.5, 0.0], "anchor": "wall:n"},
   {"id": "bunk", "at": [0.0, 0.15], "facing": "e", "anchor": "wall:w"}, {"id": "chest", "at": [1.0, 0.75], "facing": "w", "anchor": "wall:e"},
   {"id": "brazier", "at": [0.85, 0.06]}],
  [{"at": [0.85, 0.06], "kind": "brazier", "h": 1.0}], [AXIS], [{"at": [0.92, 0.3], "kind": "low"}],
  [[0.5, 0.85], [0.5, 0.3], [0.3, 0.6]], [{"at": [0.06, 0.88], "kind": "corner"}], [{"at": [0.95, 0.75], "kind": "chest"}],
  [{"at": [0.92, 0.3], "kind": "watch_log"}],
  ch(),
  [{"id": "plain", "weight": 3}, {"id": "two_bunks", "weight": 1, "add": [{"id": "bunk", "at": [0.0, 0.85], "facing": "e", "anchor": "wall:w"}]}],
  "The guard room at the tower's foot: a table and a watch log, a rack of weapons, a bunk for the night man."))

B.append(bp("spire_stair_well", ["stair_well"], ["hall"], True, {"w": [16, 20], "d": [18, 22], "h": [12, 20]},
  [{"side": "s", "at": 0.5, "w": 3.0, "main": True}, {"side": "e", "at": 0.7, "w": 2.2}, {"side": "w", "at": 0.7, "w": 2.2}],
  [{"id": "walkway_rail", "at": [0.56, 0.38], "facing": "s", "repeat": {"along": "u", "n": [4, 4], "span": 0.6}},
   {"id": "stair_flight", "at": [0.0, 0.2], "facing": "n", "anchor": "wall:w"}, {"id": "statue", "at": [0.0, 0.5], "anchor": "wall:w"},
   {"id": "lantern_post", "at": [0.9, 0.45]}, {"id": "lantern_post", "at": [0.25, 0.45]}, {"id": "tapestry", "at": [1.0, 0.9], "facing": "w", "anchor": "wall:e"}],
  [{"at": [0.9, 0.45], "kind": "lantern", "h": 2.0}, {"at": [0.25, 0.45], "kind": "lantern", "h": 2.0}, {"at": [0.55, 0.15], "kind": "well_glow_below", "h": 0.0}],
  [AXIS, [[0.5, 0.45], [0.5, 0.05]]], [{"at": [0.56, 0.38], "kind": "low"}],
  [[0.5, 0.85], [0.2, 0.6], [0.8, 0.6], [0.08, 0.15]], [{"at": [0.06, 0.6], "kind": "behind_statue"}],
  [{"at": [0.9, 0.9], "kind": "landing"}], [{"at": [0.56, 0.38], "kind": "rail_marks"}, {"at": [0.0, 0.5], "kind": "statue_plinth"}],
  ch(age={"remove": ["candles", "lantern_post"], "add": [{"id": "rubble", "at": "wall"}, {"id": "web_mass", "at": "wall"}]}),
  [{"id": "railed", "weight": 3}, {"id": "broken_rail", "weight": 1, "remove": ["walkway_rail"], "add": [{"id": "walkway_rail", "at": [0.66, 0.38], "facing": "s", "repeat": {"along": "u", "n": [2, 2], "span": 0.3}}]}],
  "The stair well: a gallery round the open well of the tower, a rail across and the drop beyond it; you look down storeys, and the stair hugs the wall.",
  stretch=1.15))

B.append(bp("spire_library", ["library"], ["room"], True, {"w": [13, 16], "d": [13, 16], "h": [6, 10]},
  [S_MAIN, E_DOOR],
  [{"id": "bookcase", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "bookcase", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "bookcase", "at": [0.8, 0.0], "anchor": "wall:n"},
   {"id": "bookcase", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "bookcase", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
   {"id": "bookcase", "at": [0.0, 0.75], "facing": "e", "anchor": "wall:w"}, {"id": "bookcase", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"},
   {"id": "scroll_rack", "at": [1.0, 0.82], "facing": "w", "anchor": "wall:e"}, {"id": "lectern", "at": [0.5, 0.12]}, {"id": "ladder", "at": [0.35, 0.02]},
   {"id": "candles", "at": [0.5, 0.18]}],
  [{"at": [0.5, 0.18], "kind": "candles", "h": 1.2}, {"at": [0.5, 0.5], "kind": "floating_light", "h": 4.0}],
  [AXIS], [{"at": [0.5, 0.12], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.25, 0.6], [0.75, 0.6]], [{"at": [0.08, 0.08], "kind": "behind_bookcase"}],
  [{"at": [0.5, 0.15], "kind": "lectern_book"}, {"at": [0.06, 0.5], "kind": "shelf"}], [{"at": [0.06, 0.75], "kind": "misshelved_book"}, {"at": [0.5, 0.12], "kind": "open_book"}],
  ch(occ=occ(restless_dead={"add": [{"id": "bone_pile", "at": "wall"}, {"id": "candles", "at": [0.3, 0.6]}], "remove": []},
             cult={"add": [{"id": "ritual_circle", "at": [0.5, 0.55]}, {"id": "idol", "at": "wall"}]})),
  [{"id": "lined", "weight": 3}, {"id": "reading_table", "weight": 2, "add": [{"id": "table", "at": [0.2, 1.0], "facing": "n", "anchor": "wall:s"}], "remove": []},
   {"id": "toppled", "weight": 1, "add": [{"id": "collapsed_beam", "at": [0.25, 0.4], "facing": "e"}]}],
  "The library: books on every wall to the ceiling, a ladder, a lectern with the last book read still open; the floor kept for pacing."))

B.append(bp("spire_laboratory", ["laboratory"], ["room"], True, {"w": [13, 16], "d": [13, 16], "h": [5, 8]},
  [S_MAIN, W_DOOR],
  [{"id": "alembic_bench", "at": [0.3, 0.0], "anchor": "wall:n"}, {"id": "alembic_bench", "at": [0.7, 0.0], "anchor": "wall:n"},
   {"id": "workbench", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"}, {"id": "jar_shelf", "at": [1.0, 0.65], "facing": "w", "anchor": "wall:e"},
   {"id": "cauldron", "at": [0.08, 0.15]}, {"id": "brazier", "at": [0.08, 0.28]}, {"id": "shelf", "at": [0.0, 0.85], "facing": "e", "anchor": "wall:w"},
   {"id": "drain_grate", "at": [0.5, 0.45]}],
  [{"at": [0.3, 0.04], "kind": "burners", "h": 1.2}, {"at": [0.7, 0.04], "kind": "burners", "h": 1.2}, {"at": [0.08, 0.28], "kind": "brazier", "h": 1.0}],
  [AXIS], [{"at": [0.94, 0.3], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.75, 0.5]], [{"at": [0.06, 0.06], "kind": "behind_cauldron"}],
  [{"at": [0.94, 0.65], "kind": "jars"}, {"at": [0.3, 0.06], "kind": "reagents"}], [{"at": [0.94, 0.3], "kind": "notes"}, {"at": [0.5, 0.45], "kind": "stain"}],
  ch(fire={"char": True, "remove": ["jar_shelf", "shelf"], "add": [{"id": "rubble", "at": "wall"}]},
     occ=occ(constructs={"add": [{"id": "construct_frame", "at": "wall"}, {"id": "construct_frame", "at": "wall"}, {"id": "anvil", "at": [0.3, 0.75]}]})),
  [{"id": "two_stills", "weight": 3}, {"id": "exploded", "weight": 1, "remove": ["alembic_bench"], "add": [{"id": "rubble", "at": [0.3, 0.08]}, {"id": "alembic_bench", "at": [0.7, 0.0], "anchor": "wall:n"}]}],
  "The laboratory: glass stills on the far wall, a cauldron over a brazier in one corner, jars of reagents along the other wall, a drain in the floor for the spills."))

B.append(bp("spire_observatory", ["observatory"], ["room"], True, {"w": [13, 16], "d": [13, 16], "h": [8, 12]},
  [S_MAIN, E_DOOR],
  [{"id": "star_telescope", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "map_table", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"},
   {"id": "scroll_rack", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w"}, {"id": "desk", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"},
   {"id": "chair", "at": [0.88, 0.2]}, {"id": "candles", "at": [0.08, 0.3]}],
  [{"at": [0.5, 0.1], "kind": "starlight_slot", "h": 9.0}, {"at": [0.08, 0.3], "kind": "candles", "h": 1.0}],
  [AXIS, [[0.5, 0.2], [0.5, 0.0]]], [{"at": [0.08, 0.3], "kind": "low"}], [[0.5, 0.85], [0.5, 0.35], [0.8, 0.6]], [{"at": [0.88, 0.06], "kind": "behind_telescope"}],
  [{"at": [0.94, 0.2], "kind": "star_charts"}], [{"at": [0.08, 0.3], "kind": "chart"}, {"at": [0.5, 0.0], "kind": "dome_slot"}],
  ch(flood={"water": 0.1, "remove": ["candles", "scroll_rack"]}),
  [{"id": "plain", "weight": 3}, {"id": "two_scopes", "weight": 1, "add": [{"id": "star_telescope", "at": [0.2, 0.0], "anchor": "wall:n"}]},
   {"id": "astrolabe", "weight": 1, "add": [{"id": "plinth", "at": [1.0, 0.75], "anchor": "wall:e"}]}],
  "The observatory high in the spire: a telescope through the dome's slot, star charts on the table, the master's desk of reckonings."))

B.append(bp("spire_summoning_room", ["summoning_room"], ["room"], True, {"w": [13, 16], "d": [13, 16], "h": [6, 10]},
  [S_MAIN],
  [{"id": "ritual_circle", "at": [0.5, 0.45]}, {"id": "brazier", "at": [0.08, 0.08]}, {"id": "brazier", "at": [0.92, 0.08]},
   {"id": "brazier", "at": [0.08, 0.8]}, {"id": "brazier", "at": [0.92, 0.8]}, {"id": "lectern", "at": [0.5, 0.82]},
   {"id": "chains", "at": [0.5, 0.05]}, {"id": "cage", "at": [0.0, 0.45], "anchor": "wall:w"}, {"id": "bookcase", "at": [1.0, 0.45], "facing": "w", "anchor": "wall:e"}],
  [{"at": [0.08, 0.08], "kind": "brazier", "h": 1.0}, {"at": [0.92, 0.08], "kind": "brazier", "h": 1.0}, {"at": [0.5, 0.45], "kind": "circle_glow", "h": 0.0}],
  [AXIS], [{"at": [0.06, 0.45], "kind": "high"}], [[0.5, 0.75], [0.25, 0.45], [0.75, 0.45]], [{"at": [0.06, 0.25], "kind": "behind_cage"}],
  [{"at": [0.5, 0.86], "kind": "grimoire"}, {"at": [0.94, 0.45], "kind": "shelf"}], [{"at": [0.5, 0.45], "kind": "broken_circle"}, {"at": [0.5, 0.82], "kind": "grimoire"}],
  ch(occ=occ(cult={"add": [{"id": "idol", "at": "wall"}, {"id": "candles", "at": [0.5, 0.25]}, {"id": "bone_pile", "at": "wall"}]})),
  [{"id": "one_circle", "weight": 3}, {"id": "warded", "weight": 1, "add": [{"id": "glyph_ward", "at": [0.5, 0.45]}, {"id": "mirror_stand", "at": [0.5, 0.0], "anchor": "wall:n"}]}],
  "The summoning room: a circle in the floor between four braziers, a cage for what came through, the grimoire on its lectern facing the circle."))

B.append(bp("spire_bedchamber", ["bedchamber"], ["room"], True, {"w": [12, 15], "d": [12, 15], "h": [5, 7]},
  [S_MAIN, W_DOOR],
  [{"id": "bed", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "wizard_wardrobe", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"},
   {"id": "chest", "at": [0.3, 0.0], "anchor": "wall:n"}, {"id": "desk", "at": [1.0, 0.65], "facing": "w", "anchor": "wall:e"},
   {"id": "mirror_stand", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "tapestry", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"},
   {"id": "candles", "at": [0.7, 0.05]}],
  [{"at": [0.7, 0.05], "kind": "candles", "h": 0.8}], [AXIS], [{"at": [0.5, 0.06], "kind": "low"}],
  [[0.5, 0.85], [0.5, 0.35], [0.25, 0.55]], [{"at": [0.94, 0.06], "kind": "behind_wardrobe"}],
  [{"at": [0.3, 0.06], "kind": "chest"}, {"at": [0.94, 0.65], "kind": "desk"}], [{"at": [0.94, 0.65], "kind": "letters"}, {"at": [0.0, 0.2], "kind": "mirror"}],
  ch(occ=occ(restless_dead={"add": [{"id": "bones_named", "at": [0.5, 0.12]}, {"id": "candles", "at": [0.3, 0.2]}], "remove": []})),
  [{"id": "plain", "weight": 3}, {"id": "canopied", "weight": 1, "add": [{"id": "tapestry", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "bath", "at": [1.0, 0.88], "anchor": "wall:e"}]}],
  "The master's bedchamber: the bed against the far wall, a wardrobe of robes, a desk of letters, a mirror that should not be looked into."))

B.append(bp("spire_specimen_room", ["specimen_room"], ["room"], True, {"w": [12, 15], "d": [12, 15], "h": [5, 7]},
  [S_MAIN, E_DOOR],
  [{"id": "cage", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "cage", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "cage", "at": [0.8, 0.0], "anchor": "wall:n"},
   {"id": "jar_shelf", "at": [0.0, 0.35], "facing": "e", "anchor": "wall:w"}, {"id": "jar_shelf", "at": [0.0, 0.65], "facing": "e", "anchor": "wall:w"},
   {"id": "embalming_slab", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}, {"id": "lantern_post", "at": [0.9, 0.85]}, {"id": "chains", "at": [0.5, 0.25]}],
  [{"at": [0.9, 0.85], "kind": "lantern", "h": 2.0}], [AXIS], [{"at": [0.2, 0.08], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.35], [0.3, 0.6]], [{"at": [0.06, 0.12], "kind": "behind_cage"}], [{"at": [0.06, 0.5], "kind": "jar"}, {"at": [0.92, 0.25], "kind": "slab"}],
  [{"at": [0.06, 0.65], "kind": "labels"}],
  ch(occ=occ(constructs={"add": [{"id": "construct_frame", "at": "wall"}]}, restless_dead={"add": [{"id": "bone_pile", "at": "wall"}, {"id": "bone_pile", "at": "wall"}]})),
  [{"id": "caged", "weight": 3}, {"id": "broken_out", "weight": 1, "remove": ["cage"], "add": [{"id": "cage", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "rubble", "at": "wall"}]}],
  "The specimen room: cages along the far wall, jars of things in fluid, a dissecting slab; one cage is bent open."))

B.append(bp("spire_closet", ["closet", "pantry"], ["side"], False, {"w": [5, 7], "d": [5, 7], "h": [3.5, 4.5]},
  [{"side": "s", "at": 0.5, "w": 2.0, "main": True}],
  [{"id": "shelf", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "crate", "at": [0.0, 0.5], "anchor": "wall:w"}, {"id": "barrel", "at": [0.9, 0.5]}, {"id": "candles", "at": [0.25, 0.06]}],
  [{"at": [0.25, 0.06], "kind": "candles", "h": 1.5}], [AXIS], [{"at": [0.08, 0.5], "kind": "low"}], [[0.5, 0.75], [0.5, 0.4]], [{"at": [0.85, 0.15], "kind": "corner"}],
  [{"at": [0.5, 0.1], "kind": "shelf"}], [{"at": [1.0, 0.3], "kind": "wall"}],
  ch(age={"remove": [], "add": [{"id": "web_mass", "at": "wall"}]}, occ=occ(constructs={"add": [{"id": "plinth", "at": "wall"}]},
     cult={"add": [{"id": "candles", "at": [0.5, 0.4]}]})),
  [{"id": "store", "weight": 3}, {"id": "robes", "weight": 1, "remove": ["barrel"], "add": [{"id": "wizard_wardrobe", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e"}]}],
  "A closet or pantry off the stair: a shelf, a crate, a cask."))

B.append(bp("spire_arcane_cache", ["arcane_cache"], ["reward"], False, {"w": [8, 11], "d": [8, 11], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 2.2, "main": True}],
  [{"id": "plinth", "at": [0.3, 0.3]}, {"id": "plinth", "at": [0.7, 0.3]}, {"id": "strongbox", "at": [0.5, 0.0], "anchor": "wall:n"},
   {"id": "shelf", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}, {"id": "glyph_ward", "at": [0.5, 0.6]}, {"id": "crystal_cluster", "at": [0.92, 0.1]}],
  [{"at": [0.92, 0.1], "kind": "crystal", "h": 1.0}, {"at": [0.5, 0.6], "kind": "ward_glow", "h": 0.0}], [AXIS], [{"at": [0.3, 0.3], "kind": "low"}, {"at": [0.7, 0.3], "kind": "low"}], [[0.5, 0.85], [0.5, 0.5]], [{"at": [0.1, 0.1], "kind": "corner"}],
  [{"at": [0.3, 0.3], "kind": "focus"}, {"at": [0.7, 0.3], "kind": "wand"}, {"at": [0.5, 0.08], "kind": "strongbox"}], [{"at": [0.5, 0.6], "kind": "ward"}],
  ch(),
  [{"id": "two_plinths", "weight": 3}, {"id": "scattered", "weight": 1, "remove": ["plinth"], "add": [{"id": "loot_pile", "at": [0.5, 0.25]}]}],
  "The master's cache: his foci on plinths behind a ward, a strongbox, a growth of crystal fed by what is stored here."))

B.append(bp("spire_hidden_study", ["hidden_study"], ["secret"], False, {"w": [6, 8], "d": [6, 8], "h": [3.5, 5]},
  [{"side": "s", "at": 0.5, "w": 2.0, "main": True}],
  [{"id": "desk", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "chair", "at": [0.5, 0.2]}, {"id": "bookcase", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
   {"id": "strongbox", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e"}, {"id": "candles", "at": [0.8, 0.08]}],
  [{"at": [0.8, 0.08], "kind": "candles", "h": 0.9}], [AXIS], [{"at": [0.5, 0.06], "kind": "low"}], [[0.5, 0.8], [0.5, 0.45]], [{"at": [0.15, 0.85], "kind": "behind_door"}],
  [{"at": [0.5, 0.1], "kind": "desk"}, {"at": [0.9, 0.5], "kind": "strongbox"}], [{"at": [0.5, 0.0], "kind": "true_journal"}],
  ch(),
  [{"id": "plain", "weight": 3}, {"id": "scrying", "weight": 1, "add": [{"id": "mirror_stand", "at": [0.9, 0.1]}]}],
  "A study hidden behind a bookcase: the desk where the master wrote what he told no one, a strongbox, the true journal."))

B.append(bp("spire_apprentice_room", ["apprentice_room"], ["key"], True, {"w": [12, 15], "d": [12, 15], "h": [4, 6]},
  [S_MAIN, E_DOOR],
  [{"id": "cot", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "cot", "at": [0.0, 0.45], "facing": "e", "anchor": "wall:w"},
   {"id": "desk", "at": [0.4, 0.0], "anchor": "wall:n"}, {"id": "desk", "at": [0.7, 0.0], "anchor": "wall:n"}, {"id": "bookcase", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"},
   {"id": "target_butt", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}, {"id": "chest", "at": [1.0, 0.8], "facing": "w", "anchor": "wall:e"}, {"id": "candles", "at": [0.55, 0.06]}],
  [{"at": [0.55, 0.06], "kind": "candles", "h": 0.9}], [AXIS], [{"at": [0.94, 0.8], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.7, 0.55]], [{"at": [0.94, 0.06], "kind": "corner"}],
  [{"at": [0.94, 0.8], "kind": "key_chest"}, {"at": [0.4, 0.06], "kind": "desk"}], [{"at": [0.7, 0.04], "kind": "lesson_notes"}, {"at": [0.06, 0.8], "kind": "scorched_target"}],
  ch(),
  [{"id": "two_apprentices", "weight": 3}, {"id": "three", "weight": 1, "add": [{"id": "cot", "at": [0.0, 0.62], "facing": "e", "anchor": "wall:w"}]}],
  "The apprentices' room: cots, two desks of lesson notes, a scorched practice target; the eldest kept the key to the upper stair."))

B.append(bp("spire_orrery", ["orrery"], ["lever"], True, {"w": [14, 17], "d": [15, 18], "h": [7, 10]},
  [S_MAIN, W_DOOR],
  [{"id": "orrery_machine", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "lever", "at": [0.2, 0.05]}, {"id": "lever", "at": [0.8, 0.05]},
   {"id": "winding_drum", "at": [1.0, 0.35], "facing": "w", "anchor": "wall:e"}, {"id": "desk", "at": [1.0, 0.75], "facing": "w", "anchor": "wall:e"},
   {"id": "chains", "at": [0.3, 0.2]}],
  [{"at": [0.5, 0.15], "kind": "orrery_lamps", "h": 3.0}], [AXIS], [{"at": [0.5, 0.12], "kind": "high"}],
  [[0.5, 0.85], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.94, 0.06], "kind": "behind_drum"}], [{"at": [0.92, 0.75], "kind": "desk"}],
  [{"at": [0.5, 0.0], "kind": "star_positions"}, {"at": [0.92, 0.75], "kind": "settings_note"}],
  ch(occ=occ(constructs={"add": [{"id": "construct_frame", "at": "wall"}, {"id": "glyph_ward", "at": [0.5, 0.6]}]})),
  [{"id": "brass", "weight": 3}, {"id": "jammed", "weight": 1, "add": [{"id": "collapsed_beam", "at": [0.25, 0.3], "facing": "e"}]}],
  "The orrery room: a brass orrery geared to the spire's wards against the far wall; set the planets right and a seal opens."))

B.append(bp("spire_orrery_hall", ["orrery_hall"], ["set_piece"], True, {"w": [20, 24], "d": [22, 26], "h": [12, 18]},
  [{"side": "s", "at": 0.5, "w": 3.0, "main": True}, N_DOOR, E_DOOR],
  [{"id": "orrery_machine", "at": [0.5, 0.25]}, {"id": "glyph_ward", "at": [0.5, 0.25]},
   {"id": "pillar", "at": [0.08, 0.1]}, {"id": "pillar", "at": [0.92, 0.1]}, {"id": "pillar", "at": [0.08, 0.9]}, {"id": "pillar", "at": [0.92, 0.9]},
   {"id": "star_telescope", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}, {"id": "bookcase", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"},
   {"id": "lever", "at": [0.5, 0.36]}, {"id": "lantern_post", "at": [0.25, 0.7]}, {"id": "lantern_post", "at": [0.75, 0.7]}],
  [{"at": [0.5, 0.25], "kind": "orrery_lamps", "h": 4.0}, {"at": [0.25, 0.7], "kind": "lantern", "h": 2.0}, {"at": [0.75, 0.7], "kind": "lantern", "h": 2.0}],
  [AXIS, [[0.0, 0.6], [1.0, 0.6]]], [{"at": [0.5, 0.25], "kind": "high"}, {"at": [0.08, 0.9], "kind": "high"}],
  [[0.5, 0.85], [0.2, 0.25], [0.8, 0.25], [0.5, 0.55]], [{"at": [0.5, 0.1], "kind": "behind_orrery"}, {"at": [0.04, 0.95], "kind": "behind_pillar"}],
  [{"at": [0.94, 0.3], "kind": "shelf"}, {"at": [0.5, 0.4], "kind": "orrery_base"}], [{"at": [0.5, 0.25], "kind": "missing_planet"}],
  ch(),
  [{"id": "great_orrery", "weight": 3}, {"id": "fallen_sphere", "weight": 1, "add": [{"id": "boulder", "at": [0.8, 0.5]}]}],
  "The orrery hall: a great orrery turning under the roof in a ring of glyphs, the heavens slowly moving; the floor round it is wide and open."))

B.append(bp("spire_ritual_circle", ["ritual_circle"], ["set_piece"], True, {"w": [20, 24], "d": [20, 24], "h": [10, 14]},
  [{"side": "s", "at": 0.5, "w": 3.0, "main": True}, N_DOOR],
  [{"id": "ritual_circle", "at": [0.5, 0.5]}, {"id": "glyph_ward", "at": [0.5, 0.5]},
   {"id": "pillar", "at": [0.12, 0.12]}, {"id": "pillar", "at": [0.88, 0.12]}, {"id": "pillar", "at": [0.12, 0.88]}, {"id": "pillar", "at": [0.88, 0.88]},
   {"id": "brazier", "at": [0.5, 0.15]}, {"id": "brazier", "at": [0.15, 0.5]}, {"id": "brazier", "at": [0.85, 0.5]},
   {"id": "lectern", "at": [0.5, 0.78]}, {"id": "mirror_stand", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "mirror_stand", "at": [1.0, 0.7], "facing": "w", "anchor": "wall:e"}],
  [{"at": [0.5, 0.15], "kind": "brazier", "h": 1.0}, {"at": [0.15, 0.5], "kind": "brazier", "h": 1.0}, {"at": [0.85, 0.5], "kind": "brazier", "h": 1.0},
   {"at": [0.5, 0.5], "kind": "circle_glow", "h": 0.0}],
  [AXIS, [[0.0, 0.5], [1.0, 0.5]]], [{"at": [0.12, 0.12], "kind": "high"}, {"at": [0.88, 0.88], "kind": "high"}],
  [[0.5, 0.85], [0.25, 0.3], [0.75, 0.3], [0.5, 0.4]], [{"at": [0.06, 0.06], "kind": "behind_pillar"}],
  [{"at": [0.5, 0.82], "kind": "grimoire"}], [{"at": [0.5, 0.5], "kind": "circle_flaw"}, {"at": [0.0, 0.3], "kind": "mirror"}],
  ch(occ=occ(cult={"add": [{"id": "idol", "at": "wall"}, {"id": "candles", "at": [0.4, 0.4]}, {"id": "candles", "at": [0.6, 0.6]}]})),
  [{"id": "great_circle", "weight": 3}, {"id": "broken_circle", "weight": 1, "add": [{"id": "rubble", "at": [0.3, 0.7]}, {"id": "lava_vent", "at": [0.65, 0.4]}], "remove": ["glyph_ward"]}],
  "The great circle: a ritual ring filling the floor between four pillars and three braziers, mirrors to turn what is called; the master's greatest working."))

B.append(bp("spire_sanctum", ["sanctum"], ["boss"], True, {"w": [22, 26], "d": [22, 26], "h": [9, 14]},
  [{"side": "s", "at": 0.5, "w": 3.0, "main": True}],
  [{"id": "ritual_circle", "at": [0.5, 0.5]}, {"id": "dais", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "throne", "at": [0.5, 0.0], "anchor": "wall:n"},
   {"id": "bookcase", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "bookcase", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"},
   {"id": "alembic_bench", "at": [0.0, 0.55], "facing": "e", "anchor": "wall:w"}, {"id": "star_telescope", "at": [1.0, 0.55], "facing": "w", "anchor": "wall:e"},
   {"id": "crystal_cluster", "at": [0.06, 0.92]}, {"id": "crystal_cluster", "at": [0.94, 0.92]}, {"id": "mirror_stand", "at": [0.25, 0.0], "anchor": "wall:n"},
   {"id": "mirror_stand", "at": [0.75, 0.0], "anchor": "wall:n"}],
  [{"at": [0.5, 0.5], "kind": "circle_glow", "h": 0.0}, {"at": [0.06, 0.92], "kind": "crystal", "h": 1.0}, {"at": [0.94, 0.92], "kind": "crystal", "h": 1.0}],
  [AXIS], [{"at": [0.06, 0.92], "kind": "low"}, {"at": [0.94, 0.92], "kind": "low"}],
  [[0.5, 0.2], [0.25, 0.5], [0.75, 0.5], [0.5, 0.75]], [{"at": [0.12, 0.06], "kind": "behind_mirror"}],
  [{"at": [0.5, 0.06], "kind": "throne"}, {"at": [0.06, 0.2], "kind": "spellbook"}], [{"at": [0.5, 0.0], "kind": "sigil"}],
  ch(occ=occ(constructs={"add": [{"id": "construct_frame", "at": [0.3, 0.12]}, {"id": "construct_frame", "at": [0.7, 0.12]}]})),
  [{"id": "circle_and_seat", "weight": 3}, {"id": "shattered", "weight": 1, "remove": ["mirror_stand"], "add": [{"id": "rubble", "at": "wall"}, {"id": "crystal_cluster", "at": [0.2, 0.3]}]}],
  "The sanctum across the top of the spire: the master's seat on a dais, his circle in the floor, his books and works round the walls; a wide floor to duel on."))

B.append(bp("spire_spiral", ["spiral_up", "spiral_down"], ["stair_up", "stair_down"], True, {"w": [12, 14], "d": [12, 14], "h": [5, 8]},
  [S_MAIN, E_DOOR],
  [{"id": "spiral_stair", "at": [0.0, 0.15], "anchor": "wall:w"}, {"id": "tapestry", "at": [0.6, 0.0], "anchor": "wall:n"},
   {"id": "lantern_post", "at": [0.4, 0.06]}, {"id": "bench", "at": [1.0, 0.8], "facing": "w", "anchor": "wall:e"}],
  [{"at": [0.4, 0.06], "kind": "lantern", "h": 2.0}], [AXIS, [[0.8, 0.8], [0.2, 0.2]]], [{"at": [0.15, 0.15], "kind": "high"}],
  [[0.5, 0.85], [0.55, 0.3], [0.2, 0.4]], [{"at": [0.3, 0.2], "kind": "behind_newel"}], [{"at": [0.95, 0.8], "kind": "under_bench"}],
  [{"at": [0.6, 0.0], "kind": "tapestry"}],
  ch(),
  [{"id": "corner_newel", "weight": 3}, {"id": "lit", "weight": 1, "add": [{"id": "lantern_post", "at": [0.88, 0.12]}]}],
  "A landing at the spiral stair: the newel in a corner winding up and down, a tapestry, a bench to catch your breath."))

doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": KIND,
  "programme": {"built_for": "a mage's tower, raised for study, experiment and power",
    "rooms": [
      {"purpose": "vestibule", "count": [1, 1], "zone": "entry", "roles": ["entrance"], "required": True},
      {"purpose": "guard_room", "count": [0, 2], "zone": "entry", "roles": ["room", "side"]},
      {"purpose": "stair_well", "count": [1, 3], "zone": "any", "roles": ["hall"], "required": True},
      {"purpose": "spiral_up", "count": [0, 1], "zone": "any", "roles": ["stair_up"]},
      {"purpose": "spiral_down", "count": [0, 1], "zone": "any", "roles": ["stair_down"]},
      {"purpose": "closet", "count": [0, 6], "zone": "any", "roles": ["side"]},
      {"purpose": "pantry", "count": [0, 2], "zone": "entry", "roles": ["side"]},
      {"purpose": "library", "count": [1, 2], "zone": "mid", "roles": ["room"], "required": True},
      {"purpose": "laboratory", "count": [1, 2], "zone": "mid", "roles": ["room"]},
      {"purpose": "specimen_room", "count": [0, 1], "zone": "mid", "roles": ["room"]},
      {"purpose": "apprentice_room", "count": [0, 1], "zone": "mid", "roles": ["key"]},
      {"purpose": "summoning_room", "count": [0, 1], "zone": "deep", "roles": ["room"]},
      {"purpose": "bedchamber", "count": [0, 1], "zone": "deep", "roles": ["room"]},
      {"purpose": "observatory", "count": [0, 1], "zone": "deep", "roles": ["room"]},
      {"purpose": "orrery", "count": [0, 2], "zone": "any", "roles": ["lever"]},
      {"purpose": "orrery_hall", "count": [0, 1], "zone": "deep", "roles": ["set_piece"]},
      {"purpose": "ritual_circle", "count": [0, 1], "zone": "deep", "roles": ["set_piece"]},
      {"purpose": "arcane_cache", "count": [0, 3], "zone": "deep", "roles": ["reward"]},
      {"purpose": "hidden_study", "count": [0, 3], "zone": "any", "roles": ["secret"]},
      {"purpose": "sanctum", "count": [1, 1], "zone": "deep", "roles": ["boss"], "required": True}],
    "near": [["guard_room", "vestibule"], ["pantry", "guard_room"], ["laboratory", "specimen_room"], ["apprentice_room", "laboratory"],
             ["hidden_study", "library"], ["observatory", "orrery"], ["orrery_hall", "observatory"], ["closet", "bedchamber"],
             ["bedchamber", "sanctum"], ["arcane_cache", "sanctum"], ["summoning_room", "ritual_circle"]],
    "far": [["library", "laboratory"], ["vestibule", "sanctum"], ["summoning_room", "bedchamber"], ["library", "summoning_room"],
            ["apprentice_room", "arcane_cache"]],
    "reuse": {"cult": {"summoning_room": "rite_room", "ritual_circle": "great_rite", "sanctum": "altar_of_the_rite", "library": "forbidden_stacks"},
              "constructs": {"laboratory": "assembly_room", "orrery": "wound_engine", "vestibule": "guardian_post", "specimen_room": "parts_store", "sanctum": "masters_guard"},
              "restless_dead": {"bedchamber": "masters_tomb", "apprentice_room": "haunted_dormitory", "library": "ghost_reading_room", "specimen_room": "risen_specimens"}}},
  "props": PROPS,
  "blueprints": B}
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(doc), sys.stdout, indent=1)
print()
