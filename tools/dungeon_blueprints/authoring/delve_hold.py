"""Authoring source of data/themes/fantasy/dungeons/blueprints/delve_hold.json (run: python3 -I -B this.py > out).

A delve hold is a dwarven-style mountain hall: built big and square by a clan for living and working under the
rock. Halls are high and pillared, workshops sit together behind the great hall, the gate is a killing ground,
the cells and the vault are deep. Later goblins camp in the halls, the dead keep their posts, beasts den in the
warm rooms and the clan's constructs still walk their rounds.
"""
import json, sys

KIND = "delve_hold"


def ch(age=None, flood=None, fire=None, occ=None):
    return {"age": age or {"remove": ["banner"], "add": [{"id": "rubble", "at": "wall"}]},
            "flood": flood or {"water": 0.2, "remove": ["brazier"]},
            "fire": fire or {"char": True, "remove": ["banner", "tapestry"]},
            "occupant": occ or dict(OCC)}


GOBLINS = {"add": [{"id": "sack_pile", "at": "wall"}, {"id": "bedroll", "at": [0.3, 0.35]}, {"id": "bedroll", "at": [0.7, 0.35]}],
           "remove": ["banner"]}
DEAD = {"add": [{"id": "bone_pile", "at": "wall"}], "remove": ["brazier", "hearth_fire"]}
BEASTS = {"add": [{"id": "bone_midden", "at": "wall"}], "remove": ["banner", "tapestry"]}
CONSTRUCTS = {"add": [{"id": "plinth", "at": "wall"}, {"id": "rune_ward", "at": [0.5, 0.5]}]}
OCC = {"goblins": GOBLINS, "restless_dead": DEAD, "beasts": BEASTS, "constructs": CONSTRUCTS}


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
B.append(bp("hold_gatehall", ["gatehall"], ["entrance"], True, {"w": [15, 19], "d": [16, 22], "h": [7, 10]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, N_DOOR],
  [{"id": "statue", "at": [0.3, 0.06], "facing": "s", "anchor": "wall:n"}, {"id": "statue", "at": [0.7, 0.06], "facing": "s", "anchor": "wall:n"},
   {"id": "weapon_rack", "at": [0.0, 0.35], "facing": "e", "anchor": "wall:w"}, {"id": "weapon_rack", "at": [1.0, 0.35], "facing": "w", "anchor": "wall:e"},
   {"id": "banner", "at": [0.0, 0.65], "facing": "e", "anchor": "wall:w"}, {"id": "banner", "at": [1.0, 0.65], "facing": "w", "anchor": "wall:e"},
   {"id": "murder_hole", "at": [0.5, 0.75]}, {"id": "murder_hole", "at": [0.5, 0.55]},
   {"id": "brazier", "at": [0.12, 0.85]}, {"id": "brazier", "at": [0.88, 0.85]}],
  [{"at": [0.12, 0.85], "kind": "brazier", "h": 1.0}, {"at": [0.88, 0.85], "kind": "brazier", "h": 1.0}],
  [AXIS, [[0.05, 0.5], [0.95, 0.5]]], [{"at": [0.3, 0.06], "kind": "high"}, {"at": [0.7, 0.06], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.25], [0.2, 0.5], [0.8, 0.5]], [{"at": [0.15, 0.08], "kind": "behind_statue"}, {"at": [0.5, 0.65], "kind": "murder_hole"}],
  [{"at": [0.05, 0.35], "kind": "weapon_rack"}], [{"at": [0.5, 0.0], "kind": "clan_runes"}],
  ch(age={"remove": ["banner", "brazier"], "add": [{"id": "rubble_heap", "at": "wall"}]},
     occ=occ(goblins={"add": [{"id": "palisade", "at": [0.5, 0.88]}, {"id": "campfire", "at": [0.15, 0.2]}, {"id": "sack_pile", "at": "wall"}], "remove": ["banner"]})),
  [{"id": "plain", "weight": 3},
   {"id": "pillared", "weight": 2, "add": [{"id": "pillar", "at": [0.12, 0.5]}, {"id": "pillar", "at": [0.88, 0.5]}]},
   {"id": "killing_floor", "weight": 1, "add": [{"id": "murder_hole", "at": [0.3, 0.65]}, {"id": "murder_hole", "at": [0.7, 0.65]}, {"id": "lever", "at": [0.9, 0.08]}]}],
  "The hold gate: a high hall behind the doors, holes in the vault over the floor, the clan's founders in stone at the far end."))

B.append(bp("hold_great_hall", ["great_hall", "feast_hall"], ["hall", "room"], True, {"w": [20, 26], "d": [28, 36], "h": [10, 16]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, {"side": "n", "at": 0.5, "w": 3.0}, {"side": "e", "at": 0.3, "w": 3.0}, {"side": "w", "at": 0.3, "w": 3.0},
   {"side": "e", "at": 0.75, "w": 2.2, "optional": True}, {"side": "w", "at": 0.75, "w": 2.2, "optional": True}],
  [{"id": "pillar", "at": [0.2, 0.15]}, {"id": "pillar", "at": [0.8, 0.15]}, {"id": "pillar", "at": [0.2, 0.38]}, {"id": "pillar", "at": [0.8, 0.38]},
   {"id": "pillar", "at": [0.2, 0.62]}, {"id": "pillar", "at": [0.8, 0.62]}, {"id": "pillar", "at": [0.2, 0.85]}, {"id": "pillar", "at": [0.8, 0.85]},
   {"id": "hearth", "at": [0.25, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "hearth_fire", "at": [0.25, 0.05]},
   {"id": "long_table", "at": [0.06, 0.5], "facing": "e", "anchor": "wall:w"}, {"id": "long_table", "at": [0.94, 0.5], "facing": "w", "anchor": "wall:e"},
   {"id": "banner", "at": [0.7, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "statue", "at": [0.06, 0.04]}, {"id": "statue", "at": [0.94, 0.96]}],
  [{"at": [0.25, 0.05], "kind": "hearth", "h": 1.0}, {"at": [0.5, 0.5], "kind": "hanging_lamps", "h": 7.0}],
  [AXIS, [[0.0, 0.3], [1.0, 0.3]]], [{"at": [0.2, 0.38], "kind": "high"}, {"at": [0.8, 0.62], "kind": "high"}, {"at": [0.94, 0.5], "kind": "low"}],
  [[0.5, 0.9], [0.5, 0.1], [0.12, 0.5], [0.88, 0.5]], [{"at": [0.15, 0.62], "kind": "behind_pillar"}, {"at": [0.85, 0.15], "kind": "behind_pillar"}],
  [{"at": [0.06, 0.4], "kind": "table"}, {"at": [0.5, 0.04], "kind": "high_seat"}], [{"at": [0.25, 0.0], "kind": "hearth_carving"}, {"at": [0.0, 0.85], "kind": "wall"}],
  ch(occ=occ(goblins={"add": [{"id": "campfire", "at": [0.5, 0.75]}, {"id": "loot_pile", "at": "wall"}, {"id": "bedroll", "at": [0.35, 0.6]}], "remove": ["banner"]},
              beasts={"add": [{"id": "nest", "at": [0.3, 0.25]}, {"id": "bone_midden", "at": "wall"}], "remove": ["banner"]})),
  [{"id": "two_rows", "weight": 3},
   {"id": "fallen_pillar", "weight": 1, "remove": ["pillar"], "add": [{"id": "pillar", "at": [0.2, 0.15]}, {"id": "pillar", "at": [0.8, 0.15]}, {"id": "pillar", "at": [0.8, 0.38]},
       {"id": "pillar", "at": [0.2, 0.62]}, {"id": "pillar", "at": [0.8, 0.62]}, {"id": "pillar", "at": [0.2, 0.85]}, {"id": "pillar", "at": [0.8, 0.85]},
       {"id": "collapsed_beam", "at": [0.28, 0.38], "facing": "e"}]},
   {"id": "statued", "weight": 2, "add": [{"id": "statue", "at": [0.0, 0.12], "anchor": "wall:w"}, {"id": "statue", "at": [1.0, 0.12], "anchor": "wall:e"}, {"id": "statue", "at": [0.0, 0.9], "anchor": "wall:w"}, {"id": "statue", "at": [1.0, 0.9], "anchor": "wall:e"}]}],
  "The great hall: two rows of pillars up into the dark, the feasting tables under the aisles, the hearth at the far end; the nave between the rows is open.",
  stretch=1.2))

B.append(bp("hold_forge", ["forge", "smithy"], ["room"], True, {"w": [13, 16], "d": [13, 16], "h": [5, 8]},
  [S_MAIN, E_DOOR],
  [{"id": "forge", "at": [0.35, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "hearth_fire", "at": [0.35, 0.05]},
   {"id": "bellows", "at": [0.55, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "anvil", "at": [0.35, 0.2]},
   {"id": "quench_trough", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "tool_rack", "at": [0.0, 0.65], "facing": "e", "anchor": "wall:w"},
   {"id": "workbench", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}, {"id": "weapon_rack", "at": [1.0, 0.85], "facing": "w", "anchor": "wall:e"}],
  [{"at": [0.35, 0.05], "kind": "forge_glow", "h": 1.0}], [AXIS], [{"at": [0.35, 0.2], "kind": "low"}],
  [[0.5, 0.85], [0.55, 0.35], [0.25, 0.55]], [{"at": [0.85, 0.05], "kind": "corner"}],
  [{"at": [0.06, 0.65], "kind": "tool_rack"}, {"at": [0.9, 0.85], "kind": "weapon_rack"}], [{"at": [0.35, 0.0], "kind": "makers_mark"}],
  ch(flood={"water": 0.2, "remove": ["hearth_fire"]}, occ=occ(beasts={"add": [{"id": "nest", "at": [0.75, 0.15]}], "remove": ["hearth_fire"]})),
  [{"id": "one_forge", "weight": 3}, {"id": "two_anvils", "weight": 2, "add": [{"id": "anvil", "at": [0.6, 0.22]}]},
   {"id": "racked", "weight": 1, "add": [{"id": "weapon_rack", "at": [1.0, 0.68], "facing": "w", "anchor": "wall:e"}, {"id": "armour_stand", "at": [0.06, 0.85]}]}],
  "A clan smithy: the forge and bellows on the back wall, an anvil before it, the trough and the racks round the sides."))

B.append(bp("hold_great_forge", ["great_forge"], ["set_piece"], True, {"w": [22, 28], "d": [24, 30], "h": [10, 16]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, {"side": "n", "at": 0.9, "w": 3.0}, {"side": "e", "at": 0.6, "w": 3.0}],
  [{"id": "furnace", "at": [0.2, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "furnace", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "hearth_fire", "at": [0.2, 0.1]}, {"id": "hearth_fire", "at": [0.5, 0.1]},
   {"id": "forge", "at": [0.0, 0.35], "facing": "e", "anchor": "wall:w"}, {"id": "forge", "at": [0.0, 0.65], "facing": "e", "anchor": "wall:w"},
   {"id": "anvil", "at": [0.14, 0.35]}, {"id": "anvil", "at": [0.14, 0.65]},
   {"id": "quench_trough", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}, {"id": "winch", "at": [1.0, 0.85], "facing": "w", "anchor": "wall:e"},
   {"id": "chains", "at": [0.5, 0.3]}, {"id": "chains", "at": [0.6, 0.45]}, {"id": "rails", "at": [0.75, 0.5]}, {"id": "cart", "at": [0.75, 0.75], "facing": "n"}],
  [{"at": [0.2, 0.1], "kind": "furnace_glow", "h": 2.0}, {"at": [0.5, 0.1], "kind": "furnace_glow", "h": 2.0}, {"at": [0.06, 0.5], "kind": "forge_glow", "h": 1.0}],
  [AXIS, [[0.0, 0.6], [1.0, 0.6]]], [{"at": [0.75, 0.75], "kind": "low"}, {"at": [0.14, 0.35], "kind": "low"}],
  [[0.45, 0.85], [0.45, 0.3], [0.3, 0.55], [0.6, 0.6]], [{"at": [0.95, 0.05], "kind": "behind_furnace"}, {"at": [0.35, 0.08], "kind": "between_furnaces"}],
  [{"at": [0.14, 0.5], "kind": "masterwork"}, {"at": [0.94, 0.5], "kind": "ingots"}], [{"at": [0.5, 0.0], "kind": "furnace_runes"}, {"at": [1.0, 0.5], "kind": "wall"}],
  ch(flood={"water": 0.15, "remove": ["hearth_fire"]}, occ=occ(restless_dead={"add": [{"id": "bone_pile", "at": "wall"}]},
     constructs={"add": [{"id": "rune_ward", "at": [0.45, 0.6]}, {"id": "plinth", "at": "wall"}, {"id": "plinth", "at": "wall"}]})),
  [{"id": "two_furnaces", "weight": 3}, {"id": "cold", "weight": 1, "remove": ["hearth_fire"], "add": [{"id": "rubble_heap", "at": "wall"}]},
   {"id": "crane", "weight": 2, "add": [{"id": "winding_drum", "at": [0.7, 0.0], "facing": "s", "anchor": "wall:n"}]}],
  "The great forge: twin furnaces up the back wall, forges along one side, a crane over the floor and a cart rail to the stores."))

B.append(bp("hold_smelter", ["smelter"], ["room"], True, {"w": [14, 18], "d": [14, 18], "h": [6, 9]},
  [S_MAIN, {"side": "n", "at": 0.75, "w": 3.0}, W_DOOR],
  [{"id": "furnace", "at": [0.3, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "hearth_fire", "at": [0.3, 0.15]},
   {"id": "ore_chute", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}, {"id": "ore_pile", "at": [1.0, 0.45], "facing": "w", "anchor": "wall:e"},
   {"id": "rails", "at": [0.75, 0.5]}, {"id": "cart", "at": [0.75, 0.6], "facing": "n"}, {"id": "spoil_heap", "at": [0.12, 0.85]}],
  [{"at": [0.3, 0.15], "kind": "furnace_glow", "h": 1.5}], [AXIS], [{"at": [0.75, 0.6], "kind": "low"}, {"at": [0.12, 0.85], "kind": "low"}],
  [[0.5, 0.85], [0.4, 0.35], [0.6, 0.35]], [{"at": [0.06, 0.06], "kind": "behind_furnace"}],
  [{"at": [0.9, 0.45], "kind": "ore"}], [{"at": [0.0, 0.5], "kind": "tally"}],
  ch(flood={"water": 0.2, "remove": ["hearth_fire"]}),
  [{"id": "plain", "weight": 3}, {"id": "tallied", "weight": 1, "add": [{"id": "tally_board", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}]}],
  "The smelter: ore comes down the chute, carts run on the rail, the furnace on the back wall; slag on the floor."))

B.append(bp("hold_brewhall", ["brewhall"], ["room"], True, {"w": [13, 17], "d": [14, 18], "h": [5, 7]},
  [S_MAIN, E_DOOR],
  [{"id": "barrel_rack", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "barrel_rack", "at": [0.0, 0.55], "facing": "e", "anchor": "wall:w"},
   {"id": "cauldron", "at": [0.5, 0.05]}, {"id": "cauldron", "at": [0.7, 0.05]}, {"id": "hearth_fire", "at": [0.6, 0.04]},
   {"id": "barrel", "at": [0.95, 0.15]}, {"id": "barrel", "at": [0.95, 0.85]}, {"id": "bench", "at": [0.5, 1.0], "facing": "n", "anchor": "wall:s", "blocks": False}],
  [{"at": [0.6, 0.05], "kind": "brew_fire", "h": 0.8}, {"at": [0.0, 0.85], "kind": "sconce", "h": 2.2}],
  [AXIS], [{"at": [0.95, 0.15], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.3, 0.6]], [{"at": [0.06, 0.85], "kind": "behind_barrels"}],
  [{"at": [0.08, 0.4], "kind": "cask"}], [{"at": [0.06, 0.25], "kind": "cask_marks"}],
  ch(occ=occ(goblins={"add": [{"id": "barrel", "at": "wall"}, {"id": "bedroll", "at": [0.4, 0.5]}, {"id": "campfire", "at": [0.75, 0.75]}]})),
  [{"id": "plain", "weight": 3}, {"id": "tapped", "weight": 2, "remove": ["barrel"], "add": [{"id": "barrel_rack", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}, {"id": "barrel_rack", "at": [1.0, 0.8], "facing": "w", "anchor": "wall:e"}]}],
  "The brewhall: racks of casks along one wall, the mash coppers on the back wall."))

B.append(bp("hold_kitchen", ["kitchen"], ["room", "side"], True, {"w": [12, 15], "d": [12, 15], "h": [4, 6]},
  [S_MAIN, W_DOOR],
  [{"id": "oven", "at": [0.25, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "hearth", "at": [0.65, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "hearth_fire", "at": [0.65, 0.04]}, {"id": "butcher_block", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"},
   {"id": "meat_hooks", "at": [1.0, 0.7], "facing": "w", "anchor": "wall:e"}, {"id": "shelf", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"},
   {"id": "barrel", "at": [0.2, 0.92]}, {"id": "table", "at": [1.0, 0.9], "facing": "w", "anchor": "wall:e"}],
  [{"at": [0.65, 0.04], "kind": "hearth", "h": 0.8}], [AXIS], [{"at": [0.88, 0.4], "kind": "low"}],
  [[0.5, 0.8], [0.45, 0.3], [0.25, 0.6]], [{"at": [0.94, 0.06], "kind": "corner"}],
  [{"at": [0.06, 0.25], "kind": "shelf"}], [{"at": [0.0, 0.6], "kind": "wall"}],
  ch(occ=occ(goblins={"add": [{"id": "cauldron", "at": [0.4, 0.15]}, {"id": "sack_pile", "at": "wall"}]})),
  [{"id": "plain", "weight": 3}, {"id": "two_tables", "weight": 1, "add": [{"id": "table", "at": [0.0, 0.85], "facing": "e", "anchor": "wall:w"}]}],
  "The hold kitchen: oven and hearth on the back wall, the butcher's block and hooks on one side, shelves on the other."))

B.append(bp("hold_barracks", ["barracks"], ["room", "side"], True, {"w": [13, 17], "d": [14, 18], "h": [4, 6]},
  [S_MAIN, N_DOOR],
  [{"id": "bunk", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "bunk", "at": [0.0, 0.45], "facing": "e", "anchor": "wall:w"}, {"id": "bunk", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w"},
   {"id": "bunk", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}, {"id": "bunk", "at": [1.0, 0.45], "facing": "w", "anchor": "wall:e"}, {"id": "bunk", "at": [1.0, 0.7], "facing": "w", "anchor": "wall:e"},
   {"id": "chest", "at": [0.2, 0.9]}, {"id": "chest", "at": [0.8, 0.9]}, {"id": "weapon_rack", "at": [0.22, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "torch_sconce", "at": [0.75, 0.0], "anchor": "wall:n"}],
  [{"at": [0.75, 0.0], "kind": "sconce", "h": 2.2}], [AXIS], [{"at": [0.1, 0.45], "kind": "high"}, {"at": [0.9, 0.45], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.2]], [{"at": [0.15, 0.33], "kind": "between_bunks"}],
  [{"at": [0.2, 0.9], "kind": "footlocker"}, {"at": [0.8, 0.9], "kind": "footlocker"}], [{"at": [0.22, 0.0], "kind": "duty_roll"}],
  ch(age={"remove": ["torch_sconce"], "add": [{"id": "rubble", "at": "wall"}]}),
  [{"id": "plain", "weight": 3}, {"id": "drill_floor", "weight": 1, "remove": ["chest"], "add": [{"id": "training_dummy", "at": [0.25, 0.9]}, {"id": "training_dummy", "at": [0.75, 0.9]}]}],
  "The barracks: bunks down both long walls, footlockers by the door, the racks at the far end; the middle kept for drill."))

B.append(bp("hold_armoury", ["armoury"], ["room", "side"], True, {"w": [12, 15], "d": [12, 15], "h": [4, 6]},
  [S_MAIN],
  [{"id": "weapon_rack", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "weapon_rack", "at": [0.0, 0.55], "facing": "e", "anchor": "wall:w"},
   {"id": "weapon_rack", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}, {"id": "weapon_rack", "at": [1.0, 0.55], "facing": "w", "anchor": "wall:e"},
   {"id": "armour_stand", "at": [0.3, 0.04]}, {"id": "armour_stand", "at": [0.5, 0.04]}, {"id": "armour_stand", "at": [0.7, 0.04]},
   {"id": "workbench", "at": [0.0, 0.85], "facing": "e", "anchor": "wall:w"}, {"id": "torch_sconce", "at": [1.0, 0.8], "anchor": "wall:e"}],
  [{"at": [1.0, 0.8], "kind": "sconce", "h": 2.2}], [AXIS], [{"at": [0.07, 0.85], "kind": "low"}], [[0.5, 0.85], [0.5, 0.25]],
  [{"at": [0.12, 0.06], "kind": "behind_stands"}], [{"at": [0.5, 0.08], "kind": "armour"}, {"at": [0.08, 0.4], "kind": "weapon_rack"}],
  [{"at": [0.5, 0.0], "kind": "inventory_plate"}],
  ch(age={"remove": ["torch_sconce", "armour_stand"], "add": [{"id": "rubble", "at": "wall"}]}),
  [{"id": "full", "weight": 2}, {"id": "stripped", "weight": 2, "remove": ["armour_stand"], "add": [{"id": "chest", "at": "wall"}]}],
  "The armoury: racks down both walls, the clan's harness on stands at the far end, a bench for repairs."))

B.append(bp("hold_cells", ["cells"], ["room", "side"], True, {"w": [12, 15], "d": [12, 15], "h": [3.5, 5]},
  [S_MAIN],
  [{"id": "cell_bars", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "cell_bars", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"},
   {"id": "cell_bars", "at": [0.3, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "cell_bars", "at": [0.7, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "chains", "at": [0.95, 0.3]}, {"id": "stocks", "at": [1.0, 0.6], "facing": "w", "anchor": "wall:e"}, {"id": "desk", "at": [0.88, 0.9]}],
  [{"at": [0.88, 0.85], "kind": "lantern", "h": 1.2}], [AXIS], [{"at": [0.88, 0.9], "kind": "low"}],
  [[0.5, 0.8], [0.5, 0.3]], [{"at": [0.95, 0.05], "kind": "corner"}],
  [{"at": [0.88, 0.9], "kind": "gaoler_desk"}, {"at": [0.05, 0.25], "kind": "cell"}], [{"at": [0.05, 0.6], "kind": "scratched_tally"}],
  ch(occ=occ(goblins={"add": [{"id": "cage", "at": "wall"}, {"id": "bone_pile", "at": "wall"}]})),
  [{"id": "plain", "weight": 3}, {"id": "cage", "weight": 1, "add": [{"id": "cage", "at": [0.85, 0.12]}]}],
  "The hold's cells: barred cells round two walls, stocks and chains, the gaoler's desk by the door."))

B.append(bp("hold_stores", ["stores", "vault_antechamber"], ["room", "side"], True, {"w": [12, 15], "d": [12, 15], "h": [4, 6]},
  [S_MAIN, E_DOOR],
  [{"id": "crate_stack", "at": [0.05, 0.06]}, {"id": "crate_stack", "at": [0.15, 0.06]}, {"id": "crate", "at": [0.06, 0.16]},
   {"id": "sack_pile", "at": [0.0, 0.45], "facing": "e", "anchor": "wall:w"}, {"id": "barrel_rack", "at": [0.0, 0.75], "facing": "e", "anchor": "wall:w"},
   {"id": "shelf", "at": [0.6, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "tally_board", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}],
  [{"at": [1.0, 0.85], "kind": "sconce", "h": 2.2}], [AXIS], [{"at": [0.1, 0.1], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.3], [0.75, 0.6]], [{"at": [0.2, 0.15], "kind": "behind_crates"}],
  [{"at": [0.6, 0.05], "kind": "shelf"}, {"at": [0.07, 0.45], "kind": "sacks"}], [{"at": [1.0, 0.25], "kind": "tally"}],
  ch(flood={"water": 0.3, "remove": ["sack_pile"]}, occ=occ(goblins={"add": [{"id": "loot_pile", "at": "wall"}, {"id": "bedroll", "at": [0.5, 0.5]}]})),
  [{"id": "stocked", "weight": 3}, {"id": "emptied", "weight": 1, "remove": ["crate_stack", "sack_pile"], "add": [{"id": "crate", "at": "wall"}]},
   {"id": "guarded", "weight": 1, "add": [{"id": "rune_door", "at": [0.6, 0.0], "facing": "s", "anchor": "wall:n"}], "remove": ["shelf"]}],
  "Hold stores and the antechamber before the vault: crates stacked in a corner, sacks and casks along a wall, the tally board."))

B.append(bp("hold_ancestor_hall", ["ancestor_hall"], ["room"], True, {"w": [14, 18], "d": [18, 24], "h": [7, 11]},
  [S_MAIN, N_DOOR],
  [{"id": "statue", "at": [0.0, 0.2], "anchor": "wall:w"}, {"id": "statue", "at": [0.0, 0.45], "anchor": "wall:w"}, {"id": "statue", "at": [0.0, 0.7], "anchor": "wall:w"},
   {"id": "statue", "at": [1.0, 0.2], "anchor": "wall:e"}, {"id": "statue", "at": [1.0, 0.45], "anchor": "wall:e"}, {"id": "statue", "at": [1.0, 0.7], "anchor": "wall:e"},
   {"id": "carved_relief", "at": [0.2, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "carved_relief", "at": [0.8, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "fire_bowl", "at": [0.25, 0.9]}, {"id": "fire_bowl", "at": [0.75, 0.9]}, {"id": "offering_bowl", "at": [0.2, 0.05]}],
  [{"at": [0.25, 0.9], "kind": "fire_bowl", "h": 1.0}, {"at": [0.75, 0.9], "kind": "fire_bowl", "h": 1.0}],
  [AXIS], [{"at": [0.04, 0.45], "kind": "high"}, {"at": [0.96, 0.45], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.15]], [{"at": [0.1, 0.33], "kind": "behind_statue"}, {"at": [0.9, 0.58], "kind": "behind_statue"}],
  [{"at": [0.2, 0.06], "kind": "offering"}], [{"at": [0.2, 0.0], "kind": "lineage_relief"}, {"at": [0.8, 0.0], "kind": "lineage_relief"}],
  ch(age={"remove": ["fire_bowl"], "add": [{"id": "rubble", "at": "wall"}]}, flood={"water": 0.2, "remove": ["fire_bowl"]},
     occ=occ(restless_dead={"add": [{"id": "bone_pile", "at": "wall"}, {"id": "candles", "at": [0.5, 0.1]}]})),
  [{"id": "six_ancestors", "weight": 3}, {"id": "toppled", "weight": 1, "remove": ["statue"], "add": [{"id": "rubble_heap", "at": "wall"}, {"id": "statue", "at": [1.0, 0.2], "anchor": "wall:e"}]}],
  "The ancestor hall: the clan's founders in stone down both walls, their lineage cut on the far wall, fire bowls at the door."))

B.append(bp("hold_cistern_hall", ["cistern_hall", "well_room"], ["room", "side"], True, {"w": [14, 18], "d": [14, 18], "h": [6, 9]},
  [S_MAIN, W_DOOR],
  [{"id": "cistern_lip", "at": [0.3, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "cistern_lip", "at": [0.6, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "well", "at": [0.88, 0.12]}, {"id": "winch", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e"},
   {"id": "basin", "at": [0.06, 0.88]}, {"id": "pool", "at": [0.45, 0.0], "anchor": "wall:n"}, {"id": "drain_grate", "at": [0.5, 0.6]}],
  [{"at": [0.0, 0.3], "kind": "sconce", "h": 2.2}, {"at": [1.0, 0.85], "kind": "sconce", "h": 2.2}],
  [AXIS], [{"at": [0.88, 0.12], "kind": "low"}], [[0.5, 0.85], [0.5, 0.4], [0.25, 0.35]], [{"at": [0.95, 0.3], "kind": "behind_well"}],
  [{"at": [0.88, 0.2], "kind": "well_ledge"}], [{"at": [0.45, 0.0], "kind": "water_marks"}],
  ch(flood={"water": 0.6, "remove": ["drain_grate"]}, occ=occ(beasts={"add": [{"id": "nest", "at": "wall"}]})),
  [{"id": "plain", "weight": 3}, {"id": "pillared", "weight": 1, "add": [{"id": "pillar", "at": [0.15, 0.4]}, {"id": "pillar", "at": [0.85, 0.75]}]}],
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

B.append(bp("hold_thanes_hall", ["thanes_hall"], ["key"], True, {"w": [13, 16], "d": [14, 18], "h": [6, 9]},
  [S_MAIN, E_DOOR],
  [{"id": "dais", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "throne", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "map_table", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"},
   {"id": "tapestry", "at": [0.25, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "tapestry", "at": [0.75, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "strongbox", "at": [0.94, 0.12]}, {"id": "brazier", "at": [0.3, 0.12]}, {"id": "brazier", "at": [0.7, 0.12]}, {"id": "bench", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}],
  [{"at": [0.3, 0.12], "kind": "brazier", "h": 1.0}, {"at": [0.7, 0.12], "kind": "brazier", "h": 1.0}],
  [AXIS], [{"at": [0.07, 0.4], "kind": "low"}], [[0.5, 0.85], [0.5, 0.3], [0.8, 0.5]], [{"at": [0.94, 0.04], "kind": "behind_strongbox"}],
  [{"at": [0.94, 0.16], "kind": "key_box"}, {"at": [0.07, 0.4], "kind": "map_table"}], [{"at": [0.07, 0.4], "kind": "map"}, {"at": [0.25, 0.0], "kind": "tapestry"}],
  ch(),
  [{"id": "plain", "weight": 3}, {"id": "guarded", "weight": 1, "add": [{"id": "armour_stand", "at": [0.15, 0.04]}, {"id": "armour_stand", "at": [0.85, 0.04]}]}],
  "The thane's hall: the lesser lord's seat on a dais, his map table and strongbox, where the key to the deep doors was kept."))

B.append(bp("hold_bridge_winch", ["bridge_winch"], ["lever"], True, {"w": [12, 15], "d": [12, 15], "h": [6, 9]},
  [S_MAIN, {"side": "n", "at": 0.3, "w": 3.0}],
  [{"id": "winding_drum", "at": [0.75, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "counterweight", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"},
   {"id": "lever", "at": [0.5, 0.06]}, {"id": "chains", "at": [0.75, 0.2]}, {"id": "chains", "at": [0.88, 0.25]}, {"id": "tool_rack", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"}],
  [{"at": [0.0, 0.3], "kind": "sconce", "h": 2.2}], [AXIS], [{"at": [0.75, 0.06], "kind": "high"}],
  [[0.5, 0.85], [0.5, 0.25]], [{"at": [0.95, 0.06], "kind": "behind_drum"}], [{"at": [0.06, 0.6], "kind": "tool_rack"}],
  [{"at": [0.75, 0.0], "kind": "gear_marks"}],
  ch(occ=occ(constructs={"add": [{"id": "plinth", "at": "wall"}, {"id": "rune_ward", "at": [0.4, 0.5]}]})),
  [{"id": "one_drum", "weight": 3}, {"id": "two_levers", "weight": 1, "add": [{"id": "lever", "at": [0.2, 0.06]}]}],
  "The winch room of the chasm bridge: the winding drum, its counterweight and the lever that runs the bridge out."))

B.append(bp("hold_chasm_bridge", ["chasm_bridge"], ["set_piece"], True, {"w": [18, 24], "d": [30, 40], "h": [12, 24]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, {"side": "n", "at": 0.5, "w": 4.0}],
  [{"id": "bridge_deck", "at": [0.5, 0.5]}, {"id": "chasm_rail", "at": [0.41, 0.5], "facing": "e", "repeat": {"along": "v", "n": [2, 2], "span": 0.11}},
   {"id": "chasm_rail", "at": [0.59, 0.5], "facing": "w", "repeat": {"along": "v", "n": [2, 2], "span": 0.11}},
   {"id": "statue", "at": [0.3, 0.68]}, {"id": "statue", "at": [0.7, 0.68]}, {"id": "statue", "at": [0.3, 0.32]}, {"id": "statue", "at": [0.7, 0.32]},
   {"id": "winch", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "brazier", "at": [0.15, 0.08]}, {"id": "brazier", "at": [0.85, 0.92]}],
  [{"at": [0.15, 0.08], "kind": "brazier", "h": 1.0}, {"at": [0.85, 0.92], "kind": "brazier", "h": 1.0}, {"at": [0.5, 0.5], "kind": "chasm_glow", "h": 0.0}],
  [AXIS], [{"at": [0.3, 0.68], "kind": "high"}, {"at": [0.7, 0.32], "kind": "high"}],
  [[0.5, 0.9], [0.5, 0.5], [0.5, 0.1]], [{"at": [0.3, 0.72], "kind": "behind_statue"}, {"at": [0.7, 0.28], "kind": "behind_statue"}],
  [{"at": [0.1, 0.1], "kind": "ledge"}], [{"at": [0.5, 0.5], "kind": "deck_runes"}],
  ch(age={"remove": ["brazier"], "add": [{"id": "rubble", "at": "wall"}, {"id": "collapsed_beam", "at": [0.2, 0.85], "facing": "e"}]},
     occ=occ(goblins={"add": [{"id": "palisade", "at": [0.5, 0.82]}, {"id": "campfire", "at": [0.2, 0.9]}], "remove": ["banner"]})),
  [{"id": "one_span", "weight": 3}, {"id": "broken_rail", "weight": 1, "remove": ["chasm_rail"], "add": [{"id": "chasm_rail", "at": [0.41, 0.45], "facing": "e"}]},
   {"id": "lit_span", "weight": 1, "add": [{"id": "lantern_post", "at": [0.38, 0.3]}, {"id": "lantern_post", "at": [0.62, 0.7]}]}],
  "The chasm: a landing at each end, a narrow railed span across the drop between them, founders' statues at the bridgeheads.",
  stretch=1.15))

B.append(bp("hold_throne_hall", ["throne_hall"], ["boss"], True, {"w": [22, 28], "d": [26, 34], "h": [10, 16]},
  [{"side": "s", "at": 0.5, "w": 4.0, "main": True}, {"side": "e", "at": 0.8, "w": 2.2, "optional": True}],
  [{"id": "dais", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "throne", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
   {"id": "pillar", "at": [0.08, 0.2]}, {"id": "pillar", "at": [0.92, 0.2]}, {"id": "pillar", "at": [0.08, 0.5]}, {"id": "pillar", "at": [0.92, 0.5]},
   {"id": "pillar", "at": [0.08, 0.8]}, {"id": "pillar", "at": [0.92, 0.8]}, {"id": "statue", "at": [0.3, 0.04]}, {"id": "statue", "at": [0.7, 0.04]},
   {"id": "fire_bowl", "at": [0.38, 0.14]}, {"id": "fire_bowl", "at": [0.62, 0.14]}, {"id": "banner", "at": [0.0, 0.35], "facing": "e", "anchor": "wall:w"},
   {"id": "banner", "at": [1.0, 0.35], "facing": "w", "anchor": "wall:e"}],
  [{"at": [0.38, 0.14], "kind": "fire_bowl", "h": 1.0}, {"at": [0.62, 0.14], "kind": "fire_bowl", "h": 1.0}],
  [AXIS], [{"at": [0.08, 0.5], "kind": "high"}, {"at": [0.92, 0.5], "kind": "high"}],
  [[0.5, 0.25], [0.3, 0.55], [0.7, 0.55]], [{"at": [0.04, 0.12], "kind": "behind_pillar"}, {"at": [0.96, 0.88], "kind": "behind_pillar"}],
  [{"at": [0.5, 0.08], "kind": "throne"}], [{"at": [0.5, 0.0], "kind": "royal_runes"}],
  ch(occ=occ(goblins={"add": [{"id": "loot_pile", "at": [0.3, 0.15]}, {"id": "bone_pile", "at": "wall"}], "remove": ["banner"]},
              beasts={"add": [{"id": "nest", "at": [0.75, 0.2]}, {"id": "bone_midden", "at": "wall"}], "remove": ["banner"]})),
  [{"id": "six_pillars", "weight": 3}, {"id": "broken_throne", "weight": 1, "remove": ["throne"], "add": [{"id": "rubble", "at": [0.5, 0.15]}]}],
  "The king's throne hall: the throne on its dais under the founders, pillars down the walls, a long open floor before it."))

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

B.append(bp("hold_stair_hall", ["high_stair", "deep_stair"], ["stair_up", "stair_down"], True, {"w": [13, 16], "d": [14, 18], "h": [8, 14]},
  [{"side": "s", "at": 0.5, "w": 3.5, "main": True}, {"side": "e", "at": 0.7, "w": 2.2}],
  [{"id": "stair_flight", "at": [0.0, 0.3], "facing": "n", "anchor": "wall:w"}, {"id": "stair_flight", "at": [0.3, 0.0], "facing": "e", "anchor": "wall:n"},
   {"id": "statue", "at": [0.95, 0.06]}, {"id": "banner", "at": [1.0, 0.35], "facing": "w", "anchor": "wall:e"}, {"id": "brazier", "at": [0.2, 0.9]}],
  [{"at": [0.2, 0.9], "kind": "brazier", "h": 1.0}, {"at": [0.15, 0.1], "kind": "stair_lamp", "h": 4.0}],
  [AXIS, [[0.1, 0.6], [0.6, 0.1]]], [{"at": [0.95, 0.06], "kind": "high"}],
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
