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
    return {"age": age or {"remove": ["candles"], "add": [{"id": "rubble", "at": "wall", "min_side": 11.0}, {"id": "web_mass", "at": "wall", "min_side": 10.5}]},
            "flood": flood or {"water": 0.15, "remove": ["candles", "brazier"]},
            "fire": fire or {"char": True, "remove": ["bookcase", "scroll_rack", "tapestry"]},
            "occupant": occ or dict(OCC)}


# A fight room keeps its middle clear (the generator's clear disc): what a change brings that blocks comes only once
# the room is wide enough for it along a wall (min_side); flat things come at every size.
CULT = {"add": [{"id": "ritual_circle", "at": [0.5, 0.5]}, {"id": "candles", "at": [0.5, 0.3]}, {"id": "idol", "at": "wall", "min_side": 10.5}]}
CONSTRUCTS = {"add": [{"id": "construct_frame", "at": "wall", "min_side": 11.0}, {"id": "plinth", "at": "wall", "min_side": 10.5}]}
DEAD = {"add": [{"id": "bone_pile", "at": "wall", "min_side": 11.0}, {"id": "bones_named", "at": [0.3, 0.2]}], "remove": ["candles", "brazier"]}
OCC = {"cult": CULT, "constructs": CONSTRUCTS, "restless_dead": DEAD}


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
       change, variants, doc, stretch=1.25):
    return {"id": id, "kinds": [KIND], "purposes": purposes, "roles": roles, "fight": fight,
            "size": size, "mirror": True, "turn": True, "stretch": stretch,
            "entrances": entrances, "props": props, "lights": lights, "sight": sight, "cover": cover,
            "patrol": patrol, "ambush": ambush, "loot": loot, "clue_spots": clue_spots,
            "change": change if fight or "boss" in roles else no_min_side(change),
            "variants": variants, "doc": doc}


S_MAIN = {"side": "s", "at": 0.5, "w": 2.6, "main": True}
N_DOOR = {"side": "n", "at": 0.5, "w": 2.2}
E_DOOR = {"side": "e", "at": 0.5, "w": 2.0}
W_DOOR = {"side": "w", "at": 0.5, "w": 2.0}
AXIS = [[0.5, 1.0], [0.5, 0.0]]

PROPS = {
    "orrery_machine": {"size": [2.6, 2.6, 3.0], "blocks": True, "cover": "high", "light": False, "climb": True,
                       "doc": "a brass orrery of rings and spheres on a geared drum; turning it works the spire's wards"},
    "star_telescope": {"size": [1.0, 2.4, 2.6], "blocks": True, "cover": "", "light": False, "climb": False,
                       "doc": "a long brass telescope on a geared mount, aimed through a slot in the dome"},
    "spiral_stair": {"size": [2.6, 2.6, 4.0], "blocks": True, "cover": "high", "light": False, "climb": False,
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
B.append(bp("spire_vestibule", ["vestibule"], ["entrance"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 2.6, "main": True}, N_DOOR, E_DOOR],
  [{"id": "armour_stand", "at": [0.3, 0.0], "anchor": "wall:n"}, {"id": "armour_stand", "at": [0.7, 0.0], "anchor": "wall:n"},
   {"id": "bench", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "mirror_stand", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w"},
   {"id": "lantern_post", "at": [0.08, 0.0], "anchor": "wall:n"}, {"id": "lantern_post", "at": [0.92, 0.0], "anchor": "wall:n"}, {"id": "glyph_ward", "at": [0.5, 0.55]},
   {"id": "tapestry", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}],
  [{"at": [0.08, 0.03], "kind": "lantern", "h": 2.0}, {"at": [0.92, 0.03], "kind": "lantern", "h": 2.0}, {"at": [0.5, 0.55], "kind": "ward_glow", "h": 0.0}],
  [AXIS], [{"at": [0.3, 0.04], "kind": "high"}, {"at": [0.7, 0.04], "kind": "high"}], [[0.5, 0.85], [0.5, 0.25], [0.8, 0.5]], [{"at": [0.15, 0.08], "kind": "behind_armour"}],
  [{"at": [0.07, 0.3], "kind": "under_bench"}], [{"at": [0.5, 0.55], "kind": "ward_glyphs"}, {"at": [0.0, 0.7], "kind": "mirror"}],
  ch(occ=occ(constructs={"add": wide(11.0, {"id": "construct_frame", "at": [0.17, 0.0], "anchor": "wall:n"}, {"id": "construct_frame", "at": [0.83, 0.0], "anchor": "wall:n"})})),
  [{"id": "two_guardians", "weight": 3}, {"id": "bare", "weight": 1, "remove": ["armour_stand", "tapestry"], "add": [{"id": "crate", "at": "wall", "min_side": 10.5}]}],
  "The tower door's vestibule: two suits of armour by the inner door, a bench and a mirror, a ward ring in the floor that knows who comes in."))

B.append(bp("spire_guard_room", ["guard_room"], ["room", "side"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, W_DOOR],
  [{"id": "table", "at": [0.17, 0.0], "anchor": "wall:n"}, {"id": "chair", "at": [0.17, 0.14]}, {"id": "weapon_rack", "at": [0.5, 0.0], "anchor": "wall:n"},
   {"id": "bunk", "at": [0.0, 0.85], "anchor": "wall:w"}, {"id": "brazier", "at": [0.85, 0.0], "anchor": "wall:n"}]
  + wide(10.5, {"id": "chest", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"}),
  [{"at": [0.85, 0.04], "kind": "brazier", "h": 1.0}], [AXIS], [{"at": [0.17, 0.05], "kind": "low"}],
  [[0.5, 0.85], [0.5, 0.3], [0.3, 0.6]], [{"at": [0.06, 0.6], "kind": "corner"}], [{"at": [0.2, 0.1], "kind": "chest"}],
  [{"at": [0.17, 0.05], "kind": "watch_log"}],
  ch(),
  [{"id": "plain", "weight": 3}, {"id": "two_bunks", "weight": 1, "add": wide(10.5, {"id": "bunk", "at": [1.0, 0.7], "anchor": "wall:e"})}],
  "The guard room at the tower's foot: a table and a watch log, a rack of weapons, a bunk for the night man."))

B.append(bp("spire_stair_well", ["stair_well"], ["hall"], True, {"w": [9, 14], "d": [9, 14], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 3.0, "main": True}, {"side": "e", "at": 0.7, "w": 2.2}, {"side": "w", "at": 0.7, "w": 2.2}],
  [{"id": "stair_flight", "at": [0.0, 0.25], "facing": "n", "anchor": "wall:w"},
   {"id": "lantern_post", "at": [0.1, 0.0], "anchor": "wall:n"}, {"id": "lantern_post", "at": [0.9, 0.0], "anchor": "wall:n"}, {"id": "tapestry", "at": [1.0, 0.85], "facing": "w", "anchor": "wall:e"}]
  + wide(10.5, {"id": "statue", "at": [0.0, 0.5], "anchor": "wall:w"})
  + wide(11.0, {"id": "walkway_rail", "at": [0.5, 0.1], "facing": "s", "repeat": {"along": "u", "n": [3, 3], "span": 0.6}}),
  [{"at": [0.1, 0.03], "kind": "lantern", "h": 2.0}, {"at": [0.9, 0.03], "kind": "lantern", "h": 2.0}, {"at": [0.5, 0.5], "kind": "well_glow_below", "h": 0.0}],
  [AXIS, [[0.5, 0.45], [0.5, 0.05]]], [{"at": [0.5, 0.1], "kind": "low"}],
  [[0.5, 0.85], [0.2, 0.6], [0.8, 0.6], [0.5, 0.25]], [{"at": [0.06, 0.6], "kind": "behind_statue"}],
  [{"at": [0.9, 0.9], "kind": "landing"}], [{"at": [0.5, 0.1], "kind": "rail_marks"}, {"at": [0.0, 0.5], "kind": "statue_plinth"}],
  ch(age={"remove": ["candles", "lantern_post"], "add": [{"id": "rubble", "at": "wall", "min_side": 11.0}, {"id": "web_mass", "at": "wall", "min_side": 10.5}]}),
  [{"id": "railed", "weight": 3}, {"id": "broken_rail", "weight": 1, "remove": ["walkway_rail"],
    "add": wide(11.0, {"id": "walkway_rail", "at": [0.66, 0.1], "facing": "s", "repeat": {"along": "u", "n": [2, 2], "span": 0.3}})}],
  "The stair well: the open well of the tower in the middle of the floor, the stair hugging the wall; where it is wide a rail along the far gallery, and you look down storeys.",
  stretch=1.15))

B.append(bp("spire_library", ["library"], ["room"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [S_MAIN, E_DOOR],
  [{"id": "bookcase", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "bookcase", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "bookcase", "at": [0.8, 0.0], "anchor": "wall:n"},
   {"id": "bookcase", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "bookcase", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
   {"id": "bookcase", "at": [0.0, 0.75], "facing": "e", "anchor": "wall:w"}, {"id": "bookcase", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"},
   {"id": "scroll_rack", "at": [1.0, 0.82], "facing": "w", "anchor": "wall:e"}, {"id": "ladder", "at": [0.35, 0.02]},
   {"id": "candles", "at": [0.5, 0.18]}]
  + wide(11.0, {"id": "lectern", "at": [0.5, 0.1]}),
  [{"at": [0.5, 0.18], "kind": "candles", "h": 1.2}, {"at": [0.5, 0.5], "kind": "floating_light", "h": 3.5}],
  [AXIS], [{"at": [0.5, 0.1], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.25, 0.6], [0.75, 0.6]], [{"at": [0.08, 0.08], "kind": "behind_bookcase"}],
  [{"at": [0.5, 0.15], "kind": "lectern_book"}, {"at": [0.06, 0.5], "kind": "shelf"}], [{"at": [0.06, 0.75], "kind": "misshelved_book"}, {"at": [0.5, 0.12], "kind": "open_book"}],
  ch(age={"remove": ["candles"], "add": [{"id": "rubble", "at": [0.12, 0.9], "min_side": 11.0}]},
     occ=occ(restless_dead={"add": [{"id": "bone_pile", "at": [0.12, 0.9], "min_side": 11.0}, {"id": "candles", "at": [0.3, 0.6]}], "remove": []},
             cult={"add": [{"id": "ritual_circle", "at": [0.5, 0.55]}, {"id": "idol", "at": [0.12, 0.9], "min_side": 10.5}]})),
  [{"id": "lined", "weight": 3}, {"id": "reading_table", "weight": 2, "add": wide(10.5, {"id": "table", "at": [0.75, 1.0], "facing": "n", "anchor": "wall:s"}), "remove": []},
   {"id": "toppled", "weight": 1, "add": wide(12.0, {"id": "collapsed_beam", "at": [0.3, 0.12]})}],
  "The library: books on every wall to the ceiling, a ladder, a lectern with the last book read still open; the floor kept for pacing."))

B.append(bp("spire_laboratory", ["laboratory"], ["room"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, W_DOOR],
  [{"id": "alembic_bench", "at": [0.18, 0.0], "anchor": "wall:n"}, {"id": "alembic_bench", "at": [0.82, 0.0], "anchor": "wall:n"},
   {"id": "jar_shelf", "at": [0.5, 0.0], "anchor": "wall:n"},
   {"id": "cauldron", "at": [0.0, 0.2], "anchor": "wall:w"}, {"id": "brazier", "at": [0.0, 0.32], "anchor": "wall:w"}, {"id": "shelf", "at": [0.0, 0.85], "facing": "e", "anchor": "wall:w"},
   {"id": "drain_grate", "at": [0.5, 0.45]}]
  + wide(10.5, {"id": "workbench", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"}),
  [{"at": [0.18, 0.04], "kind": "burners", "h": 1.2}, {"at": [0.82, 0.04], "kind": "burners", "h": 1.2}, {"at": [0.04, 0.32], "kind": "brazier", "h": 1.0}],
  [AXIS], [{"at": [0.05, 0.2], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.75, 0.5]], [{"at": [0.06, 0.06], "kind": "behind_cauldron"}],
  [{"at": [0.5, 0.06], "kind": "jars"}, {"at": [0.18, 0.08], "kind": "reagents"}], [{"at": [0.82, 0.04], "kind": "notes"}, {"at": [0.5, 0.45], "kind": "stain"}],
  ch(fire={"char": True, "remove": ["jar_shelf", "shelf"], "add": [{"id": "rubble", "at": "wall", "min_side": 11.0}]},
     occ=occ(constructs={"add": [{"id": "construct_frame", "at": "wall", "min_side": 11.0}, {"id": "construct_frame", "at": "wall", "min_side": 11.0},
                                 {"id": "anvil", "at": [0.25, 1.0], "anchor": "wall:s", "min_side": 10.5}]})),
  [{"id": "two_stills", "weight": 3}, {"id": "exploded", "weight": 1, "remove": ["alembic_bench"],
    "add": [{"id": "rubble", "at": [0.18, 0.0], "anchor": "wall:n", "min_side": 11.0}, {"id": "alembic_bench", "at": [0.82, 0.0], "anchor": "wall:n"}]}],
  "The laboratory: glass stills on the far wall, a cauldron over a brazier in one corner, jars of reagents between, a drain in the floor for the spills."))

B.append(bp("spire_observatory", ["observatory"], ["room"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [S_MAIN, E_DOOR],
  [{"id": "star_telescope", "at": [0.14, 0.0], "facing": "e", "anchor": "wall:n"}, {"id": "scroll_rack", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w"},
   {"id": "desk", "at": [0.8, 0.0], "anchor": "wall:n"}, {"id": "chair", "at": [0.8, 0.14]}, {"id": "candles", "at": [0.3, 0.12]}]
  + wide(11.0, {"id": "map_table", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}),
  [{"at": [0.14, 0.05], "kind": "starlight_slot", "h": 4.0}, {"at": [0.3, 0.12], "kind": "candles", "h": 1.0}],
  [AXIS, [[0.14, 0.2], [0.14, 0.0]]], [{"at": [0.14, 0.05], "kind": "low"}], [[0.5, 0.85], [0.5, 0.35], [0.8, 0.6]], [{"at": [0.94, 0.06], "kind": "behind_telescope"}],
  [{"at": [0.8, 0.08], "kind": "star_charts"}], [{"at": [0.06, 0.3], "kind": "chart"}, {"at": [0.14, 0.0], "kind": "dome_slot"}],
  ch(flood={"water": 0.1, "remove": ["candles", "scroll_rack"]}),
  [{"id": "plain", "weight": 3}, {"id": "two_scopes", "weight": 1, "add": wide(11.0, {"id": "star_telescope", "at": [0.5, 0.0], "facing": "e", "anchor": "wall:n"})},
   {"id": "astrolabe", "weight": 1, "add": wide(10.5, {"id": "plinth", "at": [1.0, 0.25], "anchor": "wall:e"})}],
  "The observatory high in the spire: a telescope through the dome's slot, star charts on the table, the master's desk of reckonings."))

B.append(bp("spire_summoning_room", ["summoning_room"], ["room"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [S_MAIN],
  [{"id": "ritual_circle", "at": [0.5, 0.45]}, {"id": "brazier", "at": [0.06, 0.0], "anchor": "wall:n"}, {"id": "brazier", "at": [0.94, 0.0], "anchor": "wall:n"},
   {"id": "chains", "at": [0.5, 0.05]}, {"id": "bookcase", "at": [1.0, 0.45], "facing": "w", "anchor": "wall:e"}]
  + wide(10.5, {"id": "brazier", "at": [0.06, 1.0], "anchor": "wall:s"}, {"id": "brazier", "at": [0.94, 1.0], "anchor": "wall:s"}, {"id": "lectern", "at": [0.3, 0.9]})
  + wide(12.0, {"id": "cage", "at": [0.0, 0.45], "anchor": "wall:w"}),
  [{"at": [0.06, 0.04], "kind": "brazier", "h": 1.0}, {"at": [0.94, 0.04], "kind": "brazier", "h": 1.0}, {"at": [0.5, 0.45], "kind": "circle_glow", "h": 0.0}],
  [AXIS], [{"at": [0.06, 0.45], "kind": "high"}], [[0.5, 0.75], [0.25, 0.45], [0.75, 0.45]], [{"at": [0.06, 0.25], "kind": "behind_cage"}],
  [{"at": [0.3, 0.86], "kind": "grimoire"}, {"at": [0.94, 0.45], "kind": "shelf"}], [{"at": [0.5, 0.45], "kind": "broken_circle"}, {"at": [0.3, 0.9], "kind": "grimoire"}],
  ch(occ=occ(cult={"add": [{"id": "idol", "at": "wall", "min_side": 10.5}, {"id": "candles", "at": [0.5, 0.25]}, {"id": "bone_pile", "at": "wall", "min_side": 11.0}]})),
  [{"id": "one_circle", "weight": 3}, {"id": "warded", "weight": 1, "add": [{"id": "glyph_ward", "at": [0.5, 0.45]}, {"id": "mirror_stand", "at": [0.5, 0.0], "anchor": "wall:n"}]}],
  "The summoning room: a circle in the floor between braziers, a cage for what came through where there is room, the grimoire on its lectern facing the circle."))

B.append(bp("spire_bedchamber", ["bedchamber"], ["room"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, W_DOOR],
  [{"id": "bed", "at": [0.0, 0.12], "anchor": "wall:w"}, {"id": "wizard_wardrobe", "at": [0.8, 0.0], "anchor": "wall:n"},
   {"id": "chest", "at": [0.3, 0.0], "anchor": "wall:n"}, {"id": "mirror_stand", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"},
   {"id": "tapestry", "at": [0.0, 0.65], "facing": "e", "anchor": "wall:w"}, {"id": "candles", "at": [0.55, 0.05]}]
  + wide(10.5, {"id": "desk", "at": [1.0, 0.65], "facing": "w", "anchor": "wall:e"}),
  [{"at": [0.55, 0.05], "kind": "candles", "h": 0.8}], [AXIS], [{"at": [0.06, 0.12], "kind": "low"}],
  [[0.5, 0.85], [0.5, 0.35], [0.25, 0.55]], [{"at": [0.94, 0.06], "kind": "behind_wardrobe"}],
  [{"at": [0.3, 0.06], "kind": "chest"}, {"at": [0.94, 0.65], "kind": "desk"}], [{"at": [0.94, 0.65], "kind": "letters"}, {"at": [0.0, 0.8], "kind": "mirror"}],
  ch(occ=occ(restless_dead={"add": [{"id": "bones_named", "at": [0.15, 0.12]}, {"id": "candles", "at": [0.3, 0.2]}], "remove": []})),
  [{"id": "plain", "weight": 3}, {"id": "canopied", "weight": 1, "add": [{"id": "tapestry", "at": [0.15, 0.0], "anchor": "wall:n"}]
                                                                + wide(10.5, {"id": "bath", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"})}],
  "The master's bedchamber: the bed in the far corner, a wardrobe of robes, a desk of letters, a mirror that should not be looked into."))

B.append(bp("spire_specimen_room", ["specimen_room"], ["room"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, E_DOOR],
  [{"id": "jar_shelf", "at": [0.0, 0.35], "facing": "e", "anchor": "wall:w"}, {"id": "jar_shelf", "at": [0.0, 0.65], "facing": "e", "anchor": "wall:w"},
   {"id": "lantern_post", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "chains", "at": [0.5, 0.25]}, {"id": "chains", "at": [0.3, 0.1]}]
  + wide(10.5, {"id": "cage", "at": [0.1, 0.0], "anchor": "wall:n"}, {"id": "cage", "at": [0.9, 0.0], "anchor": "wall:n"},
         {"id": "embalming_slab", "at": [1.0, 0.75], "anchor": "wall:e"}),
  [{"at": [0.5, 0.04], "kind": "lantern", "h": 2.0}], [AXIS], [{"at": [0.1, 0.08], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.35], [0.3, 0.6]], [{"at": [0.06, 0.2], "kind": "behind_cage"}], [{"at": [0.06, 0.5], "kind": "jar"}, {"at": [0.92, 0.75], "kind": "slab"}],
  [{"at": [0.06, 0.65], "kind": "labels"}],
  ch(occ=occ(constructs={"add": [{"id": "construct_frame", "at": "wall", "min_side": 11.0}]},
             restless_dead={"add": [{"id": "bone_pile", "at": "wall", "min_side": 11.0}, {"id": "bone_pile", "at": "wall", "min_side": 11.0}]})),
  [{"id": "caged", "weight": 3}, {"id": "broken_out", "weight": 1, "remove": ["cage"],
    "add": wide(10.5, {"id": "cage", "at": [0.1, 0.0], "anchor": "wall:n"}) + wide(11.0, {"id": "rubble", "at": [0.9, 0.0], "anchor": "wall:n"})}],
  "The specimen room: cages in the far corners, jars of things in fluid, a dissecting slab; one cage is bent open."))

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

B.append(bp("spire_apprentice_room", ["apprentice_room"], ["key"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, E_DOOR],
  [{"id": "cot", "at": [0.0, 0.14], "anchor": "wall:w"}, {"id": "cot", "at": [0.0, 0.86], "anchor": "wall:w"},
   {"id": "desk", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "desk", "at": [0.8, 0.0], "anchor": "wall:n"}, {"id": "bookcase", "at": [0.5, 0.0], "anchor": "wall:n"},
   {"id": "chest", "at": [0.335, 0.0], "anchor": "wall:n"}, {"id": "candles", "at": [0.55, 0.08]}]
  + wide(10.5, {"id": "target_butt", "at": [1.0, 0.8], "facing": "w", "anchor": "wall:e"})
  + wide(11.0, {"id": "bookcase", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}),
  [{"at": [0.55, 0.08], "kind": "candles", "h": 0.9}], [AXIS], [{"at": [0.335, 0.04], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.7, 0.55]], [{"at": [0.94, 0.06], "kind": "corner"}],
  [{"at": [0.335, 0.08], "kind": "key_chest"}, {"at": [0.2, 0.08], "kind": "desk"}], [{"at": [0.8, 0.04], "kind": "lesson_notes"}, {"at": [0.94, 0.8], "kind": "scorched_target"}],
  ch(),
  [{"id": "two_apprentices", "weight": 3}, {"id": "three", "weight": 1, "add": wide(11.0, {"id": "cot", "at": [0.0, 0.5], "anchor": "wall:w"})}],
  "The apprentices' room: cots, two desks of lesson notes, a scorched practice target; the eldest kept the key to the upper stair."))

B.append(bp("spire_orrery", ["orrery"], ["lever"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [S_MAIN, W_DOOR],
  [{"id": "lever", "at": [0.2, 0.05]}, {"id": "lever", "at": [0.8, 0.05]}, {"id": "desk", "at": [1.0, 0.75], "facing": "w", "anchor": "wall:e"},
   {"id": "chains", "at": [0.3, 0.2]}, {"id": "carved_relief", "at": [0.5, 0.0], "anchor": "wall:n"}]
  + wide(11.0, {"id": "orrery_machine", "at": [0.12, 0.0], "anchor": "wall:n"}, {"id": "winding_drum", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"}),
  [{"at": [0.12, 0.15], "kind": "orrery_lamps", "h": 3.0}], [AXIS], [{"at": [0.12, 0.12], "kind": "high"}],
  [[0.5, 0.85], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.94, 0.06], "kind": "behind_drum"}], [{"at": [0.92, 0.75], "kind": "desk"}],
  [{"at": [0.5, 0.0], "kind": "star_positions"}, {"at": [0.92, 0.75], "kind": "settings_note"}],
  ch(occ=occ(constructs={"add": [{"id": "construct_frame", "at": "wall", "min_side": 11.0}, {"id": "glyph_ward", "at": [0.5, 0.6]}]})),
  [{"id": "brass", "weight": 3}, {"id": "jammed", "weight": 1, "add": wide(12.0, {"id": "collapsed_beam", "at": [0.12, 0.6], "facing": "e"})}],
  "The orrery room: the star positions cut on the far wall and the levers that set them; where the room is wide a brass orrery geared to the spire's wards in the corner. Set the planets right and a seal opens."))

B.append(bp("spire_orrery_hall", ["orrery_hall"], ["set_piece"], True, {"w": [9, 14], "d": [9, 14], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 3.0, "main": True}, N_DOOR, E_DOOR],
  [{"id": "glyph_ward", "at": [0.5, 0.5]}, {"id": "bookcase", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"},
   {"id": "lever", "at": [0.5, 0.36]}, {"id": "lantern_post", "at": [0.0, 0.3], "anchor": "wall:w"}, {"id": "lantern_post", "at": [0.0, 0.7], "anchor": "wall:w"}]
  + wide(10.5, {"id": "star_telescope", "at": [0.75, 0.0], "facing": "e", "anchor": "wall:n"})
  + wide(11.0, {"id": "orrery_machine", "at": [0.12, 0.0], "anchor": "wall:n"})
  + wide(12.0, {"id": "pillar", "at": [0.965, 0.035]}, {"id": "pillar", "at": [0.035, 0.965]}, {"id": "pillar", "at": [0.965, 0.965]}),
  [{"at": [0.12, 0.1], "kind": "orrery_lamps", "h": 4.0}, {"at": [0.04, 0.3], "kind": "lantern", "h": 2.0}, {"at": [0.04, 0.7], "kind": "lantern", "h": 2.0}],
  [AXIS, [[0.0, 0.6], [1.0, 0.6]]], [{"at": [0.12, 0.1], "kind": "high"}, {"at": [0.035, 0.965], "kind": "high"}],
  [[0.5, 0.85], [0.2, 0.25], [0.8, 0.25], [0.5, 0.55]], [{"at": [0.25, 0.08], "kind": "behind_orrery"}, {"at": [0.06, 0.92], "kind": "behind_pillar"}],
  [{"at": [0.94, 0.2], "kind": "shelf"}, {"at": [0.12, 0.25], "kind": "orrery_base"}], [{"at": [0.5, 0.5], "kind": "missing_planet"}],
  ch(),
  [{"id": "great_orrery", "weight": 3}, {"id": "fallen_sphere", "weight": 1, "add": wide(12.0, {"id": "boulder", "at": [0.83, 0.83]})}],
  "The orrery hall: a ring of glyphs in the floor under the turning heavens, the great orrery in its corner and the telescope along the far wall as the hall grows; the floor is wide and open."))

B.append(bp("spire_ritual_circle", ["ritual_circle"], ["set_piece"], True, {"w": [9, 14], "d": [9, 14], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 3.0, "main": True}, N_DOOR],
  [{"id": "ritual_circle", "at": [0.5, 0.5]}, {"id": "glyph_ward", "at": [0.5, 0.5]},
   {"id": "brazier", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "brazier", "at": [0.8, 0.0], "anchor": "wall:n"},
   {"id": "mirror_stand", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "mirror_stand", "at": [1.0, 0.7], "facing": "w", "anchor": "wall:e"}]
  + wide(10.5, {"id": "brazier", "at": [0.0, 0.5], "anchor": "wall:w"}, {"id": "lectern", "at": [0.3, 0.9]})
  + wide(12.0, {"id": "pillar", "at": [0.12, 0.12]}, {"id": "pillar", "at": [0.88, 0.12]}, {"id": "pillar", "at": [0.12, 0.88]}, {"id": "pillar", "at": [0.88, 0.88]}),
  [{"at": [0.2, 0.04], "kind": "brazier", "h": 1.0}, {"at": [0.8, 0.04], "kind": "brazier", "h": 1.0}, {"at": [0.04, 0.5], "kind": "brazier", "h": 1.0},
   {"at": [0.5, 0.5], "kind": "circle_glow", "h": 0.0}],
  [AXIS, [[0.0, 0.5], [1.0, 0.5]]], [{"at": [0.12, 0.12], "kind": "high"}, {"at": [0.88, 0.88], "kind": "high"}],
  [[0.5, 0.85], [0.25, 0.3], [0.75, 0.3], [0.5, 0.4]], [{"at": [0.06, 0.06], "kind": "behind_pillar"}],
  [{"at": [0.3, 0.86], "kind": "grimoire"}], [{"at": [0.5, 0.5], "kind": "circle_flaw"}, {"at": [0.0, 0.3], "kind": "mirror"}],
  ch(occ=occ(cult={"add": [{"id": "idol", "at": "wall", "min_side": 10.5}, {"id": "candles", "at": [0.4, 0.4]}, {"id": "candles", "at": [0.6, 0.6]}]})),
  [{"id": "great_circle", "weight": 3}, {"id": "broken_circle", "weight": 1, "remove": ["glyph_ward"],
    "add": wide(12.0, {"id": "rubble", "at": [0.7, 0.9]}) + wide(13.0, {"id": "lava_vent", "at": [0.7, 0.12]})}],
  "The great circle: a ritual ring filling the floor between braziers, mirrors to turn what is called, pillars round it where the hall is wide; the master's greatest working."))

B.append(bp("spire_sanctum", ["sanctum"], ["boss"], True, {"w": [13, 16], "d": [13, 17], "h": [5.5, 6]},
  [{"side": "s", "at": 0.5, "w": 3.0, "main": True}],
  [{"id": "ritual_circle", "at": [0.5, 0.5]}, {"id": "dais", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "chair", "at": [0.5, 0.04]},
   {"id": "bookcase", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "bookcase", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"},
   {"id": "mirror_stand", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "mirror_stand", "at": [0.75, 0.0], "anchor": "wall:n"}]
  + wide(14.0, {"id": "alembic_bench", "at": [0.0, 0.55], "facing": "e", "anchor": "wall:w"}, {"id": "star_telescope", "at": [1.0, 0.55], "anchor": "wall:e"},
         )
  + wide(14.5, {"id": "crystal_cluster", "at": [0.06, 1.0], "anchor": "wall:s"}, {"id": "crystal_cluster", "at": [0.94, 1.0], "anchor": "wall:s"},
         {"id": "throne", "at": [0.5, 0.0], "anchor": "wall:n"}),
  [{"at": [0.5, 0.5], "kind": "circle_glow", "h": 0.0}, {"at": [0.06, 0.94], "kind": "crystal", "h": 1.0}, {"at": [0.94, 0.94], "kind": "crystal", "h": 1.0}],
  [AXIS], [{"at": [0.25, 0.03], "kind": "low"}, {"at": [0.75, 0.03], "kind": "low"}],
  [[0.5, 0.2], [0.25, 0.5], [0.75, 0.5], [0.5, 0.75]], [{"at": [0.12, 0.06], "kind": "behind_mirror"}],
  [{"at": [0.5, 0.06], "kind": "throne"}, {"at": [0.06, 0.2], "kind": "spellbook"}], [{"at": [0.5, 0.0], "kind": "sigil"}],
  ch(age={"remove": ["candles"], "add": [{"id": "web_mass", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}, {"id": "rubble", "at": [0.15, 0.0], "anchor": "wall:n", "min_side": 14.5}]},
     occ=occ(constructs={"add": wide(14.0, {"id": "construct_frame", "at": [0.12, 0.0], "anchor": "wall:n"}, {"id": "construct_frame", "at": [0.88, 0.0], "anchor": "wall:n"})},
             cult={"add": [{"id": "candles", "at": [0.5, 0.3]}, {"id": "idol", "at": [0.12, 0.0], "anchor": "wall:n"}]},
             restless_dead={"add": [{"id": "bones_named", "at": [0.3, 0.2]}, {"id": "bone_pile", "at": [0.88, 0.0], "anchor": "wall:n", "min_side": 14.0}], "remove": ["candles", "brazier"]})),
  [{"id": "circle_and_seat", "weight": 3}, {"id": "shattered", "weight": 1, "remove": ["mirror_stand"],
    "add": wide(14.0, {"id": "crystal_cluster", "at": [0.4, 0.0], "anchor": "wall:n"}) + wide(15.0, {"id": "rubble", "at": [0.62, 0.0], "anchor": "wall:n"})}],
  "The sanctum across the top of the spire: the master's seat on a dais, his circle in the floor, his books and works round the walls; a wide floor to duel on."))

B.append(bp("spire_spiral", ["spiral_up", "spiral_down"], ["stair_up", "stair_down"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [S_MAIN, E_DOOR],
  [{"id": "trapdoor", "at": [0.12, 0.12]}, {"id": "ladder", "at": [0.12, 0.0], "anchor": "wall:n"}, {"id": "tapestry", "at": [0.6, 0.0], "anchor": "wall:n"},
   {"id": "lantern_post", "at": [0.4, 0.0], "anchor": "wall:n"}, {"id": "bench", "at": [1.0, 0.8], "facing": "w", "anchor": "wall:e"}]
  + wide(11.0, {"id": "spiral_stair", "at": [0.12, 0.0], "anchor": "wall:n"}),
  [{"at": [0.4, 0.03], "kind": "lantern", "h": 2.0}], [AXIS, [[0.8, 0.8], [0.2, 0.2]]], [{"at": [0.12, 0.12], "kind": "high"}],
  [[0.5, 0.85], [0.55, 0.3], [0.2, 0.4]], [{"at": [0.3, 0.2], "kind": "behind_newel"}], [{"at": [0.95, 0.8], "kind": "under_bench"}],
  [{"at": [0.6, 0.0], "kind": "tapestry"}],
  ch(),
  [{"id": "corner_newel", "weight": 3}, {"id": "lit", "weight": 1, "add": [{"id": "lantern_post", "at": [0.88, 0.0], "anchor": "wall:n"}]}],
  "A landing at the stair: a hatch and ladder in a corner, the stone newel winding up and down there where the tower is wide, a tapestry, a bench to catch your breath."))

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
