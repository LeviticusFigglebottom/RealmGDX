"""Authoring source of data/themes/fantasy/dungeons/blueprints/delve_hold.json (run: python3 -I -B this.py > out).

A delve hold is a dwarven-style mountain hall: built big and square by a clan for living and working under the
rock. Halls are high and pillared, workshops sit together behind the great hall, the gate is a killing ground,
the cells and the vault are deep. Later goblins camp in the halls, the dead keep their posts, beasts den in the
warm rooms and the clan's constructs still walk their rounds.
"""
import json, sys

KIND = "delve_hold"


def ch(age=None, flood=None, fire=None, occ=None):
    return {"age": age or {"remove": ["banner"], "add": [{"id": "rubble", "at": "wall", "min_side": 11.0}]},
            "flood": flood or {"water": 0.2, "remove": ["brazier"]},
            "fire": fire or {"char": True, "remove": ["banner", "tapestry"]},
            "occupant": occ or dict(OCC)}


# A fight room keeps its middle clear (the generator's clear disc): what a change brings that blocks comes only once
# the room is wide enough for it along a wall (min_side); flat things come at every size.
GOBLINS = {"add": [{"id": "sack_pile", "at": "wall", "min_side": 10.5}, {"id": "bedroll", "at": [0.3, 0.35]}, {"id": "bedroll", "at": [0.7, 0.35]}],
           "remove": ["banner"]}
DEAD = {"add": [{"id": "bone_pile", "at": "wall", "min_side": 11.0}, {"id": "bones_named", "at": [0.3, 0.2]}], "remove": ["brazier", "hearth_fire"]}
BEASTS = {"add": [{"id": "bone_midden", "at": "wall", "min_side": 12.0}], "remove": ["banner", "tapestry"]}
CONSTRUCTS = {"add": [{"id": "plinth", "at": "wall", "min_side": 10.5}, {"id": "rune_ward", "at": [0.5, 0.5]}]}
OCC = {"goblins": GOBLINS, "restless_dead": DEAD, "beasts": BEASTS, "constructs": CONSTRUCTS}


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
    "rune_ward": {"size": [3.0, 3.0, 0.0], "blocks": False, "cover": "", "light": True, "climb": False,
                  "doc": "a ring of runes cut in the floor that glows when a construct wakes"},
    "rune_door": {"size": [2.4, 0.4, 3.0], "blocks": True, "cover": "", "light": False, "climb": False,
                  "doc": "a sealed stone door carved with clan runes, set against a wall"},
    "furnace": {"size": [3.0, 2.4, 3.0], "blocks": True, "cover": "high", "light": True, "climb": False,
                "doc": "a smelting furnace with a hood and a tapping spout"},
    "ore_chute": {"size": [1.6, 1.0, 2.6], "blocks": True, "cover": "", "light": False, "climb": False,
                  "doc": "a timber chute that drops ore from the workings above"},
    "hearth_fire": {"size": [0.6, 0.6, 0.2], "blocks": False, "cover": "", "light": True, "climb": False,
                    "doc": "the embers in a hearth or forge mouth"},
}

B = []
B.append(bp("hold_gatehall", ["gatehall"], ["entrance"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, N_DOOR],
  [{"id": "weapon_rack", "at": [0.0, 0.35], "facing": "e", "anchor": "wall:w"}, {"id": "weapon_rack", "at": [1.0, 0.35], "facing": "w", "anchor": "wall:e"},
   {"id": "banner", "at": [0.0, 0.65], "facing": "e", "anchor": "wall:w"}, {"id": "banner", "at": [1.0, 0.65], "facing": "w", "anchor": "wall:e"},
   {"id": "murder_hole", "at": [0.5, 0.75]}, {"id": "murder_hole", "at": [0.5, 0.55]},
   {"id": "brazier", "at": [0.08, 0.0], "anchor": "wall:n"}, {"id": "brazier", "at": [0.92, 0.0], "anchor": "wall:n"}]
  + wide(10.5, {"id": "statue", "at": [0.25, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "statue", "at": [0.75, 0.0], "facing": "s", "anchor": "wall:n"}),
  [{"at": [0.08, 0.04], "kind": "brazier", "h": 1.0}, {"at": [0.92, 0.04], "kind": "brazier", "h": 1.0}],
  [AXIS, [[0.05, 0.5], [0.95, 0.5]]], [{"at": [0.25, 0.05], "kind": "high"}, {"at": [0.75, 0.05], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.25], [0.2, 0.5], [0.8, 0.5]], [{"at": [0.15, 0.08], "kind": "behind_statue"}, {"at": [0.5, 0.65], "kind": "murder_hole"}],
  [{"at": [0.05, 0.35], "kind": "weapon_rack"}], [{"at": [0.5, 0.0], "kind": "clan_runes"}],
  ch(age={"remove": ["banner", "brazier"], "add": [{"id": "rubble", "at": "wall", "min_side": 11.0}]},
     occ=occ(goblins={"add": [{"id": "palisade", "at": [0.18, 0.88], "min_side": 11.0}, {"id": "campfire", "at": [0.88, 0.12], "min_side": 11.0},
                              {"id": "sack_pile", "at": "wall", "min_side": 10.5}], "remove": ["banner"]})),
  [{"id": "plain", "weight": 3},
   {"id": "pillared", "weight": 2, "add": wide(11.0, {"id": "pillar", "at": [0.0, 0.62], "anchor": "wall:w"}, {"id": "pillar", "at": [1.0, 0.62], "anchor": "wall:e"})},
   {"id": "killing_floor", "weight": 1, "add": [{"id": "murder_hole", "at": [0.3, 0.65]}, {"id": "murder_hole", "at": [0.7, 0.65]}, {"id": "lever", "at": [0.9, 0.08]}]}],
  "The hold gate: a high hall behind the doors, holes in the vault over the floor, the clan's founders in stone at the far end."))

B.append(bp("hold_great_hall", ["great_hall", "feast_hall"], ["hall", "room"], True, {"w": [9, 14], "d": [9, 14], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, {"side": "n", "at": 0.5, "w": 3.0}, {"side": "e", "at": 0.3, "w": 3.0}, {"side": "w", "at": 0.3, "w": 3.0},
   {"side": "e", "at": 0.75, "w": 2.2, "optional": True}, {"side": "w", "at": 0.75, "w": 2.2, "optional": True}],
  [{"id": "hearth", "at": [0.14, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "hearth_fire", "at": [0.14, 0.05]},
   {"id": "banner", "at": [0.7, 0.0], "facing": "s", "anchor": "wall:n"}]
  + wide(11.0, {"id": "table", "at": [0.0, 0.54], "facing": "e", "anchor": "wall:w"}, {"id": "table", "at": [1.0, 0.54], "facing": "w", "anchor": "wall:e"})
  + wide(12.0, *[{"id": "pillar", "at": [u, v]} for v in (0.15, 0.38, 0.62, 0.85) for u in (0.12, 0.88)]),
  [{"at": [0.14, 0.05], "kind": "hearth", "h": 1.0}, {"at": [0.5, 0.5], "kind": "hanging_lamps", "h": 4.0}],
  [AXIS, [[0.0, 0.3], [1.0, 0.3]]], [{"at": [0.12, 0.38], "kind": "high"}, {"at": [0.88, 0.62], "kind": "high"}, {"at": [0.96, 0.54], "kind": "low"}],
  [[0.5, 0.9], [0.5, 0.1], [0.2, 0.5], [0.8, 0.5]], [{"at": [0.07, 0.62], "kind": "behind_pillar"}, {"at": [0.93, 0.15], "kind": "behind_pillar"}],
  [{"at": [0.06, 0.45], "kind": "table"}, {"at": [0.5, 0.04], "kind": "high_seat"}], [{"at": [0.14, 0.0], "kind": "hearth_carving"}, {"at": [0.0, 0.85], "kind": "wall"}],
  ch(occ=occ(goblins={"add": [{"id": "campfire", "at": [0.06, 0.94], "min_side": 12.0}, {"id": "loot_pile", "at": "wall", "min_side": 11.0}, {"id": "bedroll", "at": [0.35, 0.6]}], "remove": ["banner"]},
             beasts={"add": [{"id": "bones_named", "at": [0.4, 0.2]}], "remove": ["banner", "tapestry"]})),
  [{"id": "two_rows", "weight": 3},
   {"id": "fallen_pillar", "weight": 1, "remove": ["pillar"],
    "add": wide(12.0, *[{"id": "pillar", "at": [u, v]} for v in (0.15, 0.38, 0.62, 0.85) for u in (0.12, 0.88) if (u, v) != (0.12, 0.38)])
           + wide(13.0, {"id": "collapsed_beam", "at": [0.12, 0.38], "facing": "e"})},
   {"id": "statued", "weight": 2, "add": wide(11.0, {"id": "statue", "at": [0.7, 0.0], "anchor": "wall:n"}, {"id": "statue", "at": [0.86, 0.0], "anchor": "wall:n"})}],
  "The great hall: the hearth at the far end, tables down the aisles and two rows of pillars up into the dark where it is wide; the nave between them is open.",
  stretch=1.2))

B.append(bp("hold_forge", ["forge", "smithy"], ["room"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [S_MAIN, E_DOOR],
  [{"id": "bellows", "at": [0.26, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "anvil", "at": [0.7, 0.0], "anchor": "wall:n"},
   {"id": "workbench", "at": [0.86, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "quench_trough", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "tool_rack", "at": [0.0, 0.65], "facing": "e", "anchor": "wall:w"}]
  + wide(10.5, {"id": "forge", "at": [0.1, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "hearth_fire", "at": [0.1, 0.05]},
         {"id": "weapon_rack", "at": [1.0, 0.85], "facing": "w", "anchor": "wall:e"}),
  [{"at": [0.1, 0.05], "kind": "forge_glow", "h": 1.0}], [AXIS], [{"at": [0.7, 0.03], "kind": "low"}],
  [[0.5, 0.85], [0.55, 0.35], [0.25, 0.55]], [{"at": [0.95, 0.1], "kind": "corner"}],
  [{"at": [0.06, 0.65], "kind": "tool_rack"}, {"at": [0.86, 0.08], "kind": "workbench"}], [{"at": [0.1, 0.0], "kind": "makers_mark"}],
  ch(flood={"water": 0.2, "remove": ["hearth_fire"]}),
  [{"id": "one_forge", "weight": 3}, {"id": "two_anvils", "weight": 2, "add": [{"id": "anvil", "at": [0.55, 0.0], "anchor": "wall:n"}]},
   {"id": "racked", "weight": 1, "add": [{"id": "armour_stand", "at": [0.06, 0.85]}] + wide(10.5, {"id": "weapon_rack", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"})}],
  "A clan smithy: the bellows and the anvil on the back wall, the forge in the corner where there is room, the trough and the racks round the sides."))

B.append(bp("hold_great_forge", ["great_forge"], ["set_piece"], True, {"w": [9, 14], "d": [9, 14], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, {"side": "n", "at": 0.9, "w": 3.0}, {"side": "e", "at": 0.6, "w": 3.0}],
  [{"id": "anvil", "at": [0.31, 0.0], "anchor": "wall:n"}, {"id": "anvil", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
   {"id": "chains", "at": [0.5, 0.3]}, {"id": "chains", "at": [0.6, 0.45]}, {"id": "rails", "at": [0.88, 0.6]}]
  + wide(10.5, {"id": "winch", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}, {"id": "quench_trough", "at": [1.0, 0.87], "facing": "w", "anchor": "wall:e"}, {"id": "forge", "at": [0.1, 1.0], "facing": "n", "anchor": "wall:s"},
         {"id": "hearth_fire", "at": [0.1, 0.92]})
  + wide(12.0, {"id": "furnace", "at": [0.125, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "hearth_fire", "at": [0.125, 0.1]})
  + wide(13.0, {"id": "furnace", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "hearth_fire", "at": [0.5, 0.1]})
  + wide(14.0, {"id": "cart", "at": [0.85, 0.85], "facing": "n"}),
  [{"at": [0.125, 0.1], "kind": "furnace_glow", "h": 2.0}, {"at": [0.5, 0.1], "kind": "furnace_glow", "h": 2.0}, {"at": [0.1, 0.92], "kind": "forge_glow", "h": 1.0}],
  [AXIS, [[0.0, 0.6], [1.0, 0.6]]], [{"at": [0.31, 0.03], "kind": "low"}, {"at": [0.03, 0.5], "kind": "low"}],
  [[0.45, 0.85], [0.45, 0.3], [0.3, 0.55], [0.6, 0.6]], [{"at": [0.95, 0.05], "kind": "behind_furnace"}, {"at": [0.3, 0.08], "kind": "between_furnaces"}],
  [{"at": [0.06, 0.5], "kind": "masterwork"}, {"at": [0.94, 0.5], "kind": "ingots"}], [{"at": [0.5, 0.0], "kind": "furnace_runes"}, {"at": [1.0, 0.5], "kind": "wall"}],
  ch(flood={"water": 0.15, "remove": ["hearth_fire"]}, occ=occ(goblins=dict(GOBLINS, add=[{"id": "sack_pile", "at": [0.0, 0.75], "facing": "e", "anchor": "wall:w", "min_side": 10.5},
                                                                                  {"id": "bedroll", "at": [0.3, 0.35]}, {"id": "bedroll", "at": [0.7, 0.35]}]),
     restless_dead={"add": [{"id": "bone_pile", "at": "wall", "min_side": 11.0}]},
     constructs={"add": [{"id": "rune_ward", "at": [0.45, 0.6]}, {"id": "plinth", "at": [0.0, 0.25], "anchor": "wall:w", "min_side": 10.5},
                         {"id": "plinth", "at": [0.0, 0.75], "anchor": "wall:w", "min_side": 10.5}]})),
  [{"id": "two_furnaces", "weight": 3}, {"id": "cold", "weight": 1, "remove": ["hearth_fire"], "add": [{"id": "rubble", "at": [0.0, 0.4], "anchor": "wall:w", "min_side": 12.0}]},
   {"id": "crane", "weight": 2, "add": [{"id": "winding_drum", "at": [0.695, 0.0], "facing": "e", "anchor": "wall:n", "min_side": 13.0}]}],
  "The great forge: anvils and a trough round a rail to the stores; forges, then twin furnaces up the back wall and a crane over the floor as the hall grows."))

B.append(bp("hold_smelter", ["smelter"], ["room"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [S_MAIN, {"side": "n", "at": 0.6, "w": 3.0}, W_DOOR],
  [{"id": "ore_chute", "at": [1.0, 0.18], "facing": "w", "anchor": "wall:e"}, {"id": "rails", "at": [0.75, 0.5]}]
  + wide(11.5, {"id": "ore_pile", "at": [1.0, 0.45], "facing": "w", "anchor": "wall:e"})
  + wide(12.0, {"id": "furnace", "at": [0.125, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "hearth_fire", "at": [0.125, 0.15]},
         {"id": "cart", "at": [0.82, 0.18], "facing": "n"}),
  [{"at": [0.125, 0.15], "kind": "furnace_glow", "h": 1.5}], [AXIS], [{"at": [0.82, 0.18], "kind": "low"}, {"at": [0.95, 0.18], "kind": "low"}],
  [[0.5, 0.85], [0.4, 0.35], [0.6, 0.35]], [{"at": [0.06, 0.06], "kind": "behind_furnace"}],
  [{"at": [0.9, 0.3], "kind": "ore"}], [{"at": [0.0, 0.25], "kind": "tally"}],
  ch(flood={"water": 0.2, "remove": ["hearth_fire"]}),
  [{"id": "plain", "weight": 3}, {"id": "tallied", "weight": 1, "add": [{"id": "tally_board", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}]}],
  "The smelter: ore comes down the chute, the rail runs past, the furnace and the carts where the room is big enough."))

B.append(bp("hold_brewhall", ["brewhall"], ["room"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, E_DOOR],
  [{"id": "barrel_rack", "at": [0.18, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "cauldron", "at": [0.8, 0.0], "anchor": "wall:n"},
   {"id": "hearth_fire", "at": [0.8, 0.04]}, {"id": "barrel", "at": [0.95, 0.0], "anchor": "wall:n"},
   {"id": "bench", "at": [0.5, 1.0], "facing": "n", "anchor": "wall:s", "blocks": False}]
  + wide(11.0, {"id": "barrel_rack", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "barrel_rack", "at": [0.0, 0.65], "facing": "e", "anchor": "wall:w"},
         {"id": "cauldron", "at": [0.62, 0.0], "anchor": "wall:n"}),
  [{"at": [0.8, 0.05], "kind": "brew_fire", "h": 0.8}, {"at": [0.0, 0.85], "kind": "sconce", "h": 2.2}],
  [AXIS], [{"at": [0.95, 0.04], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.3, 0.6]], [{"at": [0.06, 0.85], "kind": "behind_barrels"}],
  [{"at": [0.18, 0.08], "kind": "cask"}], [{"at": [0.18, 0.0], "kind": "cask_marks"}],
  ch(occ=occ(goblins={"add": [{"id": "barrel", "at": "wall", "min_side": 10.5}, {"id": "bedroll", "at": [0.4, 0.5]}, {"id": "campfire", "at": [0.85, 0.88], "min_side": 11.0}]})),
  [{"id": "plain", "weight": 3}, {"id": "tapped", "weight": 2, "remove": ["barrel"],
    "add": wide(11.0, {"id": "barrel_rack", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}, {"id": "barrel_rack", "at": [1.0, 0.8], "facing": "w", "anchor": "wall:e"})}],
  "The brewhall: a rack of casks on the back wall and more down one wall where it is long, the mash coppers beside them."))

B.append(bp("hold_kitchen", ["kitchen"], ["room", "side"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, W_DOOR],
  [{"id": "hearth", "at": [0.86, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "hearth_fire", "at": [0.86, 0.04]},
   {"id": "butcher_block", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}, {"id": "meat_hooks", "at": [1.0, 0.7], "facing": "w", "anchor": "wall:e"}]
  + wide(10.5, {"id": "shelf", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "barrel", "at": [0.35, 0.0], "anchor": "wall:n"},
         {"id": "table", "at": [1.0, 0.85], "facing": "w", "anchor": "wall:e"})
  + wide(11.0, {"id": "oven", "at": [0.12, 0.0], "facing": "s", "anchor": "wall:n"}),
  [{"at": [0.86, 0.04], "kind": "hearth", "h": 0.8}], [AXIS], [{"at": [0.92, 0.2], "kind": "low"}],
  [[0.5, 0.8], [0.45, 0.3], [0.25, 0.6]], [{"at": [0.94, 0.06], "kind": "corner"}],
  [{"at": [0.06, 0.25], "kind": "shelf"}], [{"at": [0.0, 0.6], "kind": "wall"}],
  ch(occ=occ(goblins={"add": [{"id": "cauldron", "at": [0.5, 0.0], "anchor": "wall:n", "min_side": 10.5}, {"id": "sack_pile", "at": "wall", "min_side": 10.5}]})),
  [{"id": "plain", "weight": 3}, {"id": "two_tables", "weight": 1, "add": wide(10.5, {"id": "table", "at": [0.0, 0.85], "facing": "e", "anchor": "wall:w"})}],
  "The hold kitchen: the hearth on the back wall, an oven beside it where there is room, the butcher's block and hooks on one side, shelves on the other."))

B.append(bp("hold_barracks", ["barracks"], ["room", "side"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, N_DOOR],
  [{"id": "bunk", "at": [0.0, 0.15], "anchor": "wall:w"}, {"id": "bunk", "at": [0.0, 0.85], "anchor": "wall:w"},
   {"id": "weapon_rack", "at": [0.22, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "torch_sconce", "at": [0.75, 0.0], "anchor": "wall:n"}]
  + wide(10.5, {"id": "chest", "at": [0.2, 1.0], "anchor": "wall:s"}, {"id": "chest", "at": [0.8, 1.0], "anchor": "wall:s"})
  + wide(11.0, {"id": "bunk", "at": [0.0, 0.5], "anchor": "wall:w"}, {"id": "bunk", "at": [1.0, 0.15], "anchor": "wall:e"},
         {"id": "bunk", "at": [1.0, 0.5], "anchor": "wall:e"}, {"id": "bunk", "at": [1.0, 0.85], "anchor": "wall:e"}),
  [{"at": [0.75, 0.0], "kind": "sconce", "h": 2.2}], [AXIS], [{"at": [0.05, 0.15], "kind": "high"}, {"at": [0.05, 0.85], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.2]], [{"at": [0.1, 0.33], "kind": "between_bunks"}],
  [{"at": [0.2, 0.92], "kind": "footlocker"}, {"at": [0.8, 0.92], "kind": "footlocker"}], [{"at": [0.22, 0.0], "kind": "duty_roll"}],
  ch(age={"remove": ["torch_sconce"], "add": [{"id": "rubble", "at": "wall", "min_side": 11.0}]}),
  [{"id": "plain", "weight": 3}, {"id": "drill_floor", "weight": 1, "remove": ["chest"],
    "add": wide(10.5, {"id": "training_dummy", "at": [0.25, 1.0], "anchor": "wall:s"}, {"id": "training_dummy", "at": [0.75, 1.0], "anchor": "wall:s"})}],
  "The barracks: bunks down the long walls, footlockers by the door, the racks at the far end; the middle kept for drill."))

B.append(bp("hold_armoury", ["armoury"], ["room", "side"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN],
  [{"id": "weapon_rack", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "weapon_rack", "at": [0.0, 0.55], "facing": "e", "anchor": "wall:w"},
   {"id": "weapon_rack", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}, {"id": "weapon_rack", "at": [1.0, 0.55], "facing": "w", "anchor": "wall:e"},
   {"id": "armour_stand", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "armour_stand", "at": [0.75, 0.0], "anchor": "wall:n"},
   {"id": "torch_sconce", "at": [1.0, 0.8], "anchor": "wall:e"}]
  + wide(10.5, {"id": "armour_stand", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "workbench", "at": [0.0, 0.85], "facing": "e", "anchor": "wall:w"}),
  [{"at": [1.0, 0.8], "kind": "sconce", "h": 2.2}], [AXIS], [{"at": [0.05, 0.85], "kind": "low"}], [[0.5, 0.85], [0.5, 0.25]],
  [{"at": [0.12, 0.06], "kind": "behind_stands"}], [{"at": [0.25, 0.08], "kind": "armour"}, {"at": [0.08, 0.4], "kind": "weapon_rack"}],
  [{"at": [0.5, 0.0], "kind": "inventory_plate"}],
  ch(age={"remove": ["torch_sconce", "armour_stand"], "add": [{"id": "rubble", "at": "wall", "min_side": 11.0}]}),
  [{"id": "full", "weight": 2}, {"id": "stripped", "weight": 2, "remove": ["armour_stand"], "add": [{"id": "chest", "at": "wall", "min_side": 10.5}]}],
  "The armoury: racks down both walls, the clan's harness on stands at the far end, a bench for repairs."))

B.append(bp("hold_cells", ["cells"], ["room", "side"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN],
  [{"id": "cell_bars", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "cell_bars", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"},
   {"id": "cell_bars", "at": [0.3, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "cell_bars", "at": [0.7, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "chains", "at": [0.95, 0.3]}, {"id": "stocks", "at": [1.0, 0.8], "facing": "w", "anchor": "wall:e"}]
  + wide(10.5, {"id": "desk", "at": [0.75, 1.0], "anchor": "wall:s"}),
  [{"at": [0.75, 0.9], "kind": "lantern", "h": 1.2}], [AXIS], [{"at": [0.95, 0.8], "kind": "low"}],
  [[0.5, 0.8], [0.5, 0.3]], [{"at": [0.95, 0.05], "kind": "corner"}],
  [{"at": [0.75, 0.92], "kind": "gaoler_desk"}, {"at": [0.05, 0.25], "kind": "cell"}], [{"at": [0.05, 0.6], "kind": "scratched_tally"}],
  ch(occ=occ(goblins={"add": [{"id": "cage", "at": "wall", "min_side": 12.0}, {"id": "bone_pile", "at": "wall", "min_side": 11.0}]})),
  [{"id": "plain", "weight": 3}, {"id": "cage", "weight": 1, "add": [{"id": "cage", "at": [0.85, 0.12], "min_side": 12.0}]}],
  "The hold's cells: barred cells round two walls, stocks and chains, the gaoler's desk by the door."))

B.append(bp("hold_stores", ["stores", "vault_antechamber"], ["room", "side"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, E_DOOR],
  [{"id": "crate_stack", "at": [0.06, 0.0], "anchor": "wall:n"}, {"id": "crate_stack", "at": [0.18, 0.0], "anchor": "wall:n"}, {"id": "crate", "at": [0.0, 0.18], "anchor": "wall:w"},
   {"id": "shelf", "at": [0.6, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "tally_board", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}]
  + wide(10.5, {"id": "sack_pile", "at": [0.0, 0.45], "facing": "e", "anchor": "wall:w"}, {"id": "barrel_rack", "at": [0.0, 0.75], "facing": "e", "anchor": "wall:w"}),
  [{"at": [1.0, 0.85], "kind": "sconce", "h": 2.2}], [AXIS], [{"at": [0.1, 0.06], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.3], [0.75, 0.6]], [{"at": [0.2, 0.15], "kind": "behind_crates"}],
  [{"at": [0.6, 0.05], "kind": "shelf"}, {"at": [0.12, 0.12], "kind": "sacks"}], [{"at": [1.0, 0.25], "kind": "tally"}],
  ch(flood={"water": 0.3, "remove": ["sack_pile"]}, occ=occ(goblins={"add": [{"id": "loot_pile", "at": "wall", "min_side": 11.0}, {"id": "bedroll", "at": [0.5, 0.5]}]})),
  [{"id": "stocked", "weight": 3}, {"id": "emptied", "weight": 1, "remove": ["crate_stack", "sack_pile"], "add": [{"id": "crate", "at": "wall", "min_side": 10.5}]},
   {"id": "guarded", "weight": 1, "add": [{"id": "rune_door", "at": [0.6, 0.0], "facing": "s", "anchor": "wall:n"}], "remove": ["shelf"]}],
  "Hold stores and the antechamber before the vault: crates stacked in a corner, sacks and casks along a wall, the tally board."))

B.append(bp("hold_ancestor_hall", ["ancestor_hall"], ["room"], True, {"w": [9, 12], "d": [9, 13], "h": [4, 6]},
  [S_MAIN, N_DOOR],
  [{"id": "carved_relief", "at": [0.2, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "carved_relief", "at": [0.8, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "fire_bowl", "at": [0.22, 1.0], "anchor": "wall:s"}, {"id": "fire_bowl", "at": [0.78, 1.0], "anchor": "wall:s"}, {"id": "offering_bowl", "at": [0.2, 0.05]}]
  + wide(10.5, *[{"id": "statue", "at": [u, v], "anchor": a} for u, a in ((0.0, "wall:w"), (1.0, "wall:e")) for v in (0.2, 0.45, 0.7)]),
  [{"at": [0.22, 0.94], "kind": "fire_bowl", "h": 1.0}, {"at": [0.78, 0.94], "kind": "fire_bowl", "h": 1.0}],
  [AXIS], [{"at": [0.04, 0.45], "kind": "high"}, {"at": [0.96, 0.45], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.15]], [{"at": [0.1, 0.33], "kind": "behind_statue"}, {"at": [0.9, 0.58], "kind": "behind_statue"}],
  [{"at": [0.2, 0.06], "kind": "offering"}], [{"at": [0.2, 0.0], "kind": "lineage_relief"}, {"at": [0.8, 0.0], "kind": "lineage_relief"}],
  ch(age={"remove": ["fire_bowl"], "add": [{"id": "rubble", "at": [0.25, 0.0], "anchor": "wall:n", "min_side": 11.0}]}, flood={"water": 0.2, "remove": ["fire_bowl"]},
     occ=occ(restless_dead={"add": [{"id": "bone_pile", "at": [0.75, 0.0], "anchor": "wall:n", "min_side": 11.0}, {"id": "candles", "at": [0.5, 0.1]}]})),
  [{"id": "six_ancestors", "weight": 3}, {"id": "toppled", "weight": 1, "remove": ["statue"],
    "add": wide(10.5, {"id": "statue", "at": [1.0, 0.2], "anchor": "wall:e"}) + wide(12.0, {"id": "rubble", "at": [0.0, 0.45], "anchor": "wall:w"})}],
  "The ancestor hall: their lineage cut on the far wall, fire bowls at the door, and where the hall is wide the clan's founders in stone down both walls."))

B.append(bp("hold_cistern_hall", ["cistern_hall", "well_room"], ["room", "side"], True, {"w": [9, 12], "d": [9, 12], "h": [3.5, 5]},
  [S_MAIN, W_DOOR],
  [{"id": "cistern_lip", "at": [0.2, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "cistern_lip", "at": [0.8, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "pool", "at": [0.45, 0.0], "anchor": "wall:n"}, {"id": "drain_grate", "at": [0.5, 0.6]}]
  + wide(10.5, {"id": "winch", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e"})
  + wide(11.0, {"id": "well", "at": [0.88, 0.2]}, {"id": "basin", "at": [0.06, 0.88]}),
  [{"at": [0.0, 0.3], "kind": "sconce", "h": 2.2}, {"at": [1.0, 0.85], "kind": "sconce", "h": 2.2}],
  [AXIS], [{"at": [0.2, 0.03], "kind": "low"}], [[0.5, 0.85], [0.5, 0.4], [0.25, 0.35]], [{"at": [0.95, 0.3], "kind": "behind_well"}],
  [{"at": [0.88, 0.3], "kind": "well_ledge"}], [{"at": [0.45, 0.0], "kind": "water_marks"}],
  ch(flood={"water": 0.6, "remove": ["drain_grate"]}),
  [{"id": "plain", "weight": 3}, {"id": "pillared", "weight": 1, "add": wide(12.0, {"id": "pillar", "at": [0.1, 0.3]}, {"id": "pillar", "at": [0.9, 0.75]})}],
  "The cistern hall: the hold's water behind a stone lip on the back wall, a well and its winch, a drain in the floor."))

B.append(bp("hold_guard_niche", ["guard_niche"], ["side"], False, {"w": [5, 7], "d": [5, 7], "h": [3.5, 4.5]},
  [{"side": "s", "at": 0.5, "w": 2.2, "main": True}],
  [{"id": "bench", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"}, {"id": "weapon_rack", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "brazier", "at": [0.85, 0.2]}, {"id": "murder_hole", "at": [0.5, 0.5]}],
  [{"at": [0.85, 0.2], "kind": "brazier", "h": 1.0}], [AXIS], [{"at": [0.25, 0.97], "kind": "high"}], [[0.5, 0.75], [0.5, 0.35]], [{"at": [0.15, 0.15], "kind": "corner"}],
  [{"at": [0.5, 0.1], "kind": "weapon_rack"}], [{"at": [1.0, 0.5], "kind": "wall"}],
  ch(occ=occ(beasts={"add": [{"id": "web_mass", "at": "wall"}]})),
  [{"id": "plain", "weight": 3}, {"id": "arrow_slit", "weight": 1, "add": [{"id": "target_butt", "at": [1.0, 0.65], "facing": "w", "anchor": "wall:e"}]}],
  "A guard niche off the way: a bench, a rack, a brazier, a slit onto the passage."))

B.append(bp("hold_vault", ["hold_vault"], ["reward"], False, {"w": [8, 11], "d": [8, 11], "h": [4, 5]},
  [S_MAIN],
  [{"id": "strongbox", "at": [0.3, 0.06]}, {"id": "strongbox", "at": [0.7, 0.06]}, {"id": "chest", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"},
   {"id": "chest", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"}, {"id": "plinth", "at": [0.5, 0.35]}, {"id": "rune_ward", "at": [0.5, 0.6]}],
  [{"at": [0.5, 0.6], "kind": "rune_glow", "h": 0.1}], [AXIS], [{"at": [0.5, 0.35], "kind": "low"}], [[0.5, 0.85], [0.25, 0.6]], [{"at": [0.1, 0.1], "kind": "corner"}],
  [{"at": [0.5, 0.35], "kind": "heirloom"}, {"at": [0.3, 0.1], "kind": "strongbox"}, {"at": [0.7, 0.1], "kind": "strongbox"}],
  [{"at": [0.5, 0.0], "kind": "ledger_plate"}],
  ch(occ=occ(goblins={"add": [{"id": "loot_pile", "at": "wall"}], "remove": ["strongbox"]})),
  [{"id": "sealed", "weight": 3}, {"id": "gold_heap", "weight": 1, "add": [{"id": "loot_pile", "at": [0.5, 0.15]}]}],
  "The hold vault: strongboxes against the back wall, chests to the sides, the clan's heirloom on a plinth in a ring of runes."))

B.append(bp("hold_thanes_hall", ["thanes_hall"], ["key"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [S_MAIN, E_DOOR],
  [{"id": "dais", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "chair", "at": [0.5, 0.04]},
   {"id": "tapestry", "at": [0.25, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "tapestry", "at": [0.75, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "strongbox", "at": [0.92, 0.0], "anchor": "wall:n"}, {"id": "brazier", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "brazier", "at": [0.75, 0.0], "anchor": "wall:n"},
   {"id": "bench", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}]
  + wide(10.5, {"id": "throne", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"})
  + wide(11.0, {"id": "map_table", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"}),
  [{"at": [0.25, 0.06], "kind": "brazier", "h": 1.0}, {"at": [0.75, 0.06], "kind": "brazier", "h": 1.0}],
  [AXIS], [{"at": [0.06, 0.4], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.8, 0.5]], [{"at": [0.96, 0.04], "kind": "behind_strongbox"}],
  [{"at": [0.92, 0.08], "kind": "key_box"}, {"at": [0.06, 0.4], "kind": "map_table"}], [{"at": [0.06, 0.4], "kind": "map"}, {"at": [0.25, 0.0], "kind": "tapestry"}],
  ch(),
  [{"id": "plain", "weight": 3}, {"id": "guarded", "weight": 1, "add": wide(10.5, {"id": "armour_stand", "at": [0.38, 0.0], "anchor": "wall:n"}, {"id": "armour_stand", "at": [0.62, 0.0], "anchor": "wall:n"})}],
  "The thane's hall: the lesser lord's seat on a dais, his map table and strongbox, where the key to the deep doors was kept."))

B.append(bp("hold_bridge_winch", ["bridge_winch"], ["lever"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [S_MAIN, {"side": "n", "at": 0.3, "w": 3.0}],
  [{"id": "winch", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"},
   {"id": "lever", "at": [0.5, 0.06]}, {"id": "chains", "at": [0.75, 0.2]}, {"id": "chains", "at": [0.88, 0.25]}, {"id": "tool_rack", "at": [0.6, 0.0], "facing": "s", "anchor": "wall:n"}]
  + wide(10.5, {"id": "counterweight", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e"})
  + wide(11.0, {"id": "winding_drum", "at": [0.8, 0.0], "facing": "s", "anchor": "wall:n"}),
  [{"at": [0.0, 0.3], "kind": "sconce", "h": 2.2}], [AXIS], [{"at": [0.95, 0.2], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.25]], [{"at": [0.95, 0.06], "kind": "behind_drum"}], [{"at": [0.6, 0.05], "kind": "tool_rack"}],
  [{"at": [0.8, 0.0], "kind": "gear_marks"}],
  ch(occ=occ(constructs={"add": [{"id": "plinth", "at": "wall", "min_side": 10.5}, {"id": "rune_ward", "at": [0.4, 0.5]}]})),
  [{"id": "one_drum", "weight": 3}, {"id": "two_levers", "weight": 1, "add": [{"id": "lever", "at": [0.2, 0.06]}]}],
  "The winch room of the chasm bridge: the winch, the winding drum and its counterweight where there is room, and the lever that runs the bridge out."))

B.append(bp("hold_chasm_bridge", ["chasm_bridge"], ["set_piece"], True, {"w": [9, 14], "d": [9, 14], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, {"side": "n", "at": 0.5, "w": 4.0}],
  [{"id": "bridge_deck", "at": [0.5, 0.5]}, {"id": "winch", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"},
   {"id": "brazier", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "brazier", "at": [0.8, 0.0], "anchor": "wall:n"}]
  + wide(10.5, *[{"id": "statue", "at": [u, v], "anchor": a} for u in (0.08, 0.92) for v, a in ((0.0, "wall:n"), (1.0, "wall:s"))])
  + wide(13.0, {"id": "chasm_rail", "at": [0.2, 0.18]}, {"id": "chasm_rail", "at": [0.8, 0.18]})
  + wide(14.0, {"id": "chasm_rail", "at": [0.2, 0.82]}, {"id": "chasm_rail", "at": [0.8, 0.82]}),
  [{"at": [0.2, 0.04], "kind": "brazier", "h": 1.0}, {"at": [0.8, 0.04], "kind": "brazier", "h": 1.0}, {"at": [0.5, 0.5], "kind": "chasm_glow", "h": 0.0}],
  [AXIS], [{"at": [0.12, 0.05], "kind": "high"}, {"at": [0.88, 0.95], "kind": "high"}],
  [[0.5, 0.9], [0.5, 0.5], [0.5, 0.1]], [{"at": [0.2, 0.1], "kind": "behind_statue"}, {"at": [0.8, 0.9], "kind": "behind_statue"}],
  [{"at": [0.5, 0.1], "kind": "ledge"}], [{"at": [0.5, 0.5], "kind": "deck_runes"}],
  ch(age={"remove": ["brazier"], "add": [{"id": "rubble", "at": "wall", "min_side": 11.0}]},
     occ=occ(goblins={"add": [{"id": "sack_pile", "at": "wall", "min_side": 10.5}, {"id": "bedroll", "at": [0.3, 0.85]}, {"id": "bedroll", "at": [0.7, 0.15]}]})),
  [{"id": "one_span", "weight": 3}, {"id": "broken_rail", "weight": 1, "remove": ["chasm_rail"], "add": wide(13.0, {"id": "chasm_rail", "at": [0.2, 0.18]})},
   {"id": "lit_span", "weight": 1, "add": [{"id": "lantern_post", "at": [0.06, 0.3]}, {"id": "lantern_post", "at": [0.06, 0.7]}]}],
  "The chasm: a landing at each end, the span across the drop between them, founders' statues at the bridgeheads; where the cavern is wide, rails along the landings' edges.",
  stretch=1.15))

B.append(bp("hold_throne_hall", ["throne_hall"], ["boss"], True, {"w": [13, 16], "d": [13, 17], "h": [5.5, 6]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, {"side": "e", "at": 0.8, "w": 2.2, "optional": True}],
  [{"id": "dais", "at": [0.5, 0.0], "anchor": "wall:n"},
   {"id": "pillar", "at": [0.06, 0.0], "anchor": "wall:n"}, {"id": "pillar", "at": [0.2, 0.0], "anchor": "wall:n"},
   {"id": "pillar", "at": [0.8, 0.0], "anchor": "wall:n"}, {"id": "pillar", "at": [0.94, 0.0], "anchor": "wall:n"},
   {"id": "fire_bowl", "at": [0.13, 0.0], "anchor": "wall:n"}, {"id": "banner", "at": [0.0, 0.35], "facing": "e", "anchor": "wall:w"},
   {"id": "banner", "at": [1.0, 0.35], "facing": "w", "anchor": "wall:e"}]
  + wide(14.0, {"id": "pillar", "at": [0.0, 0.5], "anchor": "wall:w", "repeat": {"along": "v", "n": [3, 4], "span": 0.6}},
         {"id": "pillar", "at": [1.0, 0.5], "anchor": "wall:e", "repeat": {"along": "v", "n": [3, 3], "span": 0.36}})
  + wide(14.5, {"id": "throne", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "statue", "at": [0.3, 0.0], "anchor": "wall:n"},
         {"id": "statue", "at": [0.7, 0.0], "anchor": "wall:n"}),
  [{"at": [0.13, 0.04], "kind": "fire_bowl", "h": 1.0}, {"at": [0.5, 0.06], "kind": "throne_lamp", "h": 2.0}],
  [AXIS], [{"at": [0.06, 0.03], "kind": "high"}, {"at": [0.94, 0.03], "kind": "high"}],
  [[0.5, 0.25], [0.3, 0.55], [0.7, 0.55]], [{"at": [0.04, 0.12], "kind": "behind_pillar"}, {"at": [0.96, 0.88], "kind": "behind_pillar"}],
  [{"at": [0.5, 0.08], "kind": "throne"}], [{"at": [0.5, 0.0], "kind": "royal_runes"}],
  ch(age={"remove": ["banner"], "add": [{"id": "rubble", "at": [0.0, 0.12], "anchor": "wall:w", "min_side": 15.0}]},
     occ=occ(goblins={"add": [{"id": "bedroll", "at": [0.3, 0.3]}, {"id": "loot_pile", "at": [1.0, 0.12], "facing": "e", "anchor": "wall:e", "min_side": 15.0},
                              {"id": "bone_pile", "at": [0.0, 0.12], "anchor": "wall:w", "min_side": 15.0}], "remove": ["banner"]},
             beasts={"add": [{"id": "bones_named", "at": [0.3, 0.2]}, {"id": "egg_clutch", "at": [1.0, 0.12], "anchor": "wall:e", "min_side": 15.0}], "remove": ["banner"]},
             restless_dead={"add": [{"id": "bones_named", "at": [0.3, 0.2]}, {"id": "bone_pile", "at": [0.0, 0.12], "anchor": "wall:w", "min_side": 15.0}], "remove": ["brazier"]},
             constructs={"add": [{"id": "rune_ward", "at": [0.5, 0.5]}, {"id": "plinth", "at": [0.87, 0.0], "anchor": "wall:n"}]})),
  [{"id": "six_pillars", "weight": 3}, {"id": "broken_throne", "weight": 1, "remove": ["throne"], "add": [{"id": "rubble", "at": [0.5, 0.0], "anchor": "wall:n", "min_side": 15.0}]}],
  "The king's throne hall: the dais at the far end between the pillars, the throne on it under the founders where the hall is wide, a long open floor before it."))

B.append(bp("hold_runesmith_cache", ["runesmith_cache"], ["secret"], False, {"w": [6, 8], "d": [6, 8], "h": [3.5, 4.5]},
  [{"side": "s", "at": 0.5, "w": 2.0, "main": True}],
  [{"id": "workbench", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "shelf", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
   {"id": "strongbox", "at": [0.88, 0.5]}, {"id": "rune_ward", "at": [0.5, 0.55]}, {"id": "candles", "at": [0.2, 0.08]}],
  [{"at": [0.2, 0.08], "kind": "candles", "h": 1.0}, {"at": [0.5, 0.55], "kind": "rune_glow", "h": 0.1}], [AXIS], [{"at": [0.88, 0.5], "kind": "low"}],
  [[0.5, 0.8], [0.5, 0.4]], [{"at": [0.12, 0.88], "kind": "behind_door"}], [{"at": [0.88, 0.5], "kind": "strongbox"}, {"at": [0.5, 0.08], "kind": "rune_tools"}],
  [{"at": [0.5, 0.0], "kind": "unfinished_rune"}],
  ch(),
  [{"id": "plain", "weight": 3}, {"id": "anvil", "weight": 1, "add": [{"id": "anvil", "at": [0.15, 0.85]}]}],
  "A runesmith's hidden workshop: a bench under an unfinished rune, a shelf of blanks, a strongbox."))

B.append(bp("hold_stair_hall", ["high_stair", "deep_stair"], ["stair_up", "stair_down"], True, {"w": [9, 12], "d": [9, 12], "h": [4, 6]},
  [{"side": "s", "at": 0.5, "w": 3.5, "main": True}, {"side": "e", "at": 0.7, "w": 2.2}],
  [{"id": "stair_flight", "at": [0.0, 0.3], "facing": "n", "anchor": "wall:w"}, {"id": "stair_flight", "at": [0.3, 0.0], "facing": "e", "anchor": "wall:n"},
   {"id": "banner", "at": [1.0, 0.35], "facing": "w", "anchor": "wall:e"}, {"id": "brazier", "at": [0.2, 1.0], "anchor": "wall:s"}]
  + wide(10.5, {"id": "statue", "at": [0.92, 0.0], "anchor": "wall:n"}),
  [{"at": [0.2, 0.94], "kind": "brazier", "h": 1.0}, {"at": [0.15, 0.1], "kind": "stair_lamp", "h": 3.5}],
  [AXIS, [[0.1, 0.6], [0.6, 0.1]]], [{"at": [0.92, 0.05], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.4], [0.15, 0.6]], [{"at": [0.9, 0.12], "kind": "behind_statue"}], [{"at": [0.92, 0.6], "kind": "landing"}],
  [{"at": [1.0, 0.35], "kind": "level_runes"}],
  ch(),
  [{"id": "dog_leg", "weight": 3}, {"id": "straight", "weight": 1, "remove": ["stair_flight"], "add": [{"id": "stair_flight", "at": [0.0, 0.4], "facing": "n", "anchor": "wall:w"}]}],
  "A stair hall between the hold's levels: a dog-leg stair up two walls round a landing, the clan's mark at each turn."))

doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": KIND,
  "programme": {"built_for": "a mountain clan's hold, hewn to live, work and rule under the rock",
    "rooms": [
      {"purpose": "gatehall", "count": [1, 1], "zone": "entry", "roles": ["entrance"], "required": True},
      {"purpose": "guard_niche", "count": [0, 4], "zone": "entry", "roles": ["side"]},
      {"purpose": "barracks", "count": [1, 2], "zone": "entry", "roles": ["room", "side"], "required": True},
      {"purpose": "armoury", "count": [0, 1], "zone": "entry", "roles": ["room", "side"]},
      {"purpose": "great_hall", "count": [1, 1], "zone": "mid", "roles": ["hall"], "required": True},
      {"purpose": "feast_hall", "count": [0, 1], "zone": "mid", "roles": ["room"]},
      {"purpose": "kitchen", "count": [1, 1], "zone": "mid", "roles": ["room", "side"]},
      {"purpose": "brewhall", "count": [0, 1], "zone": "mid", "roles": ["room"]},
      {"purpose": "stores", "count": [1, 4], "zone": "any", "roles": ["room", "side"]},
      {"purpose": "cistern_hall", "count": [0, 1], "zone": "mid", "roles": ["room"]},
      {"purpose": "well_room", "count": [0, 2], "zone": "any", "roles": ["side"]},
      {"purpose": "forge", "count": [1, 2], "zone": "mid", "roles": ["room"]},
      {"purpose": "smithy", "count": [0, 1], "zone": "mid", "roles": ["room"]},
      {"purpose": "smelter", "count": [0, 1], "zone": "mid", "roles": ["room"]},
      {"purpose": "great_forge", "count": [0, 1], "zone": "mid", "roles": ["set_piece"]},
      {"purpose": "ancestor_hall", "count": [0, 1], "zone": "deep", "roles": ["room"]},
      {"purpose": "cells", "count": [0, 1], "zone": "deep", "roles": ["room", "side"]},
      {"purpose": "thanes_hall", "count": [0, 2], "zone": "mid", "roles": ["key"]},
      {"purpose": "bridge_winch", "count": [0, 2], "zone": "any", "roles": ["lever"]},
      {"purpose": "chasm_bridge", "count": [0, 1], "zone": "mid", "roles": ["set_piece"]},
      {"purpose": "vault_antechamber", "count": [0, 1], "zone": "deep", "roles": ["room"]},
      {"purpose": "hold_vault", "count": [0, 3], "zone": "deep", "roles": ["reward"]},
      {"purpose": "runesmith_cache", "count": [0, 3], "zone": "any", "roles": ["secret"]},
      {"purpose": "high_stair", "count": [0, 1], "zone": "entry", "roles": ["stair_up"]},
      {"purpose": "deep_stair", "count": [0, 1], "zone": "deep", "roles": ["stair_down"]},
      {"purpose": "throne_hall", "count": [1, 1], "zone": "deep", "roles": ["boss"], "required": True}],
    "near": [["kitchen", "great_hall"], ["kitchen", "stores"], ["brewhall", "kitchen"], ["feast_hall", "kitchen"], ["forge", "smelter"],
             ["great_forge", "smelter"], ["armoury", "barracks"], ["barracks", "gatehall"], ["guard_niche", "gatehall"],
             ["bridge_winch", "chasm_bridge"], ["vault_antechamber", "hold_vault"], ["thanes_hall", "throne_hall"], ["cistern_hall", "kitchen"]],
    "far": [["cells", "gatehall"], ["hold_vault", "gatehall"], ["throne_hall", "gatehall"], ["forge", "stores"], ["cells", "great_hall"]],
    "reuse": {"goblins": {"great_hall": "war_camp", "barracks": "warband_den", "stores": "plunder_heap", "kitchen": "cook_pit", "throne_hall": "chieftains_seat"},
              "restless_dead": {"ancestor_hall": "honour_watch", "barracks": "dead_garrison", "throne_hall": "dead_kings_court"},
              "beasts": {"forge": "warm_den", "cistern_hall": "watering_hole", "great_hall": "hunting_ground"},
              "constructs": {"great_forge": "foundry_of_guardians", "bridge_winch": "warded_machine", "hold_vault": "warded_vault"}}},
  "props": PROPS,
  "blueprints": B}
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(doc), sys.stdout, indent=1)
print()
