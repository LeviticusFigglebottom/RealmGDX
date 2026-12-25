"""Authoring source of data/themes/fantasy/dungeons/blueprints/lava_depth.json (run: python3 -I -B this.py > out).

A lava depth was formed, not built: a magma chamber cooled into basalt halls round a living core. Forgefolk followed
the heat down and cut forges, cooling halls and a slag shrine into it; then the fire woke. Heat, basalt ledges you look
down from at the magma, fire-bridges across it, the caldera at the bottom.
"""
import glob, json, math, os, sys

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


ROOM = ([9, 12], [9, 12], [3.5, 6.0])    # a fight room: the generator's 9 to 11.75 m box
HOLLOW = ([9, 14], [9, 14], [4.0, 6.0])  # a basalt hollow on the magma: stretched as far as the generator goes


bp("lava_smoking_vent", ["smoking_vent"], ["entrance"], ROOM,
   [ent("s", 0.5, 2.6, main=True), ent("n", 0.5, 2.4), ent("w", 0.3, 1.4, optional=True)],
   [{"id": "stair_flight", "at": [1.0, 0.5], "facing": "n", "anchor": "wall:e"}, {"id": "lava_vent", "at": [0.08, 0.08], "min_side": 11.0},
    {"id": "ash_drift", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w"}, {"id": "lava_crust", "at": [0.2, 0.2]},
    {"id": "basalt_column", "at": [0.07, 1.0], "anchor": "wall:s", "min_side": 11.0}],
   [{"at": [0.08, 0.08], "kind": "vent_glow", "h": 0.5}, {"at": [0.5, 0.0], "kind": "smoke_daylight", "h": 5.5}],
   [[0.5, 0.85], [0.45, 0.3], [0.25, 0.55]], [{"at": [0.1, 0.7], "kind": "ash_buried"}],
   ch(), [{"id": "cut_stair", "weight": 3}, {"id": "chain_down", "weight": 1, "remove": ["stair_flight"], "add": [{"id": "ladder", "at": [0.92, 0.5]}]}],
   "A vent where smoke and heat climb to the surface: steps cut down one wall by the forgefolk, the rock warm underfoot, a crust of cooled lava where a vent opens when the hollow is wide.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]]], ambush=[{"at": [0.1, 0.9], "kind": "behind_column"}],
   clue=[{"at": [1.0, 0.15], "kind": "forge_mark"}])

bp("lava_magma_bridge", ["magma_hall", "fire_bridge"], ["hall", "junction"], HOLLOW,
   [ent("s", 0.5, 3.0, main=True), ent("n", 0.5, 3.0), ent("e", 0.8, 2.2), ent("w", 0.8, 2.2)],
   [{"id": "lava_reach", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "lava_reach", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"},
    {"id": "bridge_deck", "at": [0.5, 0.35]},
    {"id": "basalt_column", "at": [0.0, 0.6], "anchor": "wall:w", "min_side": 12.0}, {"id": "basalt_column", "at": [1.0, 0.6], "anchor": "wall:e", "min_side": 12.0},
    {"id": "fire_bowl", "at": [0.42, 0.6]}, {"id": "fire_bowl", "at": [0.6, 0.2]}],
   [{"at": [0.15, 0.3], "kind": "magma", "h": 0.0}, {"at": [0.85, 0.3], "kind": "magma", "h": 0.0},
    {"at": [0.42, 0.6], "kind": "fire_bowl", "h": 1.0}, {"at": [0.6, 0.2], "kind": "fire_bowl", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.6], [0.5, 0.1], [0.2, 0.8], [0.8, 0.8]], [{"at": [0.5, 0.32], "kind": "bridge_wreck"}],
   ch(flood={"water": 0.2, "remove": ["fire_bowl"], "add": [{"id": "obsidian_spire", "at": "wall"}, {"id": "ash_drift", "at": "wall"}]},
      occ={"goblins": {"add": [{"id": "sack_pile", "at": "wall"}, {"id": "hearth_fire", "at": [0.5, 0.85]}]}}),
   [{"id": "stone_bridge", "weight": 3}, {"id": "chain_bridge", "weight": 2, "add": [{"id": "chains", "at": [0.45, 0.2]}, {"id": "chains", "at": [0.55, 0.45]}]},
    {"id": "cracked", "weight": 1, "add": [{"id": "rubble", "at": [0.24, 1.0], "anchor": "wall:s"}]}],
   "A stone bridge the forgefolk threw across the magma, fire bowls along it, magma glowing to either side. Mostly magma: not a room to fight in.",
   fight=False, sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.8], [1.0, 0.8]]],
   cover=[{"at": [0.04, 0.6], "kind": "high"}, {"at": [0.96, 0.6], "kind": "high"}],
   ambush=[{"at": [0.15, 0.3], "kind": "out_of_magma"}, {"at": [0.85, 0.3], "kind": "out_of_magma"}],
   clue=[{"at": [0.6, 0.2], "kind": "bridge_runes"}])

bp("lava_magma_shore", ["magma_hall", "basalt_ledge"], ["hall", "room"], HOLLOW,
   [ent("s", 0.5, 3.0, main=True), ent("e", 0.75, 2.4), ent("w", 0.75, 2.4)],
   [{"id": "lava_crust", "at": [0.3, 0.17]}, {"id": "lava_crust", "at": [0.7, 0.17]},
    {"id": "lava_lake", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 12.0},
    {"id": "chasm_rail", "at": [0.5, 0.17], "min_side": 13.0},
    {"id": "basalt_column", "at": [0.0, 0.1], "anchor": "wall:w", "min_side": 10.5}, {"id": "basalt_column", "at": [1.0, 0.1], "anchor": "wall:e", "min_side": 10.5},
    {"id": "basalt_column", "at": [0.0, 0.4], "anchor": "wall:w", "min_side": 10.5}, {"id": "basalt_column", "at": [1.0, 0.4], "anchor": "wall:e", "min_side": 10.5},
    {"id": "lava_vent", "at": [0.15, 1.0], "anchor": "wall:s", "min_side": 11.5}],
   [{"at": [0.5, 0.05], "kind": "magma", "h": 0.0}, {"at": [0.15, 0.95], "kind": "vent_glow", "h": 0.5}],
   [[0.5, 0.85], [0.3, 0.6], [0.7, 0.6]], [{"at": [0.5, 0.55], "kind": "edge_cairn"}, {"at": [0.9, 0.2], "kind": "column_cache"}],
   ch(), [{"id": "columns", "weight": 3}, {"id": "fallen_columns", "weight": 1, "remove": ["basalt_column"], "add": [{"id": "rubble_heap", "at": "wall"}]}],
   "A basalt shore along the magma: crusted lava at the edge (the living magma itself along the far wall when the hall is wide), columns down both walls, room to fight on the black rock.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.75], [1.0, 0.75]]],
   cover=[{"at": [0.06, 0.4], "kind": "high"}, {"at": [0.94, 0.4], "kind": "high"}, {"at": [0.5, 0.17], "kind": "low"}],
   ambush=[{"at": [0.06, 0.25], "kind": "behind_column"}], clue=[{"at": [0.0, 0.7], "kind": "heat_glyph"}])

bp("lava_basalt_ledge", ["basalt_ledge", "overlook"], ["room", "side"], ([9, 14], [9, 13], [4.0, 6.0]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.6, 2.0), ent("w", 0.6, 1.4, optional=True)],
   [{"id": "lava_drop", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "chasm_rail", "at": [0.3, 0.37]}, {"id": "chasm_rail", "at": [0.7, 0.37]},
    {"id": "basalt_column", "at": [0.0, 0.75], "anchor": "wall:w"}, {"id": "obsidian_spire", "at": [1.0, 0.8], "anchor": "wall:e"}],
   [{"at": [0.5, 0.0], "kind": "magma_below", "h": -6.0}],
   [[0.5, 0.85], [0.3, 0.55], [0.7, 0.55]], [{"at": [0.85, 0.8], "kind": "glass_shard"}],
   ch(), [{"id": "railed", "weight": 2}, {"id": "bare_edge", "weight": 2, "remove": ["chasm_rail"]},
          {"id": "columned", "weight": 1, "add": [{"id": "basalt_column", "at": "wall"}, {"id": "basalt_column", "at": "wall"}]}],
   "A basalt ledge over the magma: an old forgefolk rail along the edge and the glow coming up from below. The drop is half the room: not a room to fight in.",
   fight=False, sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.1, 0.4], [0.9, 0.4]]], cover=[{"at": [0.3, 0.4], "kind": "low"}],
   ambush=[{"at": [0.05, 0.85], "kind": "behind_column"}], clue=[{"at": [0.0, 0.5], "kind": "scorch"}])

bp("lava_cooling_hall", ["cooling_hall", "smelter"], ["room"], ([9, 13], [9, 12], [3.5, 6.0]),
   [ent("s", 0.5, 2.6, main=True), ent("n", 0.5, 2.2), ent("e", 0.35, 1.6)],
   [{"id": "lava_ingot_rack", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w", "repeat": {"along": "v", "n": [2, 3], "span": 0.6}, "min_side": 9.5},
    {"id": "quench_trough", "at": [1.0, 0.7], "facing": "w", "anchor": "wall:e", "min_side": 9.5},
    {"id": "lava_channel", "at": [0.25, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 10.5},
    {"id": "cart", "at": [1.0, 0.88], "anchor": "wall:e", "min_side": 10.5}, {"id": "fire_bowl", "at": [0.8, 0.0], "anchor": "wall:n"},
    {"id": "ash_drift", "at": [0.3, 1.0], "facing": "n", "anchor": "wall:s"}],
   [{"at": [0.25, 0.05], "kind": "magma_channel", "h": 0.0}, {"at": [0.8, 0.05], "kind": "fire_bowl", "h": 1.0}],
   [[0.5, 0.85], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.08, 0.5], "kind": "ingot"}, {"at": [0.9, 0.85], "kind": "cart"}],
   ch(), [{"id": "racks", "weight": 3}, {"id": "moulds", "weight": 2, "add": [{"id": "workbench", "at": "wall"}, {"id": "anvil", "at": "wall"}]}],
   "Where the forgefolk ran metal off into moulds and cooled it: ingot racks down one wall, a quench trough, a channel of magma feeding the far end.",
   fight=True, cover=[{"at": [0.94, 0.88], "kind": "low"}], ambush=[{"at": [0.95, 0.1], "kind": "corner"}],
   clue=[{"at": [0.0, 0.2], "kind": "ingot_stamp"}])

bp("lava_obsidian_cave", ["obsidian_cave"], ["room"], ROOM,
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.7, 1.8), ent("w", 0.4, 1.4, optional=True)],
   [{"id": "obsidian_spire", "at": [0.06, 0.0], "anchor": "wall:n", "min_side": 10.5}, {"id": "obsidian_spire", "at": [0.94, 0.0], "anchor": "wall:n", "min_side": 10.5},
    {"id": "obsidian_spire", "at": [1.0, 0.6], "anchor": "wall:e", "min_side": 11.0}, {"id": "obsidian_spire", "at": [0.06, 1.0], "anchor": "wall:s", "min_side": 11.0},
    {"id": "crystal_cluster", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "lava_vent", "at": [1.0, 0.9], "anchor": "wall:e", "min_side": 11.5}],
   [{"at": [0.94, 0.9], "kind": "vent_glow", "h": 0.5}, {"at": [0.2, 0.04], "kind": "glass_glint", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.35], [0.3, 0.6]], [{"at": [0.2, 0.15], "kind": "glass"}],
   ch(), [{"id": "spires", "weight": 3}, {"id": "glass_floor", "weight": 1, "add": [{"id": "obsidian_spire", "at": "wall"}]}],
   "A cave of black volcanic glass: spires of obsidian round the walls, every surface throwing back your light.",
   fight=True, cover=[{"at": [0.06, 0.06], "kind": "high"}, {"at": [0.95, 0.6], "kind": "high"}],
   ambush=[{"at": [0.95, 0.4], "kind": "behind_spire"}], clue=[{"at": [0.0, 0.5], "kind": "reflection"}])

bp("lava_slag_heap", ["slag_heap"], ["room"], (ROOM[0], ROOM[1], [3.5, 5.0]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.5, 2.0)],
   [{"id": "lava_slag_mound", "at": [0.15, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 11.0},
    {"id": "lava_slag_mound", "at": [0.85, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 11.0},
    {"id": "lava_slag_mound", "at": [0.0, 0.85], "facing": "e", "anchor": "wall:w", "min_side": 12.0},
    {"id": "rails", "at": [0.8, 0.6]}, {"id": "ash_drift", "at": [0.3, 0.1]},
    {"id": "cart", "at": [1.0, 0.3], "anchor": "wall:e", "min_side": 10.5}, {"id": "tool_rack", "at": [1.0, 0.85], "facing": "w", "anchor": "wall:e"}],
   [{"at": [0.4, 0.05], "kind": "slag_glow", "h": 0.5}],
   [[0.5, 0.85], [0.45, 0.45], [0.8, 0.5]], [{"at": [0.2, 0.12], "kind": "slag_dig"}, {"at": [0.85, 0.3], "kind": "cart"}],
   ch(occ={"goblins": {"add": [{"id": "sack_pile", "at": "wall"}, {"id": "workbench", "at": "wall"}]}}),
   [{"id": "tipped", "weight": 3}, {"id": "still_hot", "weight": 1, "add": [{"id": "lava_vent", "at": "wall"}]}],
   "Where the forgefolk tipped their slag: glassy heaps against the walls, rails and a cart to bring more.",
   fight=True, cover=[{"at": [0.15, 0.08], "kind": "low"}, {"at": [0.9, 0.3], "kind": "low"}],
   ambush=[{"at": [0.1, 0.15], "kind": "behind_heap"}], clue=[{"at": [0.6, 0.1], "kind": "discard"}])

bp("lava_vent_chamber", ["vent_chamber"], ["room"], ROOM,
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.5, 2.0), ent("e", 0.3, 1.4)],
   [{"id": "lava_vent", "at": [0.08, 0.0], "anchor": "wall:n", "min_side": 10.5}, {"id": "lava_vent", "at": [1.0, 0.65], "anchor": "wall:e", "min_side": 11.5},
    {"id": "lava_vent", "at": [0.0, 0.7], "anchor": "wall:w", "min_side": 11.5},
    {"id": "basalt_column", "at": [0.94, 0.0], "anchor": "wall:n", "min_side": 10.5}, {"id": "ash_drift", "at": [0.25, 1.0], "facing": "n", "anchor": "wall:s"},
    {"id": "lava_crust", "at": [0.25, 0.3]}, {"id": "lava_crust", "at": [0.75, 0.65]}],
   [{"at": [0.08, 0.08], "kind": "vent", "h": 0.5}, {"at": [0.92, 0.65], "kind": "vent", "h": 0.5}, {"at": [0.08, 0.7], "kind": "vent", "h": 0.5}],
   [[0.5, 0.8], [0.5, 0.25], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.8, 0.85], "kind": "scorched_body"}],
   ch(), [{"id": "three_vents", "weight": 3}, {"id": "geyser", "weight": 1, "add": [{"id": "pressure_plate", "at": [0.5, 0.5]}]}],
   "A chamber where the floor breathes fire: vents round the walls (cracked crust where they have not yet opened), the air shimmering.",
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

bp("lava_slag_shrine", ["slag_shrine"], ["key", "room"], ROOM,
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.7, 1.4, optional=True)],
   [{"id": "shrine_niche", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "lava_slag_idol", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 11.0},
    {"id": "fire_bowl", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "fire_bowl", "at": [0.8, 0.0], "anchor": "wall:n"},
    {"id": "offering_bowl", "at": [0.5, 0.15]},
    {"id": "anvil", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"}, {"id": "anvil", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"}],
   [{"at": [0.2, 0.05], "kind": "fire_bowl", "h": 1.0}, {"at": [0.8, 0.05], "kind": "fire_bowl", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.3]], [{"at": [0.5, 0.18], "kind": "offering"}, {"at": [0.08, 0.48], "kind": "anvil"}],
   ch(occ={"cult": {"add": [{"id": "ritual_circle", "at": [0.5, 0.55]}, {"id": "altar", "at": "wall"}]}}),
   [{"id": "idol", "weight": 3}, {"id": "cracked_idol", "weight": 1, "add": [{"id": "rubble", "at": "wall"}]}],
   "The forgefolk's shrine to the fire under the mountain: a niche (an idol of fused slag in it where the rock is wide), fire bowls, two anvils where vows were struck. The key to the sluice hangs from the idol.",
   fight=True, cover=[{"at": [0.04, 0.4], "kind": "low"}, {"at": [0.96, 0.4], "kind": "low"}],
   ambush=[{"at": [0.1, 0.1], "kind": "corner"}], clue=[{"at": [0.5, 0.0], "kind": "idol_runes"}])

bp("lava_stone_sluice", ["sluice_of_stone"], ["lever"], ROOM,
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.15, 2.0)],
   [{"id": "lava_channel", "at": [0.55, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 10.5},
    {"id": "sluice", "at": [0.85, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "winch", "at": [1.0, 0.45], "facing": "w", "anchor": "wall:e", "min_side": 10.0},
    {"id": "counterweight", "at": [0.0, 0.55], "anchor": "wall:w", "min_side": 10.5},
    {"id": "lever", "at": [0.94, 0.75]}, {"id": "chains", "at": [0.35, 0.04]}],
   [{"at": [0.55, 0.05], "kind": "magma_channel", "h": 0.0}],
   [[0.5, 0.85], [0.5, 0.35]], [{"at": [0.9, 0.75], "kind": "lever"}],
   ch(), [{"id": "gate", "weight": 3}, {"id": "jammed", "weight": 1, "add": [{"id": "rubble", "at": "wall"}]}],
   "A stone gate in a magma channel, raised and dropped by a lever and a counterweight: shut it and the flow turns aside.",
   fight=True, ambush=[{"at": [0.94, 0.9], "kind": "corner"}], clue=[{"at": [0.85, 0.0], "kind": "flow_marks"}])

bp("lava_caldera", ["caldera"], ["boss"], ([13, 17], [13, 18], [5.0, 6.0]),
   [ent("s", 0.5, 4.0, main=True), ent("e", 0.7, 2.2, optional=True)],
   [{"id": "lava_crust", "at": [0.35, 0.12]}, {"id": "lava_crust", "at": [0.65, 0.12]},
    {"id": "lava_lake", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 16.0},
    {"id": "basalt_column", "at": [0.0, 0.3], "anchor": "wall:w", "min_side": 14.5}, {"id": "basalt_column", "at": [1.0, 0.3], "anchor": "wall:e", "min_side": 14.5},
    {"id": "lava_vent", "at": [0.06, 1.0], "anchor": "wall:s", "min_side": 15.5}, {"id": "lava_vent", "at": [0.94, 1.0], "anchor": "wall:s", "min_side": 15.5},
    {"id": "obsidian_spire", "at": [0.06, 0.0], "anchor": "wall:n", "min_side": 14.5}, {"id": "obsidian_spire", "at": [0.94, 0.0], "anchor": "wall:n", "min_side": 14.5}],
   [{"at": [0.5, 0.08], "kind": "magma", "h": 0.0}, {"at": [0.06, 0.94], "kind": "vent", "h": 0.5}, {"at": [0.94, 0.94], "kind": "vent", "h": 0.5}],
   [[0.5, 0.7], [0.25, 0.55], [0.75, 0.55]], [{"at": [0.5, 0.55], "kind": "rim_hoard"}, {"at": [0.12, 0.3], "kind": "column_foot"}],
   ch(occ={"cult": {"add": [{"id": "ritual_circle", "at": [0.5, 0.7]}, {"id": "altar", "at": "wall"}]}}),
   [{"id": "caldera", "weight": 3}, {"id": "islands", "weight": 1, "add": [{"id": "lava_crust", "at": [0.4, 0.3]}, {"id": "lava_crust", "at": [0.6, 0.35]}]}],
   "The caldera at the bottom of everything: crusted magma under the far wall (the living magma there when the caldera is wide), a rim of black rock wide enough to fight the thing that rises from it.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.1]]], cover=[{"at": [0.04, 0.3], "kind": "high"}, {"at": [0.96, 0.3], "kind": "high"}],
   ambush=[{"at": [0.5, 0.1], "kind": "out_of_magma"}], clue=[{"at": [0.06, 0.06], "kind": "spire_runes"}])

bp("lava_glass_cave", ["glass_cave"], ["secret"], ([7, 10], [7, 10], [3.5, 5.0]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "crystal_cluster", "at": [0.08, 0.1]}, {"id": "crystal_cluster", "at": [0.92, 0.5]}, {"id": "obsidian_spire", "at": [0.9, 0.1]},
    {"id": "chest", "at": [0.0, 0.55], "facing": "e", "anchor": "wall:w"}],
   [{"at": [0.08, 0.1], "kind": "glass_glow", "h": 1.0}, {"at": [0.92, 0.5], "kind": "glass_glow", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.35]], [{"at": [0.1, 0.55], "kind": "chest"}, {"at": [0.5, 0.1], "kind": "glass_heart"}],
   ch(), [{"id": "glass", "weight": 2}, {"id": "geode", "weight": 1, "add": [{"id": "crystal_cluster", "at": "wall"}]}],
   "A bubble in the rock lined with glass, hidden behind a thin crust that rings hollow when you knock.",
   clue=[{"at": [0.5, 0.0], "kind": "hollow_wall"}])

bp("lava_ledge_stair", ["upper_ledge", "lower_vent"], ["stair_up", "stair_down"], ([9, 12], [9, 14], [4.0, 6.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.75, 2.4)],
   [{"id": "stair_flight", "at": [0.75, 0.45], "facing": "n"}, {"id": "lava_drop", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
    {"id": "chasm_rail", "at": [0.36, 0.5], "facing": "e"}, {"id": "fire_bowl", "at": [1.0, 0.9], "anchor": "wall:e"}],
   [{"at": [0.95, 0.9], "kind": "fire_bowl", "h": 1.0}, {"at": [0.1, 0.5], "kind": "magma_below", "h": -6.0}],
   [[0.6, 0.85], [0.75, 0.15]], [{"at": [0.9, 0.6], "kind": "pack"}],
   ch(), [{"id": "cut_steps", "weight": 3}, {"id": "chain_ladder", "weight": 1, "remove": ["stair_flight"], "add": [{"id": "ladder", "at": [0.9, 0.3]}]}],
   "Steps cut down a basalt wall from one ledge to the next, the magma glowing in the drop beside them.",
   sight=[[[0.6, 1.0], [0.0, 0.5]]], ambush=[{"at": [0.9, 0.05], "kind": "top_of_steps"}])

bp("lava_fall", ["lava_fall"], ["set_piece"], HOLLOW,
   [ent("s", 0.5, 3.0, main=True), ent("e", 0.75, 2.2), ent("w", 0.75, 2.2)],
   [{"id": "lava_curtain", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "lava_crust", "at": [0.5, 0.17]},
    {"id": "lava_lake", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 12.0},
    {"id": "basalt_column", "at": [0.0, 0.1], "anchor": "wall:w", "min_side": 12.0}, {"id": "basalt_column", "at": [1.0, 0.1], "anchor": "wall:e", "min_side": 12.0},
    {"id": "obsidian_spire", "at": [0.0, 0.5], "anchor": "wall:w", "min_side": 10.5}, {"id": "obsidian_spire", "at": [1.0, 0.5], "anchor": "wall:e", "min_side": 10.5}],
   [{"at": [0.5, 0.05], "kind": "lava_fall", "h": 4.0}],
   [[0.5, 0.85], [0.3, 0.65], [0.7, 0.65]], [{"at": [0.12, 0.25], "kind": "column_foot"}],
   ch(), [{"id": "fall", "weight": 3}, {"id": "crusted", "weight": 1, "add": [{"id": "lava_crust", "at": [0.3, 0.3]}]}],
   "Lava pouring out of a crack high in the far wall into a glowing pool under it: the heat stops you at the door, and the light is the brightest in the depths.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.06, 0.1], "kind": "high"}, {"at": [0.94, 0.1], "kind": "high"}],
   ambush=[{"at": [0.04, 0.5], "kind": "behind_spire"}], clue=[{"at": [0.0, 0.3], "kind": "heat_glyph"}])

bp("lava_ancient_forge", ["ancient_forge"], ["set_piece", "room"], HOLLOW,
   [ent("s", 0.5, 3.0, main=True), ent("e", 0.4, 2.2), ent("w", 0.4, 2.2)],
   [{"id": "forge", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 11.5},
    {"id": "lava_channel", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w", "min_side": 10.5},
    {"id": "bellows", "at": [0.78, 0.0], "anchor": "wall:n"}, {"id": "anvil", "at": [0.22, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "statue", "at": [0.1, 1.0], "anchor": "wall:s", "min_side": 10.5}, {"id": "statue", "at": [0.9, 1.0], "anchor": "wall:s", "min_side": 10.5},
    {"id": "quench_trough", "at": [1.0, 0.1], "facing": "w", "anchor": "wall:e", "min_side": 10.0},
    {"id": "weapon_rack", "at": [0.0, 0.15], "facing": "e", "anchor": "wall:w"},
    {"id": "tool_rack", "at": [1.0, 0.65], "facing": "w", "anchor": "wall:e", "min_side": 10.0}],
   [{"at": [0.5, 0.04], "kind": "forge_fire", "h": 1.2}, {"at": [0.04, 0.7], "kind": "magma_channel", "h": 0.0}],
   [[0.5, 0.85], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.22, 0.12], "kind": "anvil"}, {"at": [0.08, 0.15], "kind": "rack"}],
   ch(occ={"goblins": {"add": [{"id": "sack_pile", "at": "wall"}, {"id": "workbench", "at": "wall"}], "remove": ["statue"]},
           "elementals": {"add": [{"id": "lava_vent", "at": "wall"}], "remove": ["bellows"]}}),
   [{"id": "great_forge", "weight": 3}, {"id": "two_anvils", "weight": 2, "add": [{"id": "anvil", "at": [0.32, 0.0], "facing": "s", "anchor": "wall:n"}]}],
   "The forgefolk's great forge, still hot from the magma channel that feeds it: bellows, anvils, racks of tools and arms, their smith-heroes in stone by the door.",
   fight=True, cover=[{"at": [0.1, 0.94], "kind": "high"}, {"at": [0.9, 0.94], "kind": "high"}, {"at": [0.22, 0.05], "kind": "low"}],
   ambush=[{"at": [0.95, 0.9], "kind": "behind_statue"}], clue=[{"at": [0.5, 0.0], "kind": "forge_runes"}])

bp("lava_quench_cistern", ["quench_cistern"], ["side", "room"], ([9, 12], [9, 12], [4.0, 6.0]),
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
    "lava_lake": {"size": [8.0, 2.0, 0.0], "blocks": True, "cover": "", "light": True, "climb": False},
    "lava_drop": {"size": [9.0, 3.0, 0.0], "blocks": True, "cover": "", "light": True, "climb": False},
    "lava_reach": {"size": [5.0, 3.0, 0.0], "blocks": True, "cover": "", "light": True, "climb": False},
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
  "programme": {"built_for": "the heat of the deep rock, with forges cut round a living core, until the fire woke",
  "wild_origin": "The rock cooled here into halls of basalt round a living core, and the fire in it is awake",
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

def fit_wall_adds(doc):
    """Fight and boss rooms keep a clear disc and a clear square at their middle (B04, B10, B11): a blocking prop
    that goes to a free wall slot ("at": "wall") in a change or variant comes only once the room's smaller side
    leaves room for it, side >= clear + 2 x its depth (sets "min_side" unless the placement has one)."""
    base = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "data", "themes", "fantasy", "dungeons")
    vocab = {}
    for p in [os.path.join(base, "props.json")] + sorted(glob.glob(os.path.join(base, "blueprints", "*.json"))):
        with open(p, encoding="utf-8") as f:
            vocab.update(json.load(f).get("props", {}))   # the game merges every file's props
    vocab.update(doc["props"])
    for bp in doc["blueprints"]:
        bp["change"] = json.loads(json.dumps(bp["change"]))   # the change blocks are shared between blueprints
        bp["variants"] = json.loads(json.dumps(bp["variants"]))
        boss = "boss" in bp["roles"]
        if not (bp.get("fight") or boss):
            continue
        clear = 12.0 if boss else 8.0
        adds = [p for v in bp["variants"] for p in v.get("add", [])]
        for k, c in bp["change"].items():
            if isinstance(c, dict):
                for blk in (c.values() if k == "occupant" else [c]):
                    if isinstance(blk, dict):
                        adds += blk.get("add", [])
        for p in adds:
            rec = vocab[p.get("prop", p.get("id"))]
            if p.get("at") != "wall" or "min_side" in p or not p.get("blocks", rec["blocks"]):
                continue
            depth = math.ceil(float(rec["size"][1]) * 4.0 - 1e-6) / 4.0   # on the validator's 0.25 m grid
            side = clear + 2.0 * depth
            if side > min(bp["size"]["w"][0], bp["size"]["d"][0]):
                p["min_side"] = side
    return doc


sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(fit_wall_adds(doc)), sys.stdout, indent=1)
print()
