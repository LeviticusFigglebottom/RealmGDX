"""Authoring source of data/themes/fantasy/dungeons/blueprints/shared.json (run: python3 -I -B this.py > out).

Shared blueprints any kind may use (kinds ["*"]): crossings, guard posts, stores, latrines, wells, shrines, collapsed
rooms, stair halls, cisterns, caches, antechambers, rest rooms, galleries, shaft bridges, prisons, kitchens, barracks,
treasuries, lore rooms, trap corridors, puzzle chambers. Purposes are generic ids. No programme: the kinds' own
programmes take these purposes when they list them, and a pick by role falls back to them.
"""
import glob, json, math, os, sys


def ent(side, at=0.5, w=2.2, main=False, optional=False):
    e = {"side": side, "at": at, "w": w}
    if main:
        e["main"] = True
    if optional:
        e["optional"] = True
    return e


def occ(extra=None, small=False):
    o = {"*": {"add": [{"id": "bedroll", "at": "wall"}] if small else [{"id": "sack_pile", "at": "wall"}]},
         "goblins": {"add": [{"id": "bedroll", "at": "wall"}] + ([] if small else [{"id": "campfire", "at": "wall"}])},
         "cult": {"add": [{"id": "candles", "at": "wall"}, {"id": "offering_bowl", "at": "wall"}]},
         "restless_dead": {"add": [{"id": "bones_named", "at": "wall"}], "remove": ["torch_sconce", "brazier", "campfire", "candles", "lantern_post"]},
         "bandits": {"add": [{"id": "bedroll", "at": "wall"}] + ([] if small else [{"id": "crate", "at": "wall"}])},
         "vermin": {"add": [{"id": "egg_clutch", "at": "wall"}] if not small else [{"id": "bones_named", "at": "wall"}]}}
    o.update(extra or {})
    return o


def ch(age=None, flood=None, fire=None, extra=None, small=False):
    return {"age": age or {"remove": ["torch_sconce", "candles", "banner", "tapestry"], "add": [{"id": "rubble", "at": "wall"}]},
            "flood": flood or {"water": 0.4, "remove": ["torch_sconce", "candles", "brazier", "campfire"]},
            "fire": fire or {"char": True, "remove": ["tapestry", "banner", "bookcase", "scroll_rack", "bedroll", "cot"]},
            "occupant": occ(extra, small)}


B = []


def bp(id, purposes, roles, size, entrances, props, lights, patrol, loot, change, variants, doc, fight=False, sight=None,
       cover=None, ambush=None, clue=None, stretch=1.3):
    r = {"id": id, "kinds": ["*"], "purposes": purposes, "roles": roles, "fight": fight,
         "size": {"w": size[0], "d": size[1], "h": size[2]}, "mirror": True, "turn": True, "stretch": stretch,
         "entrances": entrances, "props": props, "lights": lights,
         "sight": sight or [[[0.5, 1.0], [0.5, 0.1]]], "cover": cover or [], "patrol": patrol,
         "ambush": ambush or [], "loot": loot, "clue_spots": clue or [], "change": change, "variants": variants, "doc": doc}
    B.append(r)


ROOM = ([9, 12], [9, 12], [3.5, 5.0])   # a fight room: the generator's 9 to 11.75 m box
SMALL_AGE = {"remove": ["torch_sconce", "candles"], "add": [{"id": "bones_named", "at": "wall"}]}

# ---------------------------------------------------------------- ways
bp("shared_corridor_crossing", ["crossing"], ["junction"], ([6, 9], [6, 9], [3.0, 4.5]),
   [ent("s", 0.5, 3.0, main=True), ent("n", 0.5, 3.0), ent("e", 0.5, 2.2), ent("w", 0.5, 2.2)],
   [{"id": "torch_sconce", "at": [0.02, 0.12]}, {"id": "torch_sconce", "at": [0.98, 0.88]}, {"id": "drain_grate", "at": [0.5, 0.5]}],
   [{"at": [0.02, 0.12], "kind": "sconce", "h": 2.0}, {"at": [0.98, 0.88], "kind": "sconce", "h": 2.0}],
   [[0.5, 0.5], [0.5, 0.85], [0.15, 0.5]], [],
   ch(age=SMALL_AGE, small=True), [{"id": "plain", "weight": 3}, {"id": "pillar_corners", "weight": 1, "add": [{"id": "pillar", "at": [0.1, 0.1]}, {"id": "pillar", "at": [0.9, 0.9]}]}],
   "Four ways meeting under two sconces; a grate in the middle for the wet.",
   sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.5], [1.0, 0.5]]], ambush=[{"at": [0.12, 0.12], "kind": "corner"}],
   clue=[{"at": [0.0, 0.85], "kind": "waymark"}])

bp("shared_corridor_bend", ["bend", "crossing"], ["junction", "side"], ([6, 9], [6, 9], [3.0, 4.0]),
   [ent("s", 0.5, 3.0, main=True), ent("e", 0.4, 2.2)],
   [{"id": "torch_sconce", "at": [0.02, 0.5]}, {"id": "rubble", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}],
   [{"at": [0.02, 0.5], "kind": "sconce", "h": 2.0}],
   [[0.5, 0.8], [0.6, 0.4]], [{"at": [0.15, 0.25], "kind": "dropped"}],
   ch(age=SMALL_AGE, small=True), [{"id": "plain", "weight": 3}, {"id": "niche", "weight": 1, "add": [{"id": "shrine_niche", "at": [0.5, 0.0], "anchor": "wall:n"}]}],
   "The way turns; whatever waits round the corner hears you first.",
   sight=[[[0.5, 1.0], [0.5, 0.3]], [[0.4, 0.4], [1.0, 0.4]]], ambush=[{"at": [0.85, 0.15], "kind": "round_corner"}])

bp("shared_tee_junction", ["crossing", "waymark_hall"], ["junction"], ([7, 10], [7, 10], [3.5, 5.0]),
   [ent("s", 0.5, 3.0, main=True), ent("e", 0.5, 2.2), ent("w", 0.5, 2.2)],
   [{"id": "statue", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "torch_sconce", "at": [0.25, 0.02]}, {"id": "torch_sconce", "at": [0.75, 0.02]}],
   [{"at": [0.25, 0.02], "kind": "sconce", "h": 2.0}, {"at": [0.75, 0.02], "kind": "sconce", "h": 2.0}],
   [[0.5, 0.75], [0.2, 0.5], [0.8, 0.5]], [],
   ch(age=SMALL_AGE, small=True), [{"id": "statue", "weight": 2}, {"id": "relief", "weight": 2, "remove": ["statue"], "add": [{"id": "carved_relief", "at": [0.5, 0.0], "anchor": "wall:n"}]}],
   "A T where the way splits, a statue on the far wall pointing nowhere useful.",
   sight=[[[0.0, 0.5], [1.0, 0.5]]], ambush=[{"at": [0.3, 0.12], "kind": "behind_statue"}],
   clue=[{"at": [0.5, 0.0], "kind": "inscription"}])

bp("shared_trap_corridor", ["trap_corridor"], ["junction", "side"], ([4, 5], [9, 14], [3.0, 4.0]),
   [ent("s", 0.5, 2.2, main=True), ent("n", 0.5, 2.2)],
   [{"id": "pressure_plate", "at": [0.5, 0.3]}, {"id": "pressure_plate", "at": [0.5, 0.55]}, {"id": "pressure_plate", "at": [0.5, 0.75]},
    {"id": "murder_hole", "at": [0.5, 0.42]}, {"id": "torch_sconce", "at": [0.05, 0.9]}],
   [{"at": [0.05, 0.9], "kind": "sconce", "h": 2.0}],
   [[0.5, 0.9], [0.5, 0.1]], [{"at": [0.5, 0.05], "kind": "previous_victim"}],
   ch(age=SMALL_AGE, small=True), [{"id": "plates", "weight": 3}, {"id": "blades", "weight": 1, "add": [{"id": "chains", "at": [0.1, 0.5]}]}],
   "A long straight corridor with flagstones that sit a finger proud: count them, or get shot from the walls.",
   sight=[[[0.5, 1.0], [0.5, 0.0]]], ambush=[], clue=[{"at": [0.0, 0.3], "kind": "dart_holes"}, {"at": [0.5, 0.05], "kind": "skeleton"}])

bp("shared_secret_passage", ["secret_passage"], ["secret", "junction"], ([3, 4], [8, 12], [3.0, 3.2]),
   [ent("s", 0.5, 2.0, main=True), ent("n", 0.5, 1.4)],
   [{"id": "chains", "at": [0.1, 0.5]}, {"id": "candles", "at": [0.8, 0.2]}],
   [{"at": [0.8, 0.2], "kind": "candle_stub", "h": 0.3}],
   [[0.5, 0.85], [0.5, 0.15]], [{"at": [0.5, 0.5], "kind": "dropped_purse"}],
   ch(age=SMALL_AGE, small=True), [{"id": "plain", "weight": 2}, {"id": "spyhole", "weight": 1, "add": [{"id": "murder_hole", "at": [0.5, 0.3]}]}],
   "A passage behind the walls, narrow and dusty, footprints in the dust that are not yours.",
   sight=[[[0.5, 1.0], [0.5, 0.0]]], clue=[{"at": [0.5, 0.7], "kind": "footprints"}])

bp("shared_shaft_bridge", ["shaft_bridge"], ["junction", "room"], ([9, 13], [9, 13], [4.0, 6.0]),
   [ent("s", 0.5, 2.0, main=True), ent("n", 0.5, 2.0)],
   [{"id": "shared_shaft", "at": [0.0, 0.5], "facing": "s", "anchor": "wall:w"}, {"id": "shared_shaft", "at": [1.0, 0.5], "facing": "s", "anchor": "wall:e"},
    {"id": "bridge_deck", "at": [0.5, 0.5]}, {"id": "torch_sconce", "at": [0.5, 0.02]}],
   [{"at": [0.5, 0.02], "kind": "sconce", "h": 2.0}, {"at": [0.15, 0.5], "kind": "shaft_dark", "h": -10.0}],
   [[0.5, 0.9], [0.5, 0.5], [0.5, 0.1]], [{"at": [0.5, 0.5], "kind": "bridge_mid"}],
   ch(age={"remove": ["torch_sconce", "bridge_deck"], "add": [{"id": "bones_named", "at": "wall"}]}, small=True),
   [{"id": "plank", "weight": 3}, {"id": "railed", "weight": 1, "add": [{"id": "chains", "at": [0.36, 0.3]}, {"id": "chains", "at": [0.64, 0.7]}]}],
   "A bridge over a shaft that drops out of the lamplight: no rails, and something has gnawed the far end.",
   sight=[[[0.5, 1.0], [0.5, 0.0]]], ambush=[{"at": [0.5, 0.05], "kind": "far_end"}], clue=[{"at": [0.15, 0.5], "kind": "echo"}])

bp("shared_flooded_passage", ["flooded_passage"], ["junction", "side"], ([6, 9], [9, 13], [3.0, 4.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.5, 2.2)],
   [{"id": "pool", "at": [0.5, 0.5]}, {"id": "drain_grate", "at": [0.5, 0.15]}, {"id": "rubble", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}],
   [], [[0.5, 0.85], [0.5, 0.15]], [{"at": [0.5, 0.5], "kind": "under_water"}],
   ch(flood={"water": 0.9}, small=True), [{"id": "waist_deep", "weight": 3}, {"id": "silted", "weight": 1, "add": [{"id": "sack_pile", "at": "wall"}]}],
   "A dip in the passage gone full of standing water, cold to the waist, the floor out of sight.",
   sight=[[[0.5, 1.0], [0.5, 0.0]]], ambush=[{"at": [0.5, 0.5], "kind": "under_water"}], clue=[{"at": [0.0, 0.4], "kind": "water_line"}])

bp("shared_stair_hall", ["stair_hall"], ["stair_up", "stair_down", "room"], ([9, 13], [9, 13], [4.0, 6.0]),
   [ent("s", 0.5, 3.0, main=True), ent("n", 0.6, 2.4), ent("e", 0.75, 2.2, optional=True)],
   [{"id": "stair_flight", "at": [0.0, 0.4], "facing": "n", "anchor": "wall:w"}, {"id": "walkway_rail", "at": [0.3, 0.75], "facing": "e"},
    {"id": "torch_sconce", "at": [0.98, 0.3]}, {"id": "statue", "at": [0.92, 0.1]}],
   [{"at": [0.98, 0.3], "kind": "sconce", "h": 2.0}],
   [[0.6, 0.85], [0.6, 0.3], [0.2, 0.15]], [{"at": [0.85, 0.15], "kind": "statue_foot"}],
   ch(), [{"id": "straight", "weight": 3}, {"id": "landing", "weight": 1, "add": [{"id": "bench", "at": "wall"}]}],
   "A hall built round a stair against one wall, a rail at its foot, a statue at the turn.",
   sight=[[[0.6, 1.0], [0.1, 0.1]]], cover=[{"at": [0.92, 0.1], "kind": "high"}], ambush=[{"at": [0.12, 0.05], "kind": "stair_top"}],
   clue=[{"at": [0.92, 0.1], "kind": "statue_plaque"}])

# ---------------------------------------------------------------- guards and fighters
bp("shared_guard_post", ["guard_post"], ["room", "side", "junction"], (ROOM[0], ROOM[1], [3.0, 4.5]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.5, 2.2), ent("e", 0.5, 1.6, optional=True)],
   [{"id": "table", "at": [0.0, 0.12], "facing": "e", "anchor": "wall:w", "min_side": 10.0}, {"id": "bench", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"},
    {"id": "weapon_rack", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e"}, {"id": "brazier", "at": [0.85, 0.0], "anchor": "wall:n"},
    {"id": "gong", "at": [0.2, 0.0], "facing": "s", "anchor": "wall:n"}],
   [{"at": [0.85, 0.04], "kind": "brazier", "h": 1.0}],
   [[0.5, 0.8], [0.5, 0.2], [0.3, 0.5]], [{"at": [0.1, 0.15], "kind": "table"}, {"at": [0.9, 0.2], "kind": "rack"}],
   ch(), [{"id": "table_and_gong", "weight": 3}, {"id": "barricaded", "weight": 1, "add": [{"id": "palisade", "at": "wall"}]}],
   "A guard post: a bench and a table for dice, a rack, a brazier, and a gong to wake the rest.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.06, 0.12], "kind": "low"}],
   ambush=[{"at": [0.9, 0.05], "kind": "corner"}], clue=[{"at": [0.06, 0.12], "kind": "duty_roster"}])
bp("shared_gate_room", ["gate_room", "guard_post"], ["room", "lever"], (ROOM[0], ROOM[1], [4.0, 6.0]),
   [ent("s", 0.5, 3.0, main=True), ent("n", 0.5, 3.0)],
   [{"id": "winch", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "lever", "at": [0.05, 0.4]},
    {"id": "murder_hole", "at": [0.5, 0.5]}, {"id": "murder_hole", "at": [0.5, 0.7]},
    {"id": "weapon_rack", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e", "min_side": 10.0}, {"id": "brazier", "at": [0.9, 0.0], "anchor": "wall:n"}],
   [{"at": [0.9, 0.04], "kind": "brazier", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.15]], [{"at": [0.1, 0.2], "kind": "winch"}, {"at": [0.9, 0.5], "kind": "rack"}],
   ch(), [{"id": "portcullis", "weight": 3}, {"id": "bars", "weight": 1, "add": [{"id": "chains", "at": [0.5, 0.05]}]}],
   "A gate room: a winch for the portcullis at the inner door, murder holes over the floor between.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]]], ambush=[{"at": [0.5, 0.6], "kind": "from_above"}],
   clue=[{"at": [0.0, 0.2], "kind": "winch_marks"}])
bp("shared_barracks", ["barracks"], ["room"], ([9, 13], [9, 12], [3.5, 5.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.5, 2.2)],
   [{"id": "bunk", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w", "repeat": {"along": "v", "n": [3, 4], "span": 0.7}, "min_side": 12.0},
    {"id": "bedroll", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e", "repeat": {"along": "v", "n": [3, 4], "span": 0.6}},
    {"id": "bedroll", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w", "repeat": {"along": "v", "n": [2, 2], "span": 0.5}},
    {"id": "chest", "at": [0.25, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "chest", "at": [0.75, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "lantern_post", "at": [0.0, 0.95], "anchor": "wall:w"}],
   [{"at": [0.02, 0.95], "kind": "lantern", "h": 2.0}],
   [[0.5, 0.85], [0.5, 0.2], [0.3, 0.5], [0.7, 0.5]], [{"at": [0.25, 0.08], "kind": "footlocker"}, {"at": [0.75, 0.08], "kind": "footlocker"}],
   ch(), [{"id": "bunks", "weight": 3}, {"id": "drill_floor", "weight": 1, "add": [{"id": "training_dummy", "at": "wall"}, {"id": "weapon_rack", "at": "wall"}]}],
   "Bedrolls down both long walls (bunks along one when the room is wide), a footlocker or two, the floor between left clear for kit and drill.",
   fight=True, cover=[{"at": [0.08, 0.3], "kind": "high"}],
   ambush=[{"at": [0.08, 0.1], "kind": "behind_bunk"}], clue=[{"at": [0.25, 0.0], "kind": "letter_home"}])
bp("shared_armoury", ["armoury"], ["room", "side"], ROOM,
   [ent("s", 0.5, 2.4, main=True)],
   [{"id": "weapon_rack", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "weapon_rack", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w"},
    {"id": "armour_stand", "at": [0.15, 0.0], "anchor": "wall:n"}, {"id": "armour_stand", "at": [0.5, 0.0], "anchor": "wall:n", "min_side": 9.5},
    {"id": "armour_stand", "at": [0.85, 0.0], "anchor": "wall:n"},
    {"id": "workbench", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e", "min_side": 10.0}, {"id": "torch_sconce", "at": [0.98, 0.8]}],
   [{"at": [0.98, 0.8], "kind": "sconce", "h": 2.0}],
   [[0.5, 0.85], [0.5, 0.3]], [{"at": [0.08, 0.3], "kind": "rack"}, {"at": [0.15, 0.12], "kind": "armour"}],
   ch(), [{"id": "racks", "weight": 3}, {"id": "looted", "weight": 1, "remove": ["armour_stand"], "add": [{"id": "crate", "at": "wall"}]}],
   "Weapon racks and armour stands, a bench for repairs; whoever held this place kept their steel here.",
   fight=True, ambush=[{"at": [0.9, 0.1], "kind": "corner"}], clue=[{"at": [0.0, 0.5], "kind": "inventory"}])
bp("shared_antechamber", ["antechamber"], ["room", "key"], ([9, 13], [9, 12], [3.5, 6.0]),
   [ent("s", 0.5, 3.0, main=True), ent("n", 0.5, 3.5)],
   [{"id": "statue", "at": [0.25, 0.0], "anchor": "wall:n", "min_side": 10.5}, {"id": "statue", "at": [0.75, 0.0], "anchor": "wall:n", "min_side": 10.5},
    {"id": "brazier", "at": [0.1, 0.0], "anchor": "wall:n"}, {"id": "brazier", "at": [0.9, 0.0], "anchor": "wall:n"},
    {"id": "carved_relief", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"}, {"id": "bench", "at": [1.0, 0.65], "facing": "w", "anchor": "wall:e"}],
   [{"at": [0.1, 0.04], "kind": "brazier", "h": 1.0}, {"at": [0.9, 0.04], "kind": "brazier", "h": 1.0}],
   [[0.5, 0.8], [0.5, 0.35]], [{"at": [0.85, 0.65], "kind": "bench"}, {"at": [0.25, 0.16], "kind": "statue_foot"}],
   ch(), [{"id": "guardians", "weight": 3}, {"id": "warded", "weight": 1, "add": [{"id": "ritual_circle", "at": [0.5, 0.5]}]}],
   "The room before the last door: braziers lit by no one either side of it (two guardians flanking it where the room is wide), a bench for a last breath.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.25, 0.06], "kind": "high"}, {"at": [0.75, 0.06], "kind": "high"}],
   ambush=[{"at": [0.12, 0.08], "kind": "behind_statue"}], clue=[{"at": [0.0, 0.6], "kind": "relief"}])

# ---------------------------------------------------------------- living and keeping
bp("shared_store_room", ["store"], ["room", "side"], ROOM,
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.7, 1.6, optional=True)],
   [{"id": "crate_stack", "at": [0.06, 0.0], "anchor": "wall:n"}, {"id": "crate", "at": [0.17, 0.0], "anchor": "wall:n"},
    {"id": "barrel_rack", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 10.0},
    {"id": "shelf", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}, {"id": "sack_pile", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e", "min_side": 10.0},
    {"id": "barrel", "at": [1.0, 0.94], "anchor": "wall:e", "min_side": 10.0}],
   [{"at": [0.5, 0.9], "kind": "lantern", "h": 2.0}],
   [[0.5, 0.85], [0.5, 0.3], [0.7, 0.55]], [{"at": [0.08, 0.5], "kind": "shelf"}, {"at": [0.17, 0.12], "kind": "crate"}],
   ch(), [{"id": "stocked", "weight": 3}, {"id": "picked_over", "weight": 1, "remove": ["crate_stack", "barrel_rack"], "add": [{"id": "rubble", "at": "wall"}]}],
   "A store: crates stacked in a corner, shelves, a rack of barrels and sacks when there is room, a lane down the middle.",
   fight=True, cover=[{"at": [0.06, 0.06], "kind": "high"}], ambush=[{"at": [0.12, 0.15], "kind": "behind_crates"}],
   clue=[{"at": [0.0, 0.5], "kind": "tally"}])
bp("shared_small_store", ["store", "cache"], ["side", "secret"], ([5, 7], [6, 8], [3.0, 3.5]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "crate", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "barrel", "at": [0.9, 0.15]}, {"id": "shelf", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}],
   [], [[0.5, 0.85], [0.5, 0.45]], [{"at": [0.5, 0.15], "kind": "shelf"}, {"at": [0.15, 0.25], "kind": "crate"}],
   ch(age=SMALL_AGE, small=True), [{"id": "plain", "weight": 2}, {"id": "sacks", "weight": 1, "add": [{"id": "sack_pile", "at": "wall"}]}],
   "A cupboard of a room: a crate, a barrel, a shelf.", clue=[{"at": [0.5, 0.0], "kind": "label"}])

bp("shared_dead_end_cache", ["cache"], ["secret", "reward", "side"], ([4, 6], [5, 8], [3.0, 3.5]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "chest", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "bones_named", "at": [0.3, 0.5]}, {"id": "candles", "at": [0.8, 0.2]}],
   [{"at": [0.8, 0.2], "kind": "candle_stub", "h": 0.3}],
   [[0.5, 0.85], [0.5, 0.4]], [{"at": [0.5, 0.12], "kind": "chest"}],
   ch(age=SMALL_AGE, small=True), [{"id": "chest", "weight": 3}, {"id": "loose_stone", "weight": 1, "remove": ["chest"], "add": [{"id": "strongbox", "at": [0.5, 0.0], "anchor": "wall:n"}]}],
   "A dead end with a chest at the end of it, and the bones of the last one who found it.",
   clue=[{"at": [0.3, 0.5], "kind": "bones"}])

bp("shared_treasury", ["treasury"], ["reward", "secret"], ([8, 11], [8, 11], [3.5, 5.0]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "strongbox", "at": [0.3, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "strongbox", "at": [0.7, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "chest", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}, {"id": "chest", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e"},
    {"id": "pressure_plate", "at": [0.5, 0.5]}, {"id": "plinth", "at": [0.5, 0.15]}],
   [],
   [[0.5, 0.85], [0.3, 0.4]], [{"at": [0.3, 0.1], "kind": "strongbox"}, {"at": [0.5, 0.25], "kind": "plinth"}, {"at": [0.1, 0.5], "kind": "chest"}],
   ch(), [{"id": "coffers", "weight": 3}, {"id": "trapped", "weight": 1, "add": [{"id": "pressure_plate", "at": [0.5, 0.75]}]}],
   "A treasury: strongboxes against the far wall, chests either side, the prize on a plinth, a plate before it.",
   clue=[{"at": [0.5, 0.15], "kind": "plinth_inscription"}])

bp("shared_kitchen", ["kitchen"], ["room"], ROOM,
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.75, 1.6)],
   [{"id": "hearth", "at": [0.15, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "oven", "at": [0.8, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 11.0},
    {"id": "table", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w", "min_side": 10.0},
    {"id": "butcher_block", "at": [0.0, 0.75], "facing": "e", "anchor": "wall:w", "min_side": 10.0},
    {"id": "barrel", "at": [1.0, 0.1], "anchor": "wall:e"}, {"id": "meat_hooks", "at": [1.0, 0.55], "facing": "w", "anchor": "wall:e"},
    {"id": "cauldron", "at": [0.1, 1.0], "anchor": "wall:s", "min_side": 10.5}, {"id": "hearth_fire", "at": [0.15, 0.08]}],
   [{"at": [0.15, 0.04], "kind": "hearth", "h": 1.0}, {"at": [0.8, 0.04], "kind": "oven", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.3], [0.3, 0.55]], [{"at": [0.08, 0.4], "kind": "table"}, {"at": [0.9, 0.12], "kind": "barrel"}],
   ch(), [{"id": "hearth_and_oven", "weight": 3}, {"id": "pantry", "weight": 1, "add": [{"id": "shelf", "at": "wall"}, {"id": "sack_pile", "at": "wall"}]}],
   "A kitchen: a hearth on the far wall (a bread oven beside it, tables, a block and a stewpot where the room is wide), hooks for the meat.",
   fight=True, cover=[{"at": [0.15, 0.05], "kind": "low"}], ambush=[{"at": [0.9, 0.9], "kind": "corner"}],
   clue=[{"at": [0.0, 0.4], "kind": "bill_of_fare"}])
bp("shared_mess_hall", ["mess_hall"], ["room", "hall"], ([9, 14], [9, 13], [3.5, 6.0]),
   [ent("s", 0.5, 3.0, main=True), ent("n", 0.5, 2.4), ent("e", 0.3, 2.0)],
   [{"id": "long_table", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w", "min_side": 10.5},
    {"id": "long_table", "at": [1.0, 0.65], "facing": "e", "anchor": "wall:e", "min_side": 10.5},
    {"id": "bench", "at": [0.125, 0.5], "facing": "e", "min_side": 12.0}, {"id": "bench", "at": [0.875, 0.65], "facing": "w", "min_side": 12.0},
    {"id": "bench", "at": [0.0, 0.15], "facing": "e", "anchor": "wall:w"},
    {"id": "hearth", "at": [0.85, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "banner", "at": [0.25, 0.0], "anchor": "wall:n"}],
   [{"at": [0.85, 0.04], "kind": "hearth", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.2], [0.3, 0.5], [0.7, 0.5]], [{"at": [0.1, 0.5], "kind": "table"}],
   ch(), [{"id": "two_tables", "weight": 3}, {"id": "overturned", "weight": 1, "add": [{"id": "collapsed_beam", "at": "wall"}]}],
   "A mess hall: benches along the sides (long tables at them where the hall is wide), a hearth at the head, the aisle wide enough to fight down.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]]], cover=[{"at": [0.06, 0.5], "kind": "low"}, {"at": [0.94, 0.65], "kind": "low"}],
   ambush=[{"at": [0.08, 0.1], "kind": "corner"}], clue=[{"at": [0.25, 0.0], "kind": "banner"}])
bp("shared_workshop", ["workshop"], ["room"], ROOM,
   [ent("s", 0.5, 2.4, main=True), ent("w", 0.6, 1.6)],
   [{"id": "workbench", "at": [0.17, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "workbench", "at": [0.83, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "tool_rack", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"},
    {"id": "forge", "at": [0.85, 1.0], "facing": "n", "anchor": "wall:s", "min_side": 12.0}, {"id": "anvil", "at": [0.7, 1.0], "anchor": "wall:s", "min_side": 10.0},
    {"id": "crate", "at": [0.0, 0.2], "anchor": "wall:w", "min_side": 10.0}],
   [{"at": [0.85, 0.94], "kind": "forge", "h": 1.2}],
   [[0.5, 0.85], [0.5, 0.25], [0.3, 0.5]], [{"at": [0.17, 0.12], "kind": "bench"}, {"at": [0.9, 0.4], "kind": "tools"}],
   ch(), [{"id": "benches", "weight": 3}, {"id": "loom_room", "weight": 1, "remove": ["forge", "anvil"], "add": [{"id": "loom", "at": "wall"}]}],
   "A workshop: benches under the far wall, tools racked, a small forge in the corner by the door where the room is wide.",
   fight=True, cover=[{"at": [0.17, 0.06], "kind": "low"}], ambush=[{"at": [0.08, 0.3], "kind": "behind_crate"}],
   clue=[{"at": [0.83, 0.0], "kind": "half_finished_work"}])
bp("shared_infirmary", ["infirmary"], ["room", "side"], ([9, 12], [9, 12], [3.5, 4.5]),
   [ent("s", 0.5, 2.2, main=True)],
   [{"id": "cot", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "cot", "at": [0.0, 0.65], "facing": "e", "anchor": "wall:w"},
    {"id": "cot", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"}, {"id": "jar_shelf", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "basin", "at": [0.9, 0.8]}, {"id": "candles", "at": [0.25, 0.05]}],
   [{"at": [0.25, 0.05], "kind": "candles", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.35]], [{"at": [0.5, 0.1], "kind": "jar"}],
   ch(), [{"id": "cots", "weight": 3}, {"id": "surgery", "weight": 1, "add": [{"id": "table", "at": "wall"}]}],
   "Cots for the wounded, a shelf of jars and salves, a basin gone brown.",
   ambush=[{"at": [0.1, 0.1], "kind": "under_sheet"}], clue=[{"at": [0.5, 0.0], "kind": "jar_labels"}])

bp("shared_latrine", ["latrine"], ["side"], ([4, 6], [5, 7], [3.0, 3.5]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "latrine", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "drain_grate", "at": [0.5, 0.5]}],
   [], [[0.5, 0.85], [0.5, 0.45]], [{"at": [0.5, 0.2], "kind": "dropped_key"}],
   ch(age=SMALL_AGE, small=True), [{"id": "bench", "weight": 3}, {"id": "pit", "weight": 1, "remove": ["latrine"], "add": [{"id": "trapdoor", "at": [0.5, 0.15]}]}],
   "A latrine: a bench with holes over a drop, a drain. Things get dropped down it.",
   clue=[{"at": [0.0, 0.5], "kind": "graffiti"}])

bp("shared_well_room", ["well_room"], ["room", "side"], ([9, 12], [9, 12], [3.5, 5.0]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.5, 1.6, optional=True)],
   [{"id": "well", "at": [0.5, 0.35]}, {"id": "winch", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "barrel", "at": [0.08, 0.1]}, {"id": "basin", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"}],
   [{"at": [0.9, 0.9], "kind": "lantern", "h": 2.0}],
   [[0.5, 0.85], [0.25, 0.45], [0.75, 0.45]], [{"at": [0.5, 0.35], "kind": "well_bucket"}],
   ch(flood={"water": 0.6, "remove": ["barrel"]}),
   [{"id": "windlass", "weight": 3}, {"id": "capped", "weight": 1, "add": [{"id": "rubble", "at": "wall"}]}],
   "A well and its windlass, a trough, a barrel: the place's water, and a way down for anything small.",
   ambush=[{"at": [0.5, 0.35], "kind": "in_well"}], clue=[{"at": [0.5, 0.35], "kind": "well_rim_marks"}])

bp("shared_cistern", ["cistern"], ["room"], ([9, 13], [9, 13], [4.0, 6.0]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.65, 2.0), ent("w", 0.65, 2.0)],
   [{"id": "shared_basin_water", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "cistern_lip", "at": [0.3, 0.37]}, {"id": "cistern_lip", "at": [0.7, 0.37]},
    {"id": "valve_wheel", "at": [0.06, 0.5]}, {"id": "pillar", "at": [0.06, 0.9]}, {"id": "pillar", "at": [0.94, 0.45]}],
   [{"at": [0.5, 0.12], "kind": "water_shimmer", "h": 0.0}],
   [[0.5, 0.85], [0.5, 0.55], [0.2, 0.6]], [{"at": [0.1, 0.5], "kind": "valve"}],
   ch(flood={"water": 0.8}), [{"id": "full", "weight": 3}, {"id": "drained", "weight": 1, "remove": ["shared_basin_water"], "add": [{"id": "drain_grate", "at": [0.5, 0.12]}]}],
   "A cistern: a tank of still water under the far wall behind a low lip, pillars holding up the vault, a valve to drain it. The tank is half the room: not a room to fight in.",
   fight=False, sight=[[[0.0, 0.8], [1.0, 0.8]]], cover=[{"at": [0.3, 0.37], "kind": "low"}],
   ambush=[{"at": [0.5, 0.12], "kind": "under_water"}], clue=[{"at": [0.0, 0.3], "kind": "water_marks"}])
bp("shared_prison_cells", ["prison"], ["room", "key"], ([9, 13], [9, 12], [3.5, 5.0]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.75, 1.6, optional=True)],
   [{"id": "cell_bars", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "cell_bars", "at": [0.75, 0.0], "anchor": "wall:n"},
    {"id": "cell_bars", "at": [0.5, 0.0], "anchor": "wall:n", "min_side": 12.0},
    {"id": "chains", "at": [0.5, 0.05]}, {"id": "bones_named", "at": [0.8, 0.08]},
    {"id": "desk", "at": [0.0, 0.7], "facing": "e", "anchor": "wall:w", "min_side": 10.0},
    {"id": "stocks", "at": [1.0, 0.55], "facing": "w", "anchor": "wall:e", "min_side": 9.5},
    {"id": "torch_sconce", "at": [0.02, 0.5]}],
   [{"at": [0.02, 0.5], "kind": "sconce", "h": 2.0}],
   [[0.5, 0.85], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.08, 0.7], "kind": "jailer_desk"}],
   ch(), [{"id": "three_cells", "weight": 3}, {"id": "torture", "weight": 1, "add": [{"id": "cage", "at": "wall"}]}],
   "Barred cells cut into the far wall (two, three where the wall is long), the jailer's desk by the door with the keys in it.",
   fight=True, cover=[{"at": [0.95, 0.55], "kind": "low"}], ambush=[{"at": [0.9, 0.9], "kind": "corner"}],
   clue=[{"at": [0.2, 0.05], "kind": "scratched_days"}, {"at": [0.08, 0.7], "kind": "prisoner_list"}])
bp("shared_rest_room", ["rest_room"], ["side", "room"], ([7, 10], [7, 10], [3.0, 4.0]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "bench", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"}, {"id": "bedroll", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"},
    {"id": "basin", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "shrine_niche", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "candles", "at": [0.8, 0.1]}],
   [{"at": [0.8, 0.1], "kind": "candles", "h": 0.5}, {"at": [0.2, 0.02], "kind": "shrine_glow", "h": 1.2}],
   [[0.5, 0.85], [0.5, 0.4]], [{"at": [0.5, 0.12], "kind": "basin"}],
   ch(age=SMALL_AGE, small=True), [{"id": "spring", "weight": 3}, {"id": "campsite", "weight": 1, "add": [{"id": "campfire", "at": [0.5, 0.5]}]}],
   "A small dry room with a spring basin and a shrine niche, one door: somewhere to breathe and bind wounds.",
   clue=[{"at": [0.2, 0.0], "kind": "pilgrim_marks"}])

bp("shared_small_shrine", ["shrine"], ["side", "room"], ([6, 9], [7, 10], [3.5, 5.0]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "altar", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "candles", "at": [0.2, 0.08]}, {"id": "candles", "at": [0.8, 0.08]},
    {"id": "offering_bowl", "at": [0.5, 0.25]}, {"id": "tapestry", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}],
   [{"at": [0.2, 0.08], "kind": "candles", "h": 1.0}, {"at": [0.8, 0.08], "kind": "candles", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.45]], [{"at": [0.5, 0.25], "kind": "offering"}],
   ch(extra={"cult": {"add": [{"id": "idol", "at": "wall"}], "remove": ["altar"]}}, small=True),
   [{"id": "altar", "weight": 3}, {"id": "statue", "weight": 1, "add": [{"id": "statue", "at": [0.85, 0.35]}]}],
   "A small shrine: an altar, two candles, a bowl for offerings, a hanging with the god's face worn off.",
   clue=[{"at": [0.0, 0.5], "kind": "tapestry"}])

bp("shared_lore_room", ["lore_room"], ["room", "side", "key"], ([9, 13], [9, 13], [4.0, 6.0]),
   [ent("s", 0.5, 2.2, main=True), ent("e", 0.7, 1.4, optional=True)],
   [{"id": "carved_relief", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "carved_relief", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"},
    {"id": "carved_relief", "at": [1.0, 0.35], "facing": "w", "anchor": "wall:e"}, {"id": "lectern", "at": [0.5, 0.2]},
    {"id": "scroll_rack", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}, {"id": "candles", "at": [0.6, 0.2]}],
   [{"at": [0.6, 0.2], "kind": "candles", "h": 1.2}],
   [[0.5, 0.85], [0.5, 0.4]], [{"at": [0.5, 0.25], "kind": "lectern_book"}, {"at": [0.08, 0.8], "kind": "scroll"}],
   ch(), [{"id": "murals", "weight": 3}, {"id": "library", "weight": 1, "add": [{"id": "bookcase", "at": "wall"}, {"id": "desk", "at": "wall"}]}],
   "A room of inscriptions and murals that tell who built this place and why; a lectern with what they wrote down.",
   clue=[{"at": [0.5, 0.0], "kind": "mural"}, {"at": [0.0, 0.4], "kind": "inscription"}, {"at": [1.0, 0.35], "kind": "mural"},
         {"at": [0.5, 0.2], "kind": "book"}])

# ---------------------------------------------------------------- ruin, fire, puzzles
bp("shared_collapsed_room", ["collapsed_room"], ["room", "side"], (ROOM[0], ROOM[1], [3.5, 6.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.7, 1.6)],
   [{"id": "rubble_heap", "at": [0.15, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 12.0},
    {"id": "collapsed_beam", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}, {"id": "ash_drift", "at": [0.3, 0.15]},
    {"id": "rubble", "at": [1.0, 0.1], "anchor": "wall:e", "min_side": 11.0}, {"id": "rubble", "at": [0.9, 1.0], "anchor": "wall:s", "min_side": 11.0}],
   [{"at": [0.2, 0.05], "kind": "daylight_crack", "h": 3.5}],
   [[0.5, 0.85], [0.5, 0.4], [0.7, 0.6]], [{"at": [0.25, 0.2], "kind": "under_rubble"}],
   ch(age={"add": [{"id": "rubble", "at": "wall"}, {"id": "root_mass", "at": "wall"}]}),
   [{"id": "fallen_corner", "weight": 3}, {"id": "split_floor", "weight": 1, "add": [{"id": "trapdoor", "at": [0.5, 0.5]}]}],
   "A room whose ceiling came down in one corner: dust and fallen plaster, a beam along the wall, heaps of stone where the room is wide, something under it.",
   fight=True, cover=[{"at": [0.15, 0.1], "kind": "high"}, {"at": [0.92, 0.1], "kind": "low"}],
   ambush=[{"at": [0.4, 0.08], "kind": "behind_heap"}], clue=[{"at": [0.25, 0.2], "kind": "crushed_hand"}])
bp("shared_burnt_room", ["burnt_room"], ["room", "side"], ROOM,
   [ent("s", 0.5, 2.4, main=True), ent("w", 0.4, 1.6)],
   [{"id": "collapsed_beam", "at": [0.2, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "table", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e", "min_side": 10.0},
    {"id": "bones_named", "at": [0.3, 0.6]}, {"id": "ash_drift", "at": [0.6, 0.3]},
    {"id": "rubble", "at": [1.0, 0.88], "anchor": "wall:e", "min_side": 11.0}, {"id": "shelf", "at": [0.0, 0.75], "facing": "e", "anchor": "wall:w"}],
   [], [[0.5, 0.85], [0.5, 0.35]], [{"at": [0.9, 0.4], "kind": "charred_table"}, {"at": [0.3, 0.6], "kind": "body"}],
   ch(fire={"char": True, "remove": ["shelf"]}),
   [{"id": "charred", "weight": 3}, {"id": "smouldering", "weight": 1, "add": [{"id": "campfire", "at": "wall"}]}],
   "A room that burned: soot to the ceiling, a fallen beam, the shapes of furniture in charcoal, someone who did not get out.",
   fight=True, ambush=[{"at": [0.1, 0.1], "kind": "smoke"}], clue=[{"at": [0.3, 0.6], "kind": "body"}, {"at": [0.2, 0.0], "kind": "scorch_pattern"}])
bp("shared_puzzle_chamber", ["puzzle_chamber"], ["room", "lever", "set_piece"], ([9, 13], [9, 13], [4.0, 6.0]),
   [ent("s", 0.5, 2.6, main=True), ent("n", 0.5, 2.4)],
   [{"id": "pressure_plate", "at": [0.35, 0.35]}, {"id": "pressure_plate", "at": [0.65, 0.35]}, {"id": "pressure_plate", "at": [0.35, 0.65]},
    {"id": "pressure_plate", "at": [0.65, 0.65]}, {"id": "mirror_stand", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"},
    {"id": "mirror_stand", "at": [1.0, 0.7], "facing": "w", "anchor": "wall:e"}, {"id": "lever", "at": [0.06, 0.85]}, {"id": "lever", "at": [0.94, 0.15]},
    {"id": "seal_stone", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "carved_relief", "at": [0.75, 0.0], "anchor": "wall:n"}],
   [{"at": [0.5, 0.0], "kind": "shaft_light", "h": 5.0}],
   [[0.5, 0.85], [0.5, 0.15], [0.2, 0.5], [0.8, 0.5]], [{"at": [0.25, 0.08], "kind": "behind_seal"}],
   ch(), [{"id": "plates", "weight": 3}, {"id": "statues", "weight": 2, "add": [{"id": "statue", "at": [0.08, 0.0], "anchor": "wall:n", "min_side": 10.5},
                                                                             {"id": "statue", "at": [0.92, 1.0], "anchor": "wall:s", "min_side": 10.5}]}],
   "A chamber kept open around four floor plates; mirrors on the walls, two levers, a relief that tells the order. Get it wrong and the seal stays shut.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.3], [1.0, 0.7]]], ambush=[],
   clue=[{"at": [0.75, 0.0], "kind": "puzzle_relief"}, {"at": [0.0, 0.3], "kind": "mirror_angle"}])
bp("shared_lever_room", ["lever_room"], ["lever"], ([8, 11], [8, 11], [3.5, 6.0]),
   [ent("s", 0.5, 2.2, main=True), ent("e", 0.5, 1.4, optional=True)],
   [{"id": "lever", "at": [0.3, 0.05]}, {"id": "lever", "at": [0.5, 0.05]}, {"id": "lever", "at": [0.7, 0.05]},
    {"id": "counterweight", "at": [0.08, 0.3]}, {"id": "chains", "at": [0.08, 0.6]}, {"id": "torch_sconce", "at": [0.98, 0.2]}],
   [{"at": [0.98, 0.2], "kind": "sconce", "h": 2.0}],
   [[0.5, 0.85], [0.5, 0.3]], [{"at": [0.5, 0.12], "kind": "levers"}],
   ch(), [{"id": "three_levers", "weight": 2}, {"id": "wheel", "weight": 1, "remove": ["lever"], "add": [{"id": "valve_wheel", "at": [0.5, 0.05]}]}],
   "A small room of levers on the far wall and the counterweight they pull, chains running up into the ceiling.",
   ambush=[{"at": [0.9, 0.9], "kind": "corner"}], clue=[{"at": [0.5, 0.0], "kind": "lever_marks"}])

bp("shared_gallery_overlook", ["gallery"], ["room", "set_piece", "side"], ([9, 14], [9, 12], [4.0, 6.0]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.7, 2.0), ent("w", 0.7, 2.0)],
   [{"id": "shared_drop", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "walkway_rail", "at": [0.25, 0.36]}, {"id": "walkway_rail", "at": [0.75, 0.36]},
    {"id": "bench", "at": [0.25, 1.0], "facing": "n", "anchor": "wall:s"}, {"id": "torch_sconce", "at": [0.98, 0.9]}],
   [{"at": [0.98, 0.9], "kind": "sconce", "h": 2.0}, {"at": [0.5, 0.0], "kind": "hall_light_below", "h": -5.0}],
   [[0.5, 0.85], [0.2, 0.6], [0.8, 0.6]], [{"at": [0.25, 0.85], "kind": "bench"}],
   ch(), [{"id": "railed", "weight": 3}, {"id": "broken_rail", "weight": 1, "remove": ["walkway_rail"], "add": [{"id": "rubble", "at": "wall"}]}],
   "A gallery along the wall of a great hall: a rail, and the hall below, where you can count them before they see you.",
   sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.1, 0.4], [0.9, 0.4]]], cover=[{"at": [0.25, 0.36], "kind": "low"}, {"at": [0.75, 0.36], "kind": "low"}],
   ambush=[{"at": [0.05, 0.6], "kind": "gallery_end"}], clue=[{"at": [0.5, 0.36], "kind": "view"}])

bp("shared_pillared_hall", ["pillar_hall"], ["hall", "room"], ([9, 14], [9, 14], [4.0, 6.0]),
   [ent("s", 0.5, 3.5, main=True), ent("n", 0.5, 3.0), ent("e", 0.5, 2.2), ent("w", 0.5, 2.2)],
   [{"id": "pillar", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "pillar", "at": [0.8, 0.0], "anchor": "wall:n"},
    {"id": "pillar", "at": [0.2, 1.0], "anchor": "wall:s", "min_side": 10.0}, {"id": "pillar", "at": [0.8, 1.0], "anchor": "wall:s", "min_side": 10.0},
    {"id": "pillar", "at": [0.15, 0.2], "min_side": 14.0}, {"id": "pillar", "at": [0.15, 0.4], "min_side": 14.0},
    {"id": "pillar", "at": [0.15, 0.62], "min_side": 14.0}, {"id": "pillar", "at": [0.15, 0.82], "min_side": 14.0},
    {"id": "pillar", "at": [0.85, 0.2], "min_side": 14.0}, {"id": "pillar", "at": [0.85, 0.4], "min_side": 14.0},
    {"id": "pillar", "at": [0.85, 0.62], "min_side": 14.0}, {"id": "pillar", "at": [0.85, 0.82], "min_side": 14.0},
    {"id": "brazier", "at": [0.1, 0.0], "anchor": "wall:n"}, {"id": "banner", "at": [0.3, 0.0], "anchor": "wall:n"}, {"id": "banner", "at": [0.7, 0.0], "anchor": "wall:n"}],
   [{"at": [0.1, 0.04], "kind": "brazier", "h": 1.0}],
   [[0.5, 0.85], [0.5, 0.2], [0.25, 0.5], [0.75, 0.5]], [{"at": [0.1, 0.12], "kind": "brazier_foot"}],
   ch(), [{"id": "two_rows", "weight": 3}, {"id": "fallen_pillar", "weight": 1, "add": [{"id": "collapsed_beam", "at": "wall"}]}],
   "A pillared hall: half-pillars in the walls, and where the hall is wide two pillar rows with aisles behind them: fight in the nave or slip down the aisles.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.5], [1.0, 0.5]]],
   cover=[{"at": [0.2, 0.05], "kind": "high"}, {"at": [0.8, 0.05], "kind": "high"}],
   ambush=[{"at": [0.07, 0.3], "kind": "behind_pillar"}, {"at": [0.93, 0.7], "kind": "behind_pillar"}],
   clue=[{"at": [0.3, 0.0], "kind": "banner"}])
bp("shared_den_nook", ["den", "nest_nook"], ["side", "secret"], ([6, 9], [6, 9], [3.0, 4.0]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "bone_pile", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "bedroll", "at": [1.0, 0.3], "facing": "w", "anchor": "wall:e"},
    {"id": "sack_pile", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}],
   [], [[0.5, 0.85], [0.5, 0.45]], [{"at": [0.5, 0.15], "kind": "sack"}],
   ch(age=SMALL_AGE, small=True), [{"id": "den", "weight": 2}, {"id": "nest", "weight": 1, "add": [{"id": "egg_clutch", "at": "wall"}]}],
   "A low nook something sleeps in: a bed of rags, gnawed bones, its stolen things in a sack.",
   ambush=[{"at": [0.15, 0.15], "kind": "sleeper"}], clue=[{"at": [0.1, 0.3], "kind": "bones"}])

PROPS = {
    "shared_drop": {"size": [9.0, 3.0, 0.0], "blocks": True, "cover": "", "light": False, "climb": False},
    "shared_shaft": {"size": [3.5, 8.0, 0.0], "blocks": True, "cover": "", "light": False, "climb": False},
    "shared_basin_water": {"size": [8.0, 3.0, 0.0], "blocks": True, "cover": "", "light": False, "climb": False},
}

doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": "*", "props": PROPS, "blueprints": B}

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
