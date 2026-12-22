"""Authoring source of data/themes/fantasy/dungeons/blueprints/lava_depth.json (run: python3 -I -B this.py > out).

A lava depth was formed, not built: a magma chamber cooled into basalt halls round a living core. Forgefolk followed
the heat down and cut forges, cooling halls and a slag shrine into it; then the fire woke. Heat, basalt ledges you look
down from at the magma, fire-bridges across it, the caldera at the bottom.
"""
import json, sys

KIND = "lava_depth"


def ent(side, at=0.5, w=2.0, main=False, optional=False):
    e = {"side": side, "at": at, "w": w}
    if main:
        e["main"] = True
    if optional:
        e["optional"] = True
    return e


ELEM = {"add": [{"id": "lava_vent", "at": "wall"}], "remove": ["torch_sconce", "lantern_post"]}
CULT = {"add": [{"id": "ritual_circle", "at": [0.5, 0.6]}, {"id": "fire_bowl", "at": "wall"}]}
BEASTS = {"add": [{"id": "egg_clutch", "at": "wall"}], "remove": ["lantern_post"]}
GOBLINS = {"add": [{"id": "sack_pile", "at": "wall"}, {"id": "campfire", "at": "wall"}]}


def ch(age=None, flood=None, fire=None, occ=None):
    o = {"elementals": ELEM, "cult": CULT, "beasts": BEASTS, "goblins": GOBLINS}
    o.update(occ or {})
    return {"age": age or {"remove": ["torch_sconce", "lantern_post"], "add": [{"id": "ash_drift", "at": "wall"}, {"id": "rubble", "at": "wall"}]},
            "flood": flood or {"water": 0.2, "remove": ["fire_bowl", "brazier", "campfire"], "add": [{"id": "obsidian_spire", "at": "wall"}]},
            "fire": fire or {"char": True, "remove": ["sack_pile", "banner", "tapestry"], "add": [{"id": "ash_drift", "at": "wall"}]},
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


bp("lava_smoking_vent", ["smoking_vent"], ["entrance"], ([13, 17], [13, 17], [8.0, 14.0]),
   [ent("s", 0.5, 2.6, main=True), ent("n", 0.5, 2.4), ent("w", 0.3, 1.4, optional=True)],
   [{"id": "stair_flight", "at": [1.0, 0.5], "facing": "n", "anchor": "wall:e"}, {"id": "lava_vent", "at": [0.08, 0.08]},
    {"id": "ash_drift", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w"}, {"id": "basalt_column", "at": [0.05, 0.94]}],
   [{"at": [0.08, 0.08], "kind": "vent_glow", "h": 0.5}, {"at": [0.5, 0.0], "kind": "smoke_daylight", "h": 12.0}],
   [[0.5, 0.85], [0.45, 0.3], [0.25, 0.55]], [{"at": [0.1, 0.7], "kind": "ash_buried"}],
   ch(), [{"id": "cut_stair", "weight": 3}, {"id": "chain_down", "weight": 1, "remove": ["stair_flight"], "add": [{"id": "ladder", "at": [0.92, 0.5]}]}],
   "A vent smoking up to the surface, a stair cut down its hot side by the forgefolk, the first glow of the deep below.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]]], ambush=[{"at": [0.1, 0.9], "kind": "behind_column"}],
   clue=[{"at": [1.0, 0.15], "kind": "forge_mark"}])

bp("lava_magma_bridge", ["magma_hall", "fire_bridge"], ["hall", "junction"], ([30, 38], [30, 38], [14.0, 22.0]),
   [ent("s", 0.5, 3.5, main=True), ent("n", 0.5, 3.0), ent("e", 0.8, 2.2), ent("w", 0.8, 2.2)],
   [{"id": "lava_lake", "at": [0.0, 0.32], "facing": "s", "anchor": "wall:w"}, {"id": "lava_lake", "at": [1.0, 0.32], "facing": "s", "anchor": "wall:e"},
    {"id": "bridge_deck", "at": [0.5, 0.32]}, {"id": "basalt_column", "at": [0.04, 0.7]}, {"id": "basalt_column", "at": [0.96, 0.7]},
    {"id": "fire_bowl", "at": [0.42, 0.6]}, {"id": "fire_bowl", "at": [0.58, 0.04]}],
   [{"at": [0.25, 0.3], "kind": "magma", "h": 0.0}, {"at": [0.75, 0.3], "kind": "magma", "h": 0.0},
    {"at": [0.42, 0.6], "kind": "fire_bowl", "h": 1.0}, {"at": [0.58, 0.04], "kind": "fire_bowl", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.6], [0.5, 0.1], [0.2, 0.8], [0.8, 0.8]], [{"at": [0.5, 0.32], "kind": "bridge_wreck"}],
   ch(flood={"water": 0.2, "remove": ["fire_bowl"], "add": [{"id": "obsidian_spire", "at": "wall"}, {"id": "ash_drift", "at": "wall"}]}),
   [{"id": "stone_bridge", "weight": 3}, {"id": "chain_bridge", "weight": 2, "add": [{"id": "chains", "at": [0.45, 0.2]}, {"id": "chains", "at": [0.55, 0.45]}]},
    {"id": "cracked", "weight": 1, "add": [{"id": "rubble", "at": [0.5, 0.55]}]}],
   "The magma hall: two lakes of molten rock either side of a forgefolk bridge on a basalt neck, the heat shimmering the far door.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.8], [1.0, 0.8]]],
   cover=[{"at": [0.04, 0.7], "kind": "high"}, {"at": [0.96, 0.7], "kind": "high"}],
   ambush=[{"at": [0.25, 0.3], "kind": "out_of_magma"}, {"at": [0.75, 0.3], "kind": "out_of_magma"}],
   clue=[{"at": [0.58, 0.04], "kind": "bridge_runes"}])

bp("lava_magma_shore", ["magma_hall", "basalt_ledge"], ["hall", "room"], ([28, 36], [28, 36], [14.0, 20.0]),
   [ent("s", 0.5, 3.5, main=True), ent("e", 0.75, 2.4), ent("w", 0.75, 2.4)],
   [{"id": "lava_lake", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "basalt_column", "at": [0.06, 0.1]}, {"id": "basalt_column", "at": [0.94, 0.1]}, {"id": "basalt_column", "at": [0.06, 0.4]},
    {"id": "basalt_column", "at": [0.94, 0.4]}, {"id": "lava_vent", "at": [0.2, 0.92]}, {"id": "chasm_rail", "at": [0.5, 0.45]}],
   [{"at": [0.5, 0.2], "kind": "magma", "h": 0.0}, {"at": [0.2, 0.92], "kind": "vent_glow", "h": 0.5}],
   [[0.5, 0.85], [0.3, 0.6], [0.7, 0.6]], [{"at": [0.5, 0.55], "kind": "edge_cairn"}, {"at": [0.94, 0.2], "kind": "column_cache"}],
   ch(), [{"id": "columns", "weight": 3}, {"id": "fallen_columns", "weight": 1, "remove": ["basalt_column"], "add": [{"id": "rubble_heap", "at": "wall"}]}],
   "A shore of black basalt columns along a magma lake under the far wall; a forgefolk rail at the edge, the heat a wall of its own.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.75], [1.0, 0.75]]],
   cover=[{"at": [0.06, 0.4], "kind": "high"}, {"at": [0.94, 0.4], "kind": "high"}, {"at": [0.5, 0.45], "kind": "low"}],
   ambush=[{"at": [0.06, 0.25], "kind": "behind_column"}], clue=[{"at": [0.0, 0.7], "kind": "heat_glyph"}])

bp("lava_basalt_ledge", ["basalt_ledge", "overlook"], ["room", "side"], ([14, 20], [13, 16], [6.0, 10.0]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.6, 2.0), ent("w", 0.6, 1.4, optional=True)],
   [{"id": "lava_drop", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "chasm_rail", "at": [0.3, 0.25]}, {"id": "chasm_rail", "at": [0.7, 0.25]},
    {"id": "basalt_column", "at": [0.06, 0.9]}, {"id": "obsidian_spire", "at": [0.94, 0.9]}],
   [{"at": [0.5, 0.0], "kind": "magma_below", "h": -6.0}],
   [[0.5, 0.85], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.9, 0.8], "kind": "glass_shard"}],
   ch(), [{"id": "railed", "weight": 2}, {"id": "bare_edge", "weight": 2, "remove": ["chasm_rail"]},
          {"id": "columned", "weight": 1, "add": [{"id": "basalt_column", "at": "wall"}, {"id": "basalt_column", "at": "wall"}]}],
   "A basalt ledge hanging over the magma: you look down at the bridge you will have to cross, and the things on it.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.1, 0.25], [0.9, 0.25]]], cover=[{"at": [0.3, 0.25], "kind": "low"}],
   ambush=[{"at": [0.05, 0.85], "kind": "behind_column"}], clue=[{"at": [0.0, 0.5], "kind": "scorch"}])

bp("lava_cooling_hall", ["cooling_hall", "smelter"], ["room"], ([16, 22], [14, 18], [6.0, 9.0]),
   [ent("s", 0.5, 2.6, main=True), ent("n", 0.5, 2.2), ent("e", 0.35, 1.6)],
   [{"id": "lava_ingot_rack", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w", "repeat": {"along": "v", "n": [2, 3], "span": 0.6}},
    {"id": "quench_trough", "at": [1.0, 0.7], "facing": "w", "anchor": "wall:e"}, {"id": "lava_channel", "at": [0.25, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "cart", "at": [0.94, 0.9]}, {"id": "fire_bowl", "at": [0.75, 0.05]}],
   [{"at": [0.25, 0.05], "kind": "magma_channel", "h": 0.0}, {"at": [0.75, 0.05], "kind": "fire_bowl", "h": 1.0}],
   [[0.5, 0.85], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.08, 0.5], "kind": "ingot"}, {"at": [0.92, 0.9], "kind": "cart"}],
   ch(), [{"id": "racks", "weight": 3}, {"id": "moulds", "weight": 2, "add": [{"id": "workbench", "at": "wall"}, {"id": "anvil", "at": "wall"}]}],
   "Where the forgefolk ran the melt into moulds along a channel and stacked the cooling ingots; a trough to quench the hot ones.",
   fight=True, cover=[{"at": [0.94, 0.9], "kind": "low"}], ambush=[{"at": [0.95, 0.1], "kind": "corner"}],
   clue=[{"at": [0.0, 0.2], "kind": "ingot_stamp"}])

bp("lava_obsidian_cave", ["obsidian_cave"], ["room"], ([14, 19], [14, 19], [5.0, 9.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.7, 1.8), ent("w", 0.4, 1.4, optional=True)],
   [{"id": "obsidian_spire", "at": [0.05, 0.05]}, {"id": "obsidian_spire", "at": [0.95, 0.05]}, {"id": "obsidian_spire", "at": [0.95, 0.6]},
    {"id": "obsidian_spire", "at": [0.05, 0.92]}, {"id": "crystal_cluster", "at": [0.3, 0.04]}, {"id": "lava_vent", "at": [0.94, 0.9]}],
   [{"at": [0.94, 0.9], "kind": "vent_glow", "h": 0.5}, {"at": [0.3, 0.04], "kind": "glass_glint", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.35], [0.3, 0.6]], [{"at": [0.3, 0.12], "kind": "glass"}],
   ch(), [{"id": "spires", "weight": 3}, {"id": "glass_floor", "weight": 1, "add": [{"id": "obsidian_spire", "at": "wall"}]}],
   "Lava that cooled too fast: black glass in spires and sheets, every edge sharp, the vent light thrown back from all of it.",
   fight=True, cover=[{"at": [0.05, 0.05], "kind": "high"}, {"at": [0.95, 0.6], "kind": "high"}],
   ambush=[{"at": [0.95, 0.4], "kind": "behind_spire"}], clue=[{"at": [0.0, 0.5], "kind": "reflection"}])

bp("lava_slag_heap", ["slag_heap"], ["room"], ([15, 20], [14, 18], [5.0, 8.0]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.5, 2.0)],
   [{"id": "lava_slag_mound", "at": [0.2, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "lava_slag_mound", "at": [0.6, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "lava_slag_mound", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"}, {"id": "rails", "at": [0.8, 0.6]},
    {"id": "cart", "at": [0.8, 0.25]}, {"id": "tool_rack", "at": [1.0, 0.85], "facing": "w", "anchor": "wall:e"}],
   [{"at": [0.4, 0.05], "kind": "slag_glow", "h": 0.5}],
   [[0.5, 0.85], [0.45, 0.45], [0.8, 0.5]], [{"at": [0.2, 0.12], "kind": "slag_dig"}, {"at": [0.8, 0.25], "kind": "cart"}],
   ch(occ={"goblins": {"add": [{"id": "sack_pile", "at": "wall"}, {"id": "workbench", "at": "wall"}]}}),
   [{"id": "tipped", "weight": 3}, {"id": "still_hot", "weight": 1, "add": [{"id": "lava_vent", "at": "wall"}]}],
   "Where the forgefolk tipped their slag: heaps of it, some still warm, a cart on rails, and whatever they threw out with it.",
   fight=True, cover=[{"at": [0.2, 0.08], "kind": "low"}, {"at": [0.8, 0.25], "kind": "low"}],
   ambush=[{"at": [0.1, 0.15], "kind": "behind_heap"}], clue=[{"at": [0.6, 0.1], "kind": "discard"}])

bp("lava_vent_chamber", ["vent_chamber"], ["room"], ([14, 18], [14, 18], [6.0, 10.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.5, 2.0), ent("e", 0.3, 1.4)],
   [{"id": "lava_vent", "at": [0.08, 0.08]}, {"id": "lava_vent", "at": [0.92, 0.65]}, {"id": "lava_vent", "at": [0.08, 0.7]},
    {"id": "basalt_column", "at": [0.94, 0.06]}, {"id": "ash_drift", "at": [0.25, 1.0], "facing": "n", "anchor": "wall:s"}],
   [{"at": [0.08, 0.08], "kind": "vent", "h": 0.5}, {"at": [0.92, 0.65], "kind": "vent", "h": 0.5}, {"at": [0.08, 0.7], "kind": "vent", "h": 0.5}],
   [[0.5, 0.8], [0.5, 0.25], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.8, 0.85], "kind": "scorched_body"}],
   ch(), [{"id": "three_vents", "weight": 3}, {"id": "geyser", "weight": 1, "add": [{"id": "pressure_plate", "at": [0.5, 0.5]}]}],
   "A chamber of vents that breathe fire in turn: learn the rhythm or cross it burning.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.94, 0.06], "kind": "high"}],
   ambush=[{"at": [0.92, 0.2], "kind": "behind_column"}], clue=[{"at": [0.0, 0.4], "kind": "burn_marks"}])

bp("lava_ash_pocket", ["ash_pocket"], ["side"], ([7, 10], [7, 10], [3.0, 4.0]),
   [ent("s", 0.5, 2.0, main=True), ent("n", 0.5, 1.2, optional=True)],
   [{"id": "ash_drift", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "ash_drift", "at": [1.0, 0.6], "facing": "w", "anchor": "wall:e"},
    {"id": "bones_named", "at": [0.75, 0.2]}],
   [], [[0.5, 0.85], [0.5, 0.35]], [{"at": [0.75, 0.25], "kind": "ash_buried"}],
   ch(age={"add": [{"id": "ash_drift", "at": "wall"}]}),
   [{"id": "drifted", "weight": 2}, {"id": "cracked", "weight": 1, "add": [{"id": "rubble", "at": "wall"}]}],
   "A pocket of warm ash, ankle deep, with a shape in it that was a person.",
   clue=[{"at": [0.75, 0.2], "kind": "ash_shape"}])

bp("lava_forged_hoard", ["fire_forged_hoard"], ["reward", "secret"], ([8, 11], [8, 11], [3.5, 5.0]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "strongbox", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "weapon_rack", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"},
    {"id": "armour_stand", "at": [0.92, 0.3]}, {"id": "fire_bowl", "at": [0.25, 0.08]}],
   [{"at": [0.25, 0.08], "kind": "fire_bowl", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.4]], [{"at": [0.5, 0.12], "kind": "strongbox"}, {"at": [0.1, 0.4], "kind": "rack"}],
   ch(), [{"id": "armoury", "weight": 2}, {"id": "ingots", "weight": 2, "remove": ["armour_stand"], "add": [{"id": "lava_ingot_rack", "at": "wall"}]}],
   "The forgefolk's best work, sealed away: blades folded in the deep fire, a strongbox of fire-gold.",
   clue=[{"at": [0.5, 0.0], "kind": "smith_mark"}])

bp("lava_slag_shrine", ["slag_shrine"], ["key", "room"], ([13, 17], [14, 18], [7.0, 10.0]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.7, 1.4, optional=True)],
   [{"id": "lava_slag_idol", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "fire_bowl", "at": [0.3, 0.06]}, {"id": "fire_bowl", "at": [0.7, 0.06]},
    {"id": "offering_bowl", "at": [0.5, 0.15]}, {"id": "anvil", "at": [0.06, 0.4]}, {"id": "anvil", "at": [0.94, 0.4]}],
   [{"at": [0.3, 0.06], "kind": "fire_bowl", "h": 1.0}, {"at": [0.7, 0.06], "kind": "fire_bowl", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.3]], [{"at": [0.5, 0.18], "kind": "offering"}, {"at": [0.06, 0.48], "kind": "anvil"}],
   ch(occ={"cult": {"add": [{"id": "ritual_circle", "at": [0.5, 0.55]}, {"id": "altar", "at": "wall"}]}}),
   [{"id": "idol", "weight": 3}, {"id": "cracked_idol", "weight": 1, "add": [{"id": "rubble", "at": "wall"}]}],
   "A god poured from slag, two fire bowls at its feet, an anvil each side for oaths: the forge key hangs from its hand.",
   fight=True, cover=[{"at": [0.06, 0.4], "kind": "low"}, {"at": [0.94, 0.4], "kind": "low"}],
   ambush=[{"at": [0.1, 0.1], "kind": "corner"}], clue=[{"at": [0.5, 0.0], "kind": "idol_runes"}])

bp("lava_stone_sluice", ["sluice_of_stone"], ["lever"], ([14, 18], [13, 16], [7.0, 10.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.15, 2.0)],
   [{"id": "lava_channel", "at": [0.55, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "sluice", "at": [0.85, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "winch", "at": [1.0, 0.45], "facing": "w", "anchor": "wall:e"}, {"id": "counterweight", "at": [0.06, 0.55]},
    {"id": "lever", "at": [0.94, 0.75]}, {"id": "chains", "at": [0.35, 0.04]}],
   [{"at": [0.55, 0.05], "kind": "magma_channel", "h": 0.0}],
   [[0.5, 0.85], [0.5, 0.35]], [{"at": [0.9, 0.75], "kind": "lever"}],
   ch(), [{"id": "gate", "weight": 3}, {"id": "jammed", "weight": 1, "add": [{"id": "rubble", "at": "wall"}]}],
   "A stone gate on chains over a magma channel: drop it and the flow turns, and the fire-bridge below cools enough to cross.",
   fight=True, ambush=[{"at": [0.94, 0.9], "kind": "corner"}], clue=[{"at": [0.85, 0.0], "kind": "flow_marks"}])

bp("lava_caldera", ["caldera"], ["boss"], ([28, 36], [28, 36], [14.0, 24.0]),
   [ent("s", 0.5, 4.0, main=True), ent("e", 0.85, 2.2, optional=True)],
   [{"id": "lava_lake", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "basalt_column", "at": [0.04, 0.3]}, {"id": "basalt_column", "at": [0.96, 0.3]},
    {"id": "lava_vent", "at": [0.06, 0.94]}, {"id": "lava_vent", "at": [0.94, 0.94]},
    {"id": "obsidian_spire", "at": [0.06, 0.06]}, {"id": "obsidian_spire", "at": [0.94, 0.06]}],
   [{"at": [0.5, 0.2], "kind": "magma", "h": 0.0}, {"at": [0.06, 0.94], "kind": "vent", "h": 0.5}, {"at": [0.94, 0.94], "kind": "vent", "h": 0.5}],
   [[0.5, 0.7], [0.25, 0.55], [0.75, 0.55]], [{"at": [0.5, 0.55], "kind": "rim_hoard"}, {"at": [0.12, 0.3], "kind": "column_foot"}],
   ch(occ={"cult": {"add": [{"id": "ritual_circle", "at": [0.5, 0.7]}, {"id": "altar", "at": "wall"}]}}),
   [{"id": "caldera", "weight": 3}, {"id": "islands", "weight": 1, "add": [{"id": "lava_crust", "at": [0.4, 0.15]}, {"id": "lava_crust", "at": [0.6, 0.2]}]}],
   "The caldera: the living magma under the far wall where the wyrm comes up, a ring of basalt to fight on, vents at its back.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.1]]], cover=[{"at": [0.04, 0.3], "kind": "high"}, {"at": [0.96, 0.3], "kind": "high"}],
   ambush=[{"at": [0.5, 0.15], "kind": "out_of_magma"}], clue=[{"at": [0.06, 0.06], "kind": "spire_runes"}])

bp("lava_glass_cave", ["glass_cave"], ["secret"], ([7, 10], [7, 10], [3.5, 5.0]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "crystal_cluster", "at": [0.08, 0.1]}, {"id": "crystal_cluster", "at": [0.92, 0.5]}, {"id": "obsidian_spire", "at": [0.9, 0.1]},
    {"id": "chest", "at": [0.0, 0.55], "facing": "e", "anchor": "wall:w"}],
   [{"at": [0.08, 0.1], "kind": "glass_glow", "h": 1.0}, {"at": [0.92, 0.5], "kind": "glass_glow", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.35]], [{"at": [0.1, 0.55], "kind": "chest"}, {"at": [0.5, 0.1], "kind": "glass_heart"}],
   ch(), [{"id": "glass", "weight": 2}, {"id": "geode", "weight": 1, "add": [{"id": "crystal_cluster", "at": "wall"}]}],
   "A bubble in the rock lined with glass, hidden behind a thin crust that rings hollow when you knock.",
   clue=[{"at": [0.5, 0.0], "kind": "hollow_wall"}])

bp("lava_ledge_stair", ["upper_ledge", "lower_vent"], ["stair_up", "stair_down"], ([10, 14], [12, 16], [8.0, 12.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.75, 2.4)],
   [{"id": "stair_flight", "at": [0.75, 0.45], "facing": "n"}, {"id": "lava_drop", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
    {"id": "chasm_rail", "at": [0.36, 0.5], "facing": "e"}, {"id": "fire_bowl", "at": [0.95, 0.9]}],
   [{"at": [0.95, 0.9], "kind": "fire_bowl", "h": 1.0}, {"at": [0.1, 0.5], "kind": "magma_below", "h": -6.0}],
   [[0.6, 0.85], [0.75, 0.15]], [{"at": [0.9, 0.6], "kind": "pack"}],
   ch(), [{"id": "cut_steps", "weight": 3}, {"id": "chain_ladder", "weight": 1, "remove": ["stair_flight"], "add": [{"id": "ladder", "at": [0.9, 0.3]}]}],
   "Steps cut down a basalt cliff from one ledge tier to the next, the magma glowing up from the open side.",
   sight=[[[0.6, 1.0], [0.0, 0.5]]], ambush=[{"at": [0.9, 0.05], "kind": "top_of_steps"}])

bp("lava_fall", ["lava_fall"], ["set_piece"], ([24, 32], [22, 30], [16.0, 24.0]),
   [ent("s", 0.5, 3.5, main=True), ent("e", 0.75, 2.2), ent("w", 0.75, 2.2)],
   [{"id": "lava_curtain", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "lava_lake", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "basalt_column", "at": [0.1, 0.12]}, {"id": "basalt_column", "at": [0.9, 0.12]},
    {"id": "obsidian_spire", "at": [0.04, 0.6]}, {"id": "obsidian_spire", "at": [0.96, 0.6]}],
   [{"at": [0.5, 0.05], "kind": "lava_fall", "h": 10.0}],
   [[0.5, 0.85], [0.3, 0.65], [0.7, 0.65]], [{"at": [0.1, 0.22], "kind": "column_foot"}],
   ch(), [{"id": "fall", "weight": 3}, {"id": "crusted", "weight": 1, "add": [{"id": "lava_crust", "at": [0.3, 0.3]}]}],
   "Molten rock pouring out of a crack high in the wall into a glowing pool: the whole hall lit orange, the air too hot to breathe near it.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.1, 0.12], "kind": "high"}, {"at": [0.9, 0.12], "kind": "high"}],
   ambush=[{"at": [0.04, 0.5], "kind": "behind_spire"}], clue=[{"at": [0.0, 0.3], "kind": "heat_glyph"}])

bp("lava_ancient_forge", ["ancient_forge"], ["set_piece", "room"], ([22, 28], [20, 26], [9.0, 14.0]),
   [ent("s", 0.5, 3.0, main=True), ent("e", 0.4, 2.2), ent("w", 0.4, 2.2)],
   [{"id": "forge", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "lava_channel", "at": [0.2, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "bellows", "at": [0.7, 0.04]}, {"id": "anvil", "at": [0.5, 0.18]},
    {"id": "statue", "at": [0.05, 0.75]}, {"id": "statue", "at": [0.95, 0.75]}, {"id": "quench_trough", "at": [0.85, 0.02]},
    {"id": "weapon_rack", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "tool_rack", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}],
   [{"at": [0.5, 0.04], "kind": "forge_fire", "h": 1.2}, {"at": [0.2, 0.04], "kind": "magma_channel", "h": 0.0}],
   [[0.5, 0.85], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.5, 0.24], "kind": "anvil"}, {"at": [0.08, 0.2], "kind": "rack"}],
   ch(occ={"goblins": {"add": [{"id": "sack_pile", "at": "wall"}, {"id": "workbench", "at": "wall"}], "remove": ["statue"]},
           "elementals": {"add": [{"id": "lava_vent", "at": "wall"}], "remove": ["bellows"]}}),
   [{"id": "great_forge", "weight": 3}, {"id": "two_anvils", "weight": 2, "add": [{"id": "anvil", "at": [0.3, 0.12]}]}],
   "The forgefolk's great forge, fed by a magma channel instead of coal: an anvil before it, statues of the smith-lords watching.",
   fight=True, cover=[{"at": [0.05, 0.75], "kind": "high"}, {"at": [0.95, 0.75], "kind": "high"}, {"at": [0.5, 0.18], "kind": "low"}],
   ambush=[{"at": [0.95, 0.9], "kind": "behind_statue"}], clue=[{"at": [0.5, 0.0], "kind": "forge_runes"}])

bp("lava_quench_cistern", ["quench_cistern"], ["side", "room"], ([10, 13], [10, 13], [4.0, 6.0]),
   [ent("s", 0.5, 2.2, main=True), ent("e", 0.5, 1.4, optional=True)],
   [{"id": "cistern_lip", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "pool", "at": [0.5, 0.25]},
    {"id": "barrel", "at": [0.06, 0.5]}, {"id": "valve_wheel", "at": [0.94, 0.1]}],
   [{"at": [0.5, 0.25], "kind": "steam", "h": 0.5}],
   [[0.5, 0.85], [0.5, 0.45]], [{"at": [0.1, 0.5], "kind": "barrel"}],
   ch(flood={"water": 0.6, "remove": ["barrel"]}),
   [{"id": "cistern", "weight": 2}, {"id": "boiling", "weight": 1, "add": [{"id": "lava_vent", "at": "wall"}]}],
   "The only cool water down here, in a cistern the forgefolk filled for quenching; it steams.",
   clue=[{"at": [0.5, 0.0], "kind": "water_mark"}])

PROPS = {
    "lava_lake": {"size": [12.0, 12.0, 0.0], "blocks": True, "cover": "", "light": True, "climb": False},
    "lava_drop": {"size": [12.0, 3.0, 0.0], "blocks": True, "cover": "", "light": True, "climb": False},
    "lava_channel": {"size": [3.0, 1.2, 0.0], "blocks": True, "cover": "", "light": True, "climb": False},
    "lava_curtain": {"size": [8.0, 2.0, 16.0], "blocks": False, "cover": "", "light": True, "climb": False},
    "lava_crust": {"size": [3.0, 3.0, 0.4], "blocks": False, "cover": "", "light": False, "climb": True},
    "basalt_column": {"size": [1.2, 1.2, 6.0], "blocks": True, "cover": "high", "light": False, "climb": False},
    "obsidian_spire": {"size": [1.2, 1.2, 2.4], "blocks": True, "cover": "high", "light": False, "climb": False},
    "ash_drift": {"size": [2.4, 1.6, 0.4], "blocks": False, "cover": "", "light": False, "climb": False},
    "lava_slag_mound": {"size": [2.6, 2.2, 1.4], "blocks": True, "cover": "low", "light": False, "climb": True},
    "lava_slag_idol": {"size": [1.6, 1.4, 3.2], "blocks": True, "cover": "high", "light": False, "climb": False},
    "lava_ingot_rack": {"size": [2.0, 0.6, 1.4], "blocks": True, "cover": "low", "light": False, "climb": False},
}

doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": KIND, "props": PROPS,
  "programme": {"built_for": "formed by a magma chamber cooling into basalt halls round a living core; forgefolk followed the heat down and cut forges into it, until the fire woke",
    "rooms": [
      {"purpose": "smoking_vent", "count": [1, 1], "zone": "entry", "roles": ["entrance"], "required": True},
      {"purpose": "magma_hall", "count": [1, 2], "zone": "any", "roles": ["hall"], "required": True},
      {"purpose": "fire_bridge", "count": [0, 4], "zone": "any", "roles": ["junction"]},
      {"purpose": "basalt_ledge", "count": [1, 6], "zone": "any", "roles": ["room"], "required": True},
      {"purpose": "overlook", "count": [0, 2], "zone": "any", "roles": ["room", "side"]},
      {"purpose": "cooling_hall", "count": [0, 2], "zone": "entry", "roles": ["room"]},
      {"purpose": "smelter", "count": [0, 2], "zone": "entry", "roles": ["room"]},
      {"purpose": "obsidian_cave", "count": [0, 4], "zone": "any", "roles": ["room"]},
      {"purpose": "slag_heap", "count": [0, 2], "zone": "mid", "roles": ["room"]},
      {"purpose": "vent_chamber", "count": [0, 3], "zone": "any", "roles": ["room"]},
      {"purpose": "quench_cistern", "count": [0, 1], "zone": "entry", "roles": ["side", "room"]},
      {"purpose": "ash_pocket", "count": [0, 4], "zone": "any", "roles": ["side"]},
      {"purpose": "fire_forged_hoard", "count": [0, 3], "zone": "deep", "roles": ["reward", "secret"]},
      {"purpose": "slag_shrine", "count": [0, 1], "zone": "mid", "roles": ["key", "room"]},
      {"purpose": "sluice_of_stone", "count": [0, 2], "zone": "any", "roles": ["lever"]},
      {"purpose": "glass_cave", "count": [0, 2], "zone": "any", "roles": ["secret"]},
      {"purpose": "upper_ledge", "count": [0, 1], "zone": "entry", "roles": ["stair_up"]},
      {"purpose": "lower_vent", "count": [0, 1], "zone": "deep", "roles": ["stair_down"]},
      {"purpose": "lava_fall", "count": [0, 1], "zone": "any", "roles": ["set_piece"]},
      {"purpose": "ancient_forge", "count": [0, 1], "zone": "mid", "roles": ["set_piece", "room"]},
      {"purpose": "caldera", "count": [1, 1], "zone": "deep", "roles": ["boss"], "required": True}],
    "near": [["cooling_hall", "ancient_forge"], ["smelter", "slag_heap"], ["quench_cistern", "ancient_forge"],
             ["sluice_of_stone", "magma_hall"], ["fire_bridge", "magma_hall"], ["overlook", "magma_hall"],
             ["slag_shrine", "ancient_forge"], ["fire_forged_hoard", "caldera"]],
    "far": [["glass_cave", "smoking_vent"], ["caldera", "smoking_vent"], ["quench_cistern", "vent_chamber"]],
    "reuse": {"elementals": {"ancient_forge": "fire_heart", "cooling_hall": "ember_hall", "vent_chamber": "birthing_vent",
                             "caldera": "wyrm_bed"},
              "cult": {"slag_shrine": "fire_altar", "caldera": "sacrifice_rim", "lava_fall": "ordeal_falls"},
              "beasts": {"obsidian_cave": "lair", "ash_pocket": "nest", "basalt_ledge": "basking_ledge"},
              "goblins": {"slag_heap": "scrap_pile", "cooling_hall": "camp", "ancient_forge": "goblin_smithy"}}},
  "blueprints": B}
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(doc), sys.stdout, indent=1)
print()
