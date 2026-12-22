"""Authoring source of data/themes/fantasy/dungeons/blueprints/sewer.json (run: python3 -I -B this.py > out).

A sewer was built by a city's works to carry its water and filth away: street grates and ladders, a grid of
channels meeting at junction chambers, cisterns and overflow chambers to hold the storms, sluice rooms and the
keepers' room that ran them, the outfall at the river. Low brick vaults, channels down the floor, walkways each
side; the great cistern is the one big pillared volume. Later rats take the dead ends, smugglers the outfall and
the stores, a cult the old crypt someone dug into, beasts the storm drains.
"""
import json, sys

KIND = "sewer"


def ch(age=None, flood=None, fire=None, occ=None):
    return {"age": age or {"remove": ["lantern_post"], "add": [{"id": "silt_bank", "at": [0.5, 0.7]}, {"id": "rubble", "at": "wall"}]},
            "flood": flood or {"water": 0.8, "remove": ["lantern_post", "candles", "sack_pile"]},
            "fire": fire or {"char": True, "remove": ["crate", "sack_pile"]},
            "occupant": occ or dict(OCC)}


VERMIN = {"add": [{"id": "bone_midden", "at": "wall"}, {"id": "egg_clutch", "at": "wall"}], "remove": ["lantern_post"]}
SMUGGLERS = {"add": [{"id": "crate_stack", "at": "wall"}, {"id": "sack_pile", "at": "wall"}, {"id": "bedroll", "at": [0.3, 0.3]}]}
CULT = {"add": [{"id": "ritual_circle", "at": [0.5, 0.5]}, {"id": "candles", "at": [0.5, 0.3]}, {"id": "idol", "at": "wall"}]}
BEASTS = {"add": [{"id": "bone_midden", "at": "wall"}, {"id": "web_mass", "at": "wall"}], "remove": ["lantern_post"]}
OCC = {"vermin": VERMIN, "smugglers": SMUGGLERS, "cult": CULT, "beasts": BEASTS}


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
N_WAY = {"side": "n", "at": 0.5, "w": 3.0}
E_WAY = {"side": "e", "at": 0.5, "w": 3.0}
W_WAY = {"side": "w", "at": 0.5, "w": 3.0}
AXIS = [[0.5, 1.0], [0.5, 0.0]]
CHANNEL_NS = {"id": "channel_trough", "at": [0.5, 0.5]}
CHANNEL_EW = {"id": "channel_trough", "at": [0.5, 0.5], "facing": "e"}

PROPS = {
    "channel_trough": {"size": [2.0, 8.0, 0.0], "blocks": False, "cover": "", "light": False, "climb": False,
                       "doc": "a brick channel sunk in the floor, knee-deep in running water"},
    "outfall_pipe": {"size": [2.0, 0.6, 2.0], "blocks": False, "cover": "", "light": False, "climb": False,
                     "doc": "a round brick pipe mouth in the wall, spilling into the channel"},
    "silt_bank": {"size": [3.0, 2.0, 0.4], "blocks": False, "cover": "", "light": False, "climb": False,
                  "doc": "a bank of black silt over the floor; things are half buried in it"},
    "rat_heap": {"size": [2.6, 2.2, 1.4], "blocks": True, "cover": "low", "light": False, "climb": True,
                 "doc": "a mound of gnawed refuse and stolen shine the rats have built into a throne"},
    "skiff": {"size": [1.4, 3.8, 0.8], "blocks": True, "cover": "low", "light": False, "climb": True,
              "doc": "a flat-bottomed skiff tied up in the water"},
    "mooring_post": {"size": [0.4, 0.4, 1.0], "blocks": True, "cover": "", "light": False, "climb": False,
                     "doc": "a timber post to tie a boat to"},
    "dock_basin": {"size": [5.0, 14.0, 0.0], "blocks": False, "cover": "", "light": False, "climb": False,
                   "doc": "a deep basin of slow water along one side of a chamber, boats come in by it"},
    "weir": {"size": [4.0, 0.6, 0.8], "blocks": True, "cover": "low", "light": False, "climb": True,
             "doc": "a low brick weir the overflow spills over"},
}

B = []
B.append(bp("sewer_street_grate", ["street_grate"], ["entrance"], True, {"w": [11, 14], "d": [11, 14], "h": [5, 8]},
  [S_MAIN, E_WAY],
  [{"id": "ladder", "at": [0.3, 0.0], "anchor": "wall:n"}, {"id": "drain_grate", "at": [0.3, 0.1]}, {"id": "channel_trough", "at": [0.8, 0.5]},
   {"id": "outfall_pipe", "at": [0.8, 0.0], "anchor": "wall:n"}, {"id": "crate", "at": [0.0, 0.7], "anchor": "wall:w"}, {"id": "lantern_post", "at": [0.06, 0.25]}],
  [{"at": [0.3, 0.05], "kind": "grate_daylight", "h": 7.0}, {"at": [0.06, 0.25], "kind": "lantern", "h": 2.0}],
  [AXIS, [[0.3, 0.0], [0.3, 1.0]]], [{"at": [0.06, 0.7], "kind": "low"}], [[0.5, 0.85], [0.4, 0.3], [0.8, 0.6]], [{"at": [0.94, 0.06], "kind": "by_pipe"}],
  [{"at": [0.06, 0.7], "kind": "crate"}], [{"at": [0.3, 0.0], "kind": "chalk_mark"}, {"at": [0.8, 0.0], "kind": "pipe_number"}],
  ch(),
  [{"id": "plain", "weight": 3}, {"id": "two_ladders", "weight": 1, "add": [{"id": "ladder", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"}]}],
  "Under a street grate: an iron ladder down the shaft in a fall of daylight, a channel running past, a pipe mouth spilling into it."))

B.append(bp("sewer_junction", ["channel_junction"], ["junction"], True, {"w": [11, 14], "d": [11, 14], "h": [3.5, 5]},
  [S_MAIN, N_WAY, E_WAY, W_WAY],
  [CHANNEL_NS, CHANNEL_EW, {"id": "drain_grate", "at": [0.5, 0.5]}, {"id": "torch_sconce", "at": [0.0, 0.15], "anchor": "wall:w"},
   {"id": "pillar", "at": [0.08, 0.08]}, {"id": "pillar", "at": [0.92, 0.92]}],
  [{"at": [0.0, 0.15], "kind": "sconce", "h": 2.0}], [AXIS, [[0.0, 0.5], [1.0, 0.5]]], [{"at": [0.08, 0.08], "kind": "high"}],
  [[0.5, 0.5], [0.5, 0.85], [0.2, 0.5]], [{"at": [0.15, 0.15], "kind": "behind_pillar"}, {"at": [0.85, 0.85], "kind": "behind_pillar"}],
  [{"at": [0.5, 0.5], "kind": "grate"}], [{"at": [0.0, 0.8], "kind": "street_name"}],
  ch(age={"remove": ["torch_sconce"], "add": [{"id": "silt_bank", "at": [0.3, 0.3]}]},
     occ=occ(vermin={"add": [{"id": "egg_clutch", "at": "wall"}]}, beasts={"add": [{"id": "web_mass", "at": "wall"}]},
             smugglers={"add": [{"id": "lantern_post", "at": "wall"}, {"id": "bedroll", "at": [0.3, 0.3]}]})),
  [{"id": "cross", "weight": 3}, {"id": "tee", "weight": 2, "remove": ["channel_trough"], "add": [CHANNEL_EW, {"id": "channel_trough", "at": [0.5, 0.0], "anchor": "wall:n"}]},
   {"id": "vaulted", "weight": 1, "add": [{"id": "pillar", "at": [0.92, 0.08]}, {"id": "pillar", "at": [0.08, 0.92]}]}],
  "A junction chamber where channels cross under a brick dome: a grate at the crossing, the street name cut over one way."))

B.append(bp("sewer_cistern", ["cistern"], ["room"], True, {"w": [13, 16], "d": [14, 18], "h": [5, 8]},
  [S_MAIN, W_WAY],
  [{"id": "cistern_lip", "at": [0.25, 0.32]}, {"id": "cistern_lip", "at": [0.5, 0.32]}, {"id": "cistern_lip", "at": [0.75, 0.32]},
   {"id": "pool", "at": [0.3, 0.0], "anchor": "wall:n"}, {"id": "pool", "at": [0.7, 0.0], "anchor": "wall:n"}, {"id": "outfall_pipe", "at": [0.5, 0.0], "anchor": "wall:n"},
   {"id": "valve_wheel", "at": [1.0, 0.6], "facing": "w", "anchor": "wall:e"}, {"id": "lantern_post", "at": [0.9, 0.9]}],
  [{"at": [0.9, 0.9], "kind": "lantern", "h": 2.0}, {"at": [0.5, 0.15], "kind": "water_shimmer", "h": 0.0}],
  [AXIS], [{"at": [0.5, 0.32], "kind": "low"}], [[0.5, 0.85], [0.2, 0.55], [0.8, 0.55]], [{"at": [0.06, 0.15], "kind": "in_water"}],
  [{"at": [0.5, 0.15], "kind": "cistern_floor"}], [{"at": [0.0, 0.3], "kind": "water_marks"}],
  ch(flood={"water": 1.2, "remove": ["lantern_post"]}, occ=occ(beasts={"add": [{"id": "nest", "at": [0.2, 0.75]}], "remove": ["lantern_post"]})),
  [{"id": "low_lip", "weight": 3}, {"id": "stepped", "weight": 1, "add": [{"id": "stair_flight", "at": [0.0, 0.15], "facing": "n", "anchor": "wall:w"}]}],
  "A cistern: a stone lip across the room holds back a dark pool under the far wall; a valve on the side, a walkway in front."))

B.append(bp("sewer_outfall", ["outfall"], ["room"], True, {"w": [14, 17], "d": [15, 19], "h": [6, 9]},
  [S_MAIN, {"side": "e", "at": 0.65, "w": 2.2}],
  [{"id": "sewer_gate", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "channel_trough", "at": [0.5, 0.45]}, {"id": "outfall_pipe", "at": [0.2, 0.0], "anchor": "wall:n"},
   {"id": "outfall_pipe", "at": [0.8, 0.0], "anchor": "wall:n"}, {"id": "walkway_rail", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"},
   {"id": "mooring_post", "at": [0.88, 0.2]}, {"id": "silt_bank", "at": [0.25, 0.75]}],
  [{"at": [0.5, 0.02], "kind": "river_daylight", "h": 3.0}], [AXIS], [{"at": [0.06, 0.4], "kind": "low"}],
  [[0.5, 0.85], [0.3, 0.3], [0.7, 0.3]], [{"at": [0.94, 0.06], "kind": "by_gate"}], [{"at": [0.25, 0.75], "kind": "in_silt"}],
  [{"at": [0.5, 0.0], "kind": "gate_lock"}, {"at": [0.88, 0.2], "kind": "rope_marks"}],
  ch(flood={"water": 1.0, "remove": ["silt_bank"]}, occ=occ(smugglers={"add": [{"id": "skiff", "at": [0.5, 0.15]}, {"id": "crate_stack", "at": "wall"}, {"id": "lantern_post", "at": [0.15, 0.85]}]})),
  [{"id": "gated", "weight": 3}, {"id": "gate_broken", "weight": 1, "remove": ["sewer_gate"], "add": [{"id": "rubble", "at": "wall"}]}],
  "The outfall: the channels end in a grille at the river, daylight through the bars, pipe mouths either side; a walkway along one wall."))

B.append(bp("sewer_maintenance", ["maintenance_room", "tool_store"], ["room", "side"], True, {"w": [12, 15], "d": [12, 15], "h": [3.5, 5]},
  [S_MAIN, E_WAY],
  [{"id": "workbench", "at": [0.4, 0.0], "anchor": "wall:n"}, {"id": "tool_rack", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"},
   {"id": "tool_rack", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"}, {"id": "barrel", "at": [0.9, 0.08]}, {"id": "crate", "at": [0.75, 0.06]},
   {"id": "ladder", "at": [1.0, 0.85], "facing": "w", "anchor": "wall:e"}, {"id": "lantern_post", "at": [0.06, 0.9]}],
  [{"at": [0.06, 0.9], "kind": "lantern", "h": 2.0}], [AXIS], [{"at": [0.75, 0.06], "kind": "low"}],
  [[0.5, 0.85], [0.5, 0.3], [0.3, 0.6]], [{"at": [0.94, 0.2], "kind": "behind_barrel"}], [{"at": [0.4, 0.06], "kind": "bench"}, {"at": [0.06, 0.3], "kind": "tools"}],
  [{"at": [0.4, 0.0], "kind": "work_orders"}],
  ch(occ=occ(smugglers={"add": [{"id": "crate_stack", "at": "wall"}, {"id": "table", "at": "wall"}]}, vermin={"add": [{"id": "bone_midden", "at": "wall"}]})),
  [{"id": "plain", "weight": 3}, {"id": "stocked", "weight": 1, "add": [{"id": "crate", "at": "wall"}, {"id": "sack_pile", "at": "wall"}]}],
  "The works' maintenance room: a bench, racks of rods and shovels, a ladder to a street hatch; work orders pinned over the bench."))

B.append(bp("sewer_overflow", ["overflow_chamber", "storm_drain"], ["room"], True, {"w": [14, 17], "d": [15, 19], "h": [6, 10]},
  [S_MAIN, {"side": "n", "at": 0.3, "w": 3.0}, W_WAY],
  [{"id": "weir", "at": [0.75, 0.3]}, {"id": "channel_trough", "at": [0.75, 0.55]}, {"id": "outfall_pipe", "at": [0.75, 0.0], "anchor": "wall:n"},
   {"id": "drain_grate", "at": [0.3, 0.5]}, {"id": "drain_grate", "at": [0.3, 0.75]}, {"id": "walkway_rail", "at": [1.0, 0.75], "facing": "w", "anchor": "wall:e"},
   {"id": "lantern_post", "at": [0.06, 0.85]}],
  [{"at": [0.06, 0.85], "kind": "lantern", "h": 2.0}, {"at": [0.3, 0.5], "kind": "storm_grate_light", "h": 8.0}],
  [AXIS, [[0.0, 0.5], [1.0, 0.5]]], [{"at": [0.75, 0.3], "kind": "low"}], [[0.5, 0.85], [0.3, 0.3], [0.6, 0.6]], [{"at": [0.9, 0.12], "kind": "behind_weir"}],
  [{"at": [0.3, 0.75], "kind": "washed_in"}], [{"at": [0.75, 0.0], "kind": "flood_marks"}],
  ch(flood={"water": 1.5, "remove": ["lantern_post"]}, occ=occ(cult={"add": [{"id": "ritual_circle", "at": [0.3, 0.6]}, {"id": "candles", "at": [0.3, 0.4]}, {"id": "idol", "at": "wall"}]})),
  [{"id": "one_weir", "weight": 3}, {"id": "storm_mouth", "weight": 1, "add": [{"id": "outfall_pipe", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "silt_bank", "at": [0.3, 0.3]}]}],
  "The overflow chamber: a weir across one side, storm water pours down through a grate in the vault and over the weir into the channel."))

B.append(bp("sewer_silt_trap", ["silt_trap"], ["side"], False, {"w": [6, 8], "d": [6, 8], "h": [3.2, 4.2]},
  [{"side": "s", "at": 0.5, "w": 2.2, "main": True}],
  [{"id": "silt_bank", "at": [0.5, 0.25]}, {"id": "drain_grate", "at": [0.5, 0.6]}, {"id": "tool_rack", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}],
  [{"at": [0.95, 0.5], "kind": "glow_moss", "h": 1.0}], [AXIS], [{"at": [0.25, 0.97], "kind": "high"}], [[0.5, 0.75], [0.6, 0.35]], [{"at": [0.85, 0.15], "kind": "under_silt"}],
  [{"at": [0.5, 0.25], "kind": "in_silt"}], [{"at": [0.5, 0.25], "kind": "drag_marks"}],
  ch(occ=occ(vermin={"add": [{"id": "egg_clutch", "at": "wall"}]}, beasts={"add": [{"id": "web_mass", "at": "wall"}]}, smugglers={"add": [{"id": "sack_pile", "at": "wall"}]})),
  [{"id": "plain", "weight": 3}, {"id": "deep", "weight": 1, "add": [{"id": "silt_bank", "at": [0.5, 0.55]}], "remove": ["drain_grate"]}],
  "A silt trap: a side pit where the sewer drops its mud and what it carries; people lose things here."))

B.append(bp("sewer_smugglers_cache", ["smugglers_cache"], ["reward"], False, {"w": [8, 10], "d": [8, 10], "h": [3.2, 4.5]},
  [{"side": "s", "at": 0.5, "w": 2.2, "main": True}],
  [{"id": "crate_stack", "at": [0.07, 0.08]}, {"id": "crate_stack", "at": [0.21, 0.08]}, {"id": "barrel", "at": [0.92, 0.08]}, {"id": "barrel", "at": [0.92, 0.2]},
   {"id": "chest", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "sack_pile", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"}, {"id": "lantern_post", "at": [0.9, 0.7]}],
  [{"at": [0.9, 0.7], "kind": "lantern", "h": 2.0}], [AXIS], [{"at": [0.14, 0.08], "kind": "high"}], [[0.5, 0.8], [0.5, 0.4]], [{"at": [0.3, 0.2], "kind": "behind_crates"}],
  [{"at": [0.5, 0.08], "kind": "chest"}, {"at": [0.14, 0.15], "kind": "crates"}], [{"at": [0.5, 0.0], "kind": "tally_marks"}],
  ch(occ=occ(smugglers={"add": [{"id": "bedroll", "at": [0.4, 0.5]}, {"id": "table", "at": [1.0, 0.45], "facing": "w", "anchor": "wall:e"}]},
             beasts={"add": [{"id": "web_mass", "at": "wall"}]})),
  [{"id": "stocked", "weight": 3}, {"id": "strongbox", "weight": 1, "add": [{"id": "strongbox", "at": [0.7, 0.0], "anchor": "wall:n"}]}],
  "A smugglers' cache: crates and casks with the duty unpaid, a chest of takings against the far wall."))

B.append(bp("sewer_keepers_room", ["sluice_keepers_room", "keepers_bunkroom"], ["key", "side"], True, {"w": [12, 15], "d": [12, 15], "h": [3.5, 5]},
  [S_MAIN, W_WAY],
  [{"id": "desk", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "chair", "at": [0.5, 0.12]}, {"id": "cot", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"},
   {"id": "map_table", "at": [1.0, 0.65], "facing": "w", "anchor": "wall:e"}, {"id": "tally_board", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"},
   {"id": "chest", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}, {"id": "hearth", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "lantern_post", "at": [0.8, 0.06]}],
  [{"at": [0.2, 0.05], "kind": "hearth", "h": 0.8}, {"at": [0.8, 0.06], "kind": "lantern", "h": 2.0}],
  [AXIS], [{"at": [0.92, 0.65], "kind": "low"}], [[0.5, 0.85], [0.5, 0.35], [0.3, 0.55]], [{"at": [0.94, 0.94], "kind": "corner"}],
  [{"at": [0.06, 0.2], "kind": "key_board"}, {"at": [0.07, 0.8], "kind": "chest"}], [{"at": [0.92, 0.65], "kind": "sluice_plan"}, {"at": [0.5, 0.04], "kind": "log_book"}],
  ch(occ=occ(smugglers={"add": [{"id": "crate", "at": "wall"}, {"id": "lantern_post", "at": "wall"}]})),
  [{"id": "keeper", "weight": 3}, {"id": "two_keepers", "weight": 1, "add": [{"id": "cot", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"}], "remove": ["map_table"]}],
  "The sluice keepers' room: a hearth, a cot, the log book on the desk, the plan of the gates on the table, the keys on their board."))

B.append(bp("sewer_sluice_gate", ["sluice_gate"], ["lever"], True, {"w": [12, 15], "d": [12, 15], "h": [5, 8]},
  [S_MAIN, E_WAY],
  [{"id": "sluice", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "channel_trough", "at": [0.5, 0.35]}, {"id": "valve_wheel", "at": [0.25, 0.0], "anchor": "wall:n"},
   {"id": "valve_wheel", "at": [0.75, 0.0], "anchor": "wall:n"}, {"id": "winch", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"},
   {"id": "counterweight", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"}, {"id": "walkway_rail", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}],
  [{"at": [0.0, 0.85], "kind": "sconce", "h": 2.0}], [AXIS], [{"at": [0.06, 0.6], "kind": "low"}],
  [[0.5, 0.85], [0.3, 0.4], [0.7, 0.4]], [{"at": [0.94, 0.06], "kind": "by_gate"}], [{"at": [0.25, 0.06], "kind": "wheel_key"}],
  [{"at": [0.5, 0.0], "kind": "gate_numbers"}],
  ch(flood={"water": 1.0}, occ=occ(vermin={"add": [{"id": "bone_midden", "at": "wall"}]})),
  [{"id": "wheels", "weight": 3}, {"id": "seized", "weight": 1, "add": [{"id": "silt_bank", "at": [0.5, 0.1]}, {"id": "rubble", "at": [0.85, 0.85]}]}],
  "A sluice gate room: the gate in the far wall on a winch and counterweight, two wheels to free it, the channel running out from under it."))

B.append(bp("sewer_great_cistern", ["great_cistern"], ["boss"], True, {"w": [22, 26], "d": [24, 30], "h": [8, 14]},
  [{"side": "s", "at": 0.5, "w": 3.5, "main": True}, {"side": "n", "at": 0.5, "w": 3.0, "optional": True}],
  [{"id": "pillar", "at": [0.08, 0.5], "repeat": {"along": "v", "n": [4, 5], "span": 0.8}}, {"id": "pillar", "at": [0.92, 0.5], "repeat": {"along": "v", "n": [4, 5], "span": 0.8}},
   {"id": "pillar", "at": [0.3, 0.06]}, {"id": "pillar", "at": [0.7, 0.06]},
   {"id": "pool", "at": [0.35, 0.45]}, {"id": "pool", "at": [0.65, 0.45]}, {"id": "pool", "at": [0.5, 0.6]}, {"id": "channel_trough", "at": [0.5, 0.85], "facing": "e"},
   {"id": "outfall_pipe", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "outfall_pipe", "at": [1.0, 0.75], "facing": "w", "anchor": "wall:e"}],
  [{"at": [0.5, 0.5], "kind": "water_shimmer", "h": 0.0}, {"at": [0.5, 0.06], "kind": "shaft_light", "h": 12.0}],
  [AXIS, [[0.0, 0.5], [1.0, 0.5]]], [{"at": [0.08, 0.5], "kind": "high"}, {"at": [0.92, 0.5], "kind": "high"}, {"at": [0.3, 0.06], "kind": "high"}],
  [[0.5, 0.3], [0.25, 0.55], [0.75, 0.55], [0.5, 0.75]], [{"at": [0.04, 0.3], "kind": "behind_pillar"}, {"at": [0.5, 0.5], "kind": "under_water"}],
  [{"at": [0.5, 0.06], "kind": "ledge"}, {"at": [0.5, 0.5], "kind": "cistern_floor"}], [{"at": [0.0, 0.25], "kind": "builders_plate"}],
  ch(flood={"water": 1.5, "remove": []},
     occ=occ(vermin={"add": [{"id": "rat_heap", "at": [0.5, 0.1]}, {"id": "bone_midden", "at": "wall"}, {"id": "loot_pile", "at": "wall"}]},
             beasts={"add": [{"id": "nest", "at": [0.5, 0.2]}, {"id": "bone_midden", "at": "wall"}]})),
  [{"id": "colonnaded", "weight": 3}, {"id": "fallen_vault", "weight": 1, "add": [{"id": "rubble_heap", "at": "wall"}, {"id": "collapsed_beam", "at": [0.75, 0.2], "facing": "e"}]}],
  "The great cistern: a vast vault on rows of columns down both sides, water standing across the floor, pipes pouring in; the one big room under the city.",
  stretch=1.2))

B.append(bp("sewer_crypt_breach", ["old_crypt_breach"], ["secret"], False, {"w": [6, 8], "d": [6, 8], "h": [3.2, 4.5]},
  [{"side": "s", "at": 0.5, "w": 2.0, "main": True}],
  [{"id": "rubble", "at": [0.2, 0.85]}, {"id": "sarcophagus", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "niche_wall", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
   {"id": "bones_named", "at": [0.8, 0.3]}, {"id": "candles", "at": [0.25, 0.1]}],
  [{"at": [0.25, 0.1], "kind": "candles", "h": 0.5}], [AXIS], [{"at": [0.5, 0.1], "kind": "low"}], [[0.5, 0.75], [0.65, 0.45]], [{"at": [0.85, 0.85], "kind": "corner"}],
  [{"at": [0.5, 0.2], "kind": "sarcophagus"}, {"at": [0.06, 0.5], "kind": "niche"}], [{"at": [0.5, 0.0], "kind": "older_names"}, {"at": [0.2, 0.85], "kind": "broken_brick"}],
  ch(occ=occ(cult={"add": [{"id": "candles", "at": [0.5, 0.5]}, {"id": "offering_bowl", "at": [0.75, 0.6]}]}, beasts={"add": [{"id": "web_mass", "at": "wall"}]},
             vermin={"add": [{"id": "egg_clutch", "at": "wall"}]},
             smugglers={"add": [{"id": "sack_pile", "at": "wall"}]})),
  [{"id": "plain", "weight": 3}, {"id": "two_tombs", "weight": 1, "add": [{"id": "sarcophagus", "at": [1.0, 0.5], "anchor": "wall:e"}]}],
  "Where the sewer diggers broke into an older crypt: a hole in the brick, a tomb and a wall of niches, names older than the city."))

B.append(bp("sewer_ladder_shaft", ["ladder_up", "deep_drain"], ["stair_up", "stair_down"], True, {"w": [10, 13], "d": [10, 13], "h": [6, 12]},
  [S_MAIN, W_WAY],
  [{"id": "ladder", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "trapdoor", "at": [0.8, 0.15]}, {"id": "channel_trough", "at": [0.85, 0.55]},
   {"id": "drain_grate", "at": [0.85, 0.2]}, {"id": "winch", "at": [0.2, 0.0], "anchor": "wall:n"}],
  [{"at": [0.5, 0.05], "kind": "shaft_light", "h": 8.0}], [AXIS, [[0.5, 0.1], [0.5, 0.0]]], [{"at": [0.2, 0.05], "kind": "low"}],
  [[0.5, 0.85], [0.5, 0.2], [0.3, 0.5]], [{"at": [0.94, 0.94], "kind": "corner"}], [{"at": [0.8, 0.2], "kind": "drop"}],
  [{"at": [0.5, 0.0], "kind": "rung_marks"}],
  ch(),
  [{"id": "ladder", "weight": 3}, {"id": "stair", "weight": 1, "remove": ["ladder"], "add": [{"id": "stair_flight", "at": [0.0, 0.3], "facing": "n", "anchor": "wall:w"}]}],
  "A shaft between sewer levels: iron rungs up the wall, a drain grate over the drop to the deeper drains, a winch for the keepers' buckets."))

B.append(bp("sewer_rat_court", ["rat_court"], ["set_piece"], True, {"w": [18, 22], "d": [18, 22], "h": [5, 8]},
  [{"side": "s", "at": 0.5, "w": 3.0, "main": True}, {"side": "e", "at": 0.6, "w": 2.2}, {"side": "w", "at": 0.4, "w": 2.2}],
  [{"id": "rat_heap", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "bone_midden", "at": [0.15, 0.0], "anchor": "wall:n"}, {"id": "bone_midden", "at": [0.85, 0.0], "anchor": "wall:n"},
   {"id": "loot_pile", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "loot_pile", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"},
   {"id": "channel_trough", "at": [0.5, 0.6], "facing": "e"}, {"id": "egg_clutch", "at": [0.06, 0.88]}, {"id": "pillar", "at": [0.25, 0.3]}, {"id": "pillar", "at": [0.75, 0.3]},
   {"id": "candles", "at": [0.38, 0.06]}],
  [{"at": [0.38, 0.06], "kind": "stolen_candles", "h": 1.2}, {"at": [0.94, 0.9], "kind": "glow_moss", "h": 1.0}],
  [AXIS, [[0.0, 0.6], [1.0, 0.6]]], [{"at": [0.25, 0.3], "kind": "high"}, {"at": [0.75, 0.3], "kind": "high"}],
  [[0.5, 0.8], [0.5, 0.3], [0.2, 0.55], [0.8, 0.55]], [{"at": [0.3, 0.25], "kind": "behind_pillar"}, {"at": [0.06, 0.6], "kind": "burrow"}],
  [{"at": [0.5, 0.12], "kind": "rat_hoard"}, {"at": [0.08, 0.2], "kind": "loot"}], [{"at": [0.5, 0.0], "kind": "crown_of_rings"}],
  ch(occ=occ(vermin={"add": [{"id": "bone_midden", "at": "wall"}, {"id": "nest", "at": [0.8, 0.8]}]})),
  [{"id": "court", "weight": 3}, {"id": "drowned_court", "weight": 1, "add": [{"id": "pool", "at": [0.5, 0.75]}], "remove": ["candles"]}],
  "The rat court: a heap of gnawed refuse built into a throne against the far wall, middens and stolen shine to either side, a channel across the floor."))

B.append(bp("sewer_smugglers_dock", ["smugglers_dock"], ["set_piece"], True, {"w": [18, 22], "d": [20, 26], "h": [6, 9]},
  [{"side": "s", "at": 0.6, "w": 3.0, "main": True}, {"side": "e", "at": 0.5, "w": 2.2}, {"side": "w", "at": 0.15, "w": 3.0}],
  [{"id": "dock_basin", "at": [0.0, 0.55], "anchor": "wall:w"}, {"id": "skiff", "at": [0.08, 0.4]}, {"id": "skiff", "at": [0.08, 0.7]},
   {"id": "mooring_post", "at": [0.3, 0.35]}, {"id": "mooring_post", "at": [0.3, 0.75]}, {"id": "crate_stack", "at": [0.95, 0.06]},
   {"id": "crate_stack", "at": [0.89, 0.06]}, {"id": "crate", "at": [0.95, 0.14]}, {"id": "barrel_rack", "at": [1.0, 0.8], "facing": "w", "anchor": "wall:e"},
   {"id": "winch", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "lantern_post", "at": [0.35, 0.55]}, {"id": "table", "at": [0.7, 0.0], "anchor": "wall:n"}],
  [{"at": [0.35, 0.55], "kind": "lantern", "h": 2.0}, {"at": [0.0, 0.15], "kind": "river_daylight", "h": 2.0}],
  [AXIS, [[0.0, 0.15], [1.0, 0.5]]], [{"at": [0.95, 0.06], "kind": "high"}, {"at": [0.08, 0.4], "kind": "low"}],
  [[0.6, 0.85], [0.6, 0.3], [0.4, 0.15], [0.8, 0.55]], [{"at": [0.85, 0.12], "kind": "behind_crates"}, {"at": [0.1, 0.55], "kind": "in_boat"}],
  [{"at": [0.7, 0.06], "kind": "ledger_table"}, {"at": [0.9, 0.2], "kind": "crates"}], [{"at": [0.7, 0.0], "kind": "manifest"}, {"at": [0.3, 0.35], "kind": "rope_marks"}],
  ch(flood={"water": 1.0, "remove": ["crate"]}),
  [{"id": "two_boats", "weight": 3}, {"id": "loading", "weight": 1, "remove": ["skiff"], "add": [{"id": "skiff", "at": [0.08, 0.55]}, {"id": "sack_pile", "at": "wall"}]}],
  "The smugglers' dock: a basin of river water along one wall where skiffs tie up, crates of contraband stacked at the far end, a winch to haul them up."))

doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": KIND,
  "programme": {"built_for": "a city's works, to carry its water and filth to the river",
    "rooms": [
      {"purpose": "street_grate", "count": [1, 1], "zone": "entry", "roles": ["entrance"], "required": True},
      {"purpose": "channel_junction", "count": [2, 12], "zone": "any", "roles": ["junction"], "required": True},
      {"purpose": "silt_trap", "count": [0, 6], "zone": "any", "roles": ["side"]},
      {"purpose": "storm_drain", "count": [0, 2], "zone": "entry", "roles": ["room"]},
      {"purpose": "maintenance_room", "count": [0, 2], "zone": "entry", "roles": ["room"]},
      {"purpose": "tool_store", "count": [0, 2], "zone": "entry", "roles": ["side"]},
      {"purpose": "sluice_keepers_room", "count": [0, 1], "zone": "mid", "roles": ["key"]},
      {"purpose": "keepers_bunkroom", "count": [0, 1], "zone": "mid", "roles": ["side"]},
      {"purpose": "sluice_gate", "count": [0, 3], "zone": "any", "roles": ["lever"]},
      {"purpose": "cistern", "count": [1, 4], "zone": "any", "roles": ["room"]},
      {"purpose": "overflow_chamber", "count": [0, 2], "zone": "mid", "roles": ["room"]},
      {"purpose": "outfall", "count": [0, 1], "zone": "deep", "roles": ["room"]},
      {"purpose": "smugglers_dock", "count": [0, 1], "zone": "deep", "roles": ["set_piece"]},
      {"purpose": "smugglers_cache", "count": [0, 3], "zone": "any", "roles": ["reward"]},
      {"purpose": "rat_court", "count": [0, 1], "zone": "mid", "roles": ["set_piece"]},
      {"purpose": "old_crypt_breach", "count": [0, 3], "zone": "any", "roles": ["secret"]},
      {"purpose": "ladder_up", "count": [0, 1], "zone": "entry", "roles": ["stair_up"]},
      {"purpose": "deep_drain", "count": [0, 1], "zone": "deep", "roles": ["stair_down"]},
      {"purpose": "great_cistern", "count": [1, 1], "zone": "deep", "roles": ["boss"], "required": True}],
    "near": [["maintenance_room", "street_grate"], ["tool_store", "maintenance_room"], ["keepers_bunkroom", "sluice_keepers_room"],
             ["sluice_gate", "sluice_keepers_room"], ["silt_trap", "channel_junction"], ["cistern", "channel_junction"],
             ["overflow_chamber", "cistern"], ["storm_drain", "street_grate"], ["outfall", "overflow_chamber"],
             ["smugglers_cache", "smugglers_dock"], ["smugglers_dock", "outfall"], ["sluice_gate", "great_cistern"]],
    "far": [["smugglers_cache", "street_grate"], ["old_crypt_breach", "street_grate"], ["outfall", "street_grate"],
            ["rat_court", "sluice_keepers_room"], ["smugglers_dock", "sluice_keepers_room"]],
    "reuse": {"vermin": {"great_cistern": "rat_kings_court", "silt_trap": "nest", "maintenance_room": "nest", "channel_junction": "runs"},
              "smugglers": {"maintenance_room": "stash_room", "outfall": "landing", "sluice_keepers_room": "lookout", "smugglers_cache": "stash", "channel_junction": "toll_point"},
              "cult": {"old_crypt_breach": "shrine", "overflow_chamber": "rite_hall"},
              "beasts": {"cistern": "lair", "storm_drain": "den", "great_cistern": "lair"}}},
  "props": PROPS,
  "blueprints": B}
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(doc), sys.stdout, indent=1)
print()
