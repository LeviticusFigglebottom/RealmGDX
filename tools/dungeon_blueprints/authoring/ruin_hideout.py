"""Authoring source of data/themes/fantasy/dungeons/blueprints/ruin_hideout.json (run: python3 -I -B this.py > out)."""
import json, sys

KIND = "ruin_hideout"

def W(pid, side, at, facing=None, **kw):
    """A prop against a wall: side n/s/e/w, `at` the position along that wall (u for n/s, v for e/w)."""
    face = facing or {"n": "s", "s": "n", "e": "w", "w": "e"}[side]
    uv = {"n": [at, 0.0], "s": [at, 1.0], "e": [1.0, at], "w": [0.0, at]}[side]
    return dict({"id": pid, "at": uv, "facing": face, "anchor": "wall:" + side}, **kw)

def P(pid, u, v, facing="n", **kw):
    return dict({"id": pid, "at": [u, v], "facing": facing}, **kw)

def F(pid):
    return {"id": pid, "at": "wall"}

def MAIN(w=3.0):
    return {"side": "s", "at": 0.5, "w": w, "main": True}

def E(side, at=0.5, w=2.2, **kw):
    return dict({"side": side, "at": at, "w": w}, **kw)

def ALONG(side, n=(2, 3), span=0.6):
    return {"along": "v" if side in ("w", "e") else "u", "n": list(n), "span": span}

# what later occupants do to any room of the ruined keep
BANDITS = {"add": [F("campfire"), F("loot_pile"), F("bedroll")]}
CULT = {"add": [P("ritual_circle", 0.5, 0.55), F("idol"), F("candles")], "remove": ["banner"]}
GOBLINS = {"add": [F("bone_midden"), F("sack_pile")], "remove": ["banner", "tapestry"]}

def occ(**over):
    o = {"bandits": BANDITS, "cult": CULT, "goblins": GOBLINS}
    o.update(over)
    return o

SMALL = {"bandits": {"add": [F("bedroll")]}, "cult": {"add": [F("candles"), F("offering_bowl")]},
         "goblins": {"add": [F("bone_pile")]}}

def ch(age=None, flood=None, fire=None, small=False, **over):
    return {"age": age or {"remove": ["banner", "tapestry", "lantern_post"], "add": [F("rubble"), F("collapsed_beam")]},
            "flood": flood or {"water": 0.3, "remove": ["bedroll", "straw_pile"]},
            "fire": fire or {"char": True, "remove": ["banner", "tapestry", "straw_pile", "bedroll"]},
            "occupant": dict(SMALL, **over) if small else occ(**over)}

# Fight rooms fit the PC generator's 9-11.75 m rooms (boss 13-14.5 m; B11, B12): at the smallest size only thin things
# along the walls and the heavy furniture in two corners; more comes with "min_side" as the room is stretched. A
# change's blocking prop goes to the room's one spare spot (changes never meet, so they share it), placed from MS m.
MS = 11.0

def S(pid, spot, ms=MS):
    """A blocking prop at a fight room's spare spot (u, v, anchor, facing), placed from ms m."""
    u, v, anchor, facing = spot
    return {"id": pid, "at": [u, v], "facing": facing, "anchor": anchor, "min_side": ms}

def M(r, ms=MS):
    """A placement that comes only once the room's smaller side reaches ms m."""
    return dict(r, min_side=ms)

def fch(spot, ms=MS, age=None, flood=None, fire=None, **over):
    """ch() for a fight room: every blocking add at the spare spot."""
    o = {"bandits": {"add": [S("campfire", spot, ms), F("bedroll")]},
         "cult": {"add": [P("ritual_circle", 0.5, 0.55), S("idol", spot, ms), F("candles")], "remove": ["banner"]},
         "goblins": {"add": [S("sack_pile", spot, ms), F("bones_named")], "remove": ["banner", "tapestry"]}}
    o.update(over)
    return {"age": age or {"remove": ["banner", "tapestry", "lantern_post"], "add": [S("rubble", spot, ms)]},
            "flood": flood or {"water": 0.3, "remove": ["bedroll", "straw_pile"]},
            "fire": fire or {"char": True, "remove": ["banner", "tapestry", "straw_pile", "bedroll"]},
            "occupant": o}


def R(id, purposes, roles, size, props, lights, patrol, loot, doc, fight=True, ents=None, sight=None, cover=None,
      ambush=None, clues=None, change=None, variants=None, stretch=1.3):
    return {"id": id, "kinds": [KIND], "purposes": purposes, "roles": roles, "fight": fight,
            "size": {"w": size[0], "d": size[1], "h": size[2]}, "mirror": True, "turn": True, "stretch": stretch,
            "entrances": ents or [MAIN()], "props": props, "lights": lights,
            "sight": sight or [[[0.5, 1.0], [0.5, 0.0]]], "cover": cover or [], "patrol": patrol,
            "ambush": ambush or [], "loot": loot, "clue_spots": clues or [{"at": [0.0, 0.3], "kind": "wall"}],
            "change": change or ch(), "variants": variants, "doc": doc}

PROPS = {
    "feed_trough": {"size": [2.0, 0.6, 0.7], "blocks": True, "cover": "low", "light": False, "climb": False},
    "straw_pile": {"size": [1.6, 1.2, 0.4], "blocks": False, "cover": "", "light": False, "climb": False},
}

B = []
B.append(R("ruin_broken_gate", ["broken_gate"], ["entrance"], ([9, 12], [9, 12], [4, 6]),
  [W("palisade", "w", 0.35), W("palisade", "w", 0.72), W("palisade", "e", 0.6), M(W("rubble", "n", 0.12), 10.5),
   M(W("campfire", "e", 0.25)), W("weapon_rack", "n", 0.85), W("lantern_post", "s", 0.15, "n"), W("banner", "n", 0.7)],
  [{"at": [0.5, 0.95], "kind": "daylight", "h": 4.0}, {"at": [0.95, 0.25], "kind": "campfire", "h": 0.5},
   {"at": [0.15, 0.97], "kind": "lantern", "h": 2.0}],
  [[0.5, 0.8], [0.5, 0.3], [0.3, 0.55]], [{"at": [0.85, 0.08], "kind": "weapon_rack"}],
  "The gatehouse of the old keep, its gate long gone: the breach stopped with a palisade; fallen masonry and a guard fire by the wall once the gatehouse is wide.",
  ents=[MAIN(3.5), E("n", 0.5, 3.0)], cover=[{"at": [0.04, 0.35], "kind": "high"}, {"at": [0.04, 0.72], "kind": "high"}],
  ambush=[{"at": [0.1, 0.2], "kind": "behind_rubble"}, {"at": [0.92, 0.6], "kind": "behind_palisade"}],
  clues=[{"at": [0.7, 0.0], "kind": "old_arms"}], change=fch((1.0, 0.85, "wall:e", "w")),
  variants=[{"id": "palisaded", "weight": 3}, {"id": "open_breach", "weight": 1, "remove": ["palisade"], "add": [M(W("rubble", "w", 0.5, "e")), F("bones_named")]}]))
B.append(R("ruin_yard", ["yard"], ["hall"], ([9, 12], [9, 14], [4, 6]),
  [W("training_dummy", "w", 0.35), W("target_butt", "w", 0.75), M(W("well", "e", 0.3)), M(W("cage", "n", 0.85)),
   W("stocks", "n", 0.2), M(W("campfire", "w", 0.55)), M(W("cart", "w", 0.9, "n")),
   M(W("lantern_post", "e", 0.95)), W("banner", "n", 0.5)],
  [{"at": [0.5, 0.5], "kind": "daylight", "h": 4.0}, {"at": [0.03, 0.55], "kind": "campfire", "h": 0.5}],
  [[0.5, 0.85], [0.3, 0.4], [0.7, 0.4], [0.5, 0.15]], [{"at": [0.85, 0.25], "kind": "cage"}, {"at": [0.06, 0.9], "kind": "cart"}],
  "The keep's yard, open to the sky: the stocks for whoever crossed the chief, targets for practice; a well, a cage and a fire once the yard is wide.",
  ents=[MAIN(3.5), E("n", 0.5, 3.0), E("e", 0.8), E("w", 0.15)],
  sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.15], [1.0, 0.8]]],
  cover=[{"at": [0.2, 0.03], "kind": "low"}, {"at": [0.03, 0.75], "kind": "low"}],
  ambush=[{"at": [0.05, 0.05], "kind": "corner"}, {"at": [0.95, 0.95], "kind": "corner"}],
  clues=[{"at": [0.95, 0.3], "kind": "well_rope"}], change=fch((0.2, 1.0, "wall:s", "n"), 11.5),
  variants=[{"id": "camp", "weight": 3}, {"id": "drill_yard", "weight": 1, "add": [M(W("weapon_rack", "s", 0.8, "n")), M(W("training_dummy", "s", 0.92, "n"))]},
            {"id": "overgrown", "weight": 1, "remove": ["cage"], "add": [M(W("root_mass", "n", 0.85)), F("bones_named")]}]))
B.append(R("ruin_barracks", ["barracks"], ["room"], ([9, 12], [9, 13], [3.5, 5]),
  [W("bunk", "w", 0.15, "n"), W("bunk", "w", 0.85, "n"), M(W("bunk", "e", 0.15, "n")), M(W("bunk", "e", 0.85, "n")),
   W("chest", "n", 0.3), W("weapon_rack", "n", 0.7), W("lantern_post", "n", 0.5)],
  [{"at": [0.5, 0.03], "kind": "lantern", "h": 2.0}], [[0.5, 0.85], [0.5, 0.3]],
  [{"at": [0.3, 0.08], "kind": "chest"}, {"at": [0.12, 0.15], "kind": "under_bunk"}],
  "The garrison's barracks, slept in again: bunks down the long walls (both, once the room is wide), the arms rack at the end, a chest of someone's winnings.",
  ents=[MAIN(2.4)], cover=[{"at": [0.06, 0.15], "kind": "high"}, {"at": [0.06, 0.85], "kind": "high"}],
  ambush=[{"at": [0.12, 0.3], "kind": "behind_bunk"}], clues=[{"at": [0.3, 0.0], "kind": "carved_tally"}],
  change=fch((0.0, 0.5, "wall:w", "e"), goblins={"add": [S("sack_pile", (0.0, 0.5, "wall:w", "e")), F("straw_pile")], "remove": ["bunk"]}),
  variants=[{"id": "bunks", "weight": 2}, {"id": "bedrolls", "weight": 1, "remove": ["bunk"],
            "add": [W("bedroll", "w", 0.5, repeat=ALONG("w", (3, 4), 0.6)), W("bedroll", "e", 0.5, repeat=ALONG("e", (3, 4), 0.6))]}]))
B.append(R("ruin_mess", ["mess"], ["room"], ([9, 12], [9, 12], [3.5, 5]),
  [M(W("long_table", "n", 0.25), 10.5), M(W("long_table", "n", 0.75), 10.5), W("bench", "w", 0.4), W("bench", "w", 0.7), W("bench", "e", 0.4),
   M(W("barrel", "e", 0.15)), W("lantern_post", "w", 0.15)],
  [{"at": [0.03, 0.15], "kind": "lantern", "h": 2.0}], [[0.5, 0.8], [0.5, 0.35]],
  [{"at": [0.25, 0.08], "kind": "table"}, {"at": [0.95, 0.15], "kind": "barrel"}],
  "The garrison mess: benches down the sides, trestles along the far wall and a barrel of whatever the bandits drink once the room is wide.",
  ents=[MAIN(), E("e", 0.9, 2.0)], cover=[{"at": [0.25, 0.05], "kind": "low"}], ambush=[{"at": [0.1, 0.9], "kind": "corner"}],
  clues=[{"at": [0.75, 0.05], "kind": "knife_marks"}], change=fch((1.0, 0.62, "wall:e", "w")),
  variants=[{"id": "plain", "weight": 2}, {"id": "overturned", "weight": 1, "remove": ["long_table"], "add": [W("table", "n", 0.17), M(W("rubble", "n", 0.8))]}]))
B.append(R("ruin_feast_hall", ["feast_hall"], ["set_piece"], ([9, 12], [9, 14], [4, 6]),
  [W("dais", "n", 0.5), M(W("throne", "n", 0.5), 10.5), M(W("long_table", "w", 0.5, "e")), M(W("long_table", "e", 0.55, "w")),
   W("bench", "w", 0.2), W("bench", "w", 0.8), W("bench", "e", 0.85), W("banner", "n", 0.2), W("banner", "n", 0.8),
   W("brazier", "n", 0.3), W("brazier", "n", 0.7), M(W("hearth", "s", 0.2, "n")), M(W("barrel_rack", "s", 0.8, "n"))],
  [{"at": [0.3, 0.03], "kind": "brazier", "h": 1.0}, {"at": [0.7, 0.03], "kind": "brazier", "h": 1.0},
   {"at": [0.2, 0.97], "kind": "hearth", "h": 1.0}],
  [[0.5, 0.85], [0.5, 0.25], [0.3, 0.55], [0.7, 0.55]], [{"at": [0.5, 0.08], "kind": "throne"}, {"at": [0.8, 0.9], "kind": "barrel_rack"}],
  "The old lord's hall turned feasting hall: benches down the walls and the middle cleared for the fights; the stolen chair on the dais, the tables, hearth and barrels once the hall is wide.",
  ents=[MAIN(3.5), E("e", 0.15)], sight=[[[0.5, 1.0], [0.5, 0.04]]],
  cover=[{"at": [0.04, 0.2], "kind": "low"}, {"at": [0.04, 0.8], "kind": "low"}],
  ambush=[{"at": [0.1, 0.1], "kind": "behind_banner"}], clues=[{"at": [0.2, 0.0], "kind": "old_arms_under_paint"}],
  change=fch((0.83, 0.0, "wall:n", "s"), cult={"add": [P("ritual_circle", 0.5, 0.5), S("idol", (0.83, 0.0, "wall:n", "s")), F("candles")], "remove": ["banner", "long_table"]}),
  variants=[{"id": "feast", "weight": 2}, {"id": "aftermath", "weight": 1, "remove": ["barrel_rack"], "add": [F("bones_named"), M(W("barrel", "s", 0.8, "n"))]}]))
B.append(R("ruin_kitchen", ["kitchen"], ["room"], ([9, 12], [9, 12], [3.5, 5]),
  [M(W("hearth", "n", 0.2), 10.5), W("cauldron", "n", 0.8), M(W("oven", "n", 0.5)), W("butcher_block", "w", 0.2),
   W("meat_hooks", "w", 0.7), M(W("barrel", "e", 0.3)), M(W("shelf", "e", 0.6)), M(W("sack_pile", "s", 0.2, "n"))],
  [{"at": [0.8, 0.04], "kind": "cauldron_fire", "h": 1.0}, {"at": [0.2, 0.04], "kind": "hearth", "h": 1.0}],
  [[0.5, 0.8], [0.5, 0.35]], [{"at": [0.8, 0.1], "kind": "cauldron"}, {"at": [0.06, 0.2], "kind": "block"}],
  "The keep's kitchen, by the mess and the stores: a cauldron, a block and the hooks over it; the hearth, the bread oven and the stores once the kitchen is wide.",
  ents=[MAIN(), E("e", 0.85, 2.0)], cover=[{"at": [0.06, 0.2], "kind": "low"}], ambush=[{"at": [0.9, 0.1], "kind": "corner"}],
  clues=[{"at": [0.2, 0.0], "kind": "flue_draught"}], change=fch((0.0, 0.65, "wall:w", "e")),
  variants=[{"id": "plain", "weight": 2}, {"id": "well_stocked", "weight": 1, "add": [M(W("barrel", "e", 0.15)), M(W("crate", "w", 0.45))]}]))
B.append(R("ruin_armoury", ["armoury"], ["room"], ([9, 12], [9, 12], [3.5, 5]),
  [W("weapon_rack", "w", 0.3), W("weapon_rack", "w", 0.7), W("armour_stand", "n", 0.15), M(W("armour_stand", "e", 0.25)), M(W("armour_stand", "e", 0.5)),
   M(W("armour_stand", "e", 0.75)), W("chest", "n", 0.3), W("anvil", "n", 0.5), W("workbench", "n", 0.82)],
  [{"at": [0.5, 0.5], "kind": "lantern_hung", "h": 3.0}], [[0.5, 0.8], [0.5, 0.35]],
  [{"at": [0.3, 0.08], "kind": "chest"}, {"at": [0.06, 0.3], "kind": "weapon_rack"}],
  "The armoury near the barracks: racks of spears and bows, the keep's old mail on a stand (a row of them once the room is wide), a bench for mending.",
  ents=[MAIN(2.4)], cover=[{"at": [0.3, 0.05], "kind": "low"}], ambush=[{"at": [0.15, 0.1], "kind": "behind_stand"}],
  clues=[{"at": [0.82, 0.0], "kind": "maker_mark"}],
  change=fch((0.0, 0.5, "wall:w", "e"), bandits={"add": [S("loot_pile", (0.0, 0.5, "wall:w", "e")), F("bedroll")], "remove": ["armour_stand"]}),
  variants=[{"id": "stocked", "weight": 2}, {"id": "stripped", "weight": 1, "remove": ["armour_stand"], "add": [W("crate", "n", 0.15)]}]))
B.append(R("ruin_storeroom", ["storeroom", "loot_pile"], ["room", "reward"], ([9, 12], [9, 12], [3.5, 5]),
  [W("crate_stack", "n", 0.15), W("crate_stack", "n", 0.85), M(W("barrel_rack", "n", 0.5), 10.5), W("sack_pile", "w", 0.2),
   W("sack_pile", "w", 0.8), M(W("crate", "e", 0.3)), M(W("barrel", "e", 0.6)), W("lantern_post", "n", 0.65)],
  [{"at": [0.65, 0.03], "kind": "lantern", "h": 2.0}], [[0.5, 0.8], [0.5, 0.35]],
  [{"at": [0.15, 0.1], "kind": "crate"}, {"at": [0.08, 0.8], "kind": "sack"}],
  "The stores by the kitchen: crates stacked high, sacks of grain, a barrel rack once the room is wide; where the band heaps what it takes.",
  ents=[MAIN(2.4)], cover=[{"at": [0.15, 0.04], "kind": "high"}], ambush=[{"at": [0.12, 0.15], "kind": "behind_crates"}],
  clues=[{"at": [0.5, 0.0], "kind": "merchant_marks"}],
  change=fch((0.2, 1.0, "wall:s", "n"), goblins={"add": [S("loot_pile", (0.2, 1.0, "wall:s", "n")), F("bones_named")], "remove": ["lantern_post"]}),
  variants=[{"id": "stores", "weight": 2}, {"id": "loot_heaped", "weight": 2, "add": [M(W("chest", "w", 0.5)), M(W("loot_pile", "e", 0.85))]}]))
B.append(R("ruin_kennels", ["kennels"], ["room"], ([9, 12], [9, 12], [3.5, 5]),
  [W("cell_bars", "w", 0.25), W("cell_bars", "w", 0.75), W("cell_bars", "e", 0.3), M(W("cage", "n", 0.15)), M(W("cage", "n", 0.85)),
   W("feed_trough", "e", 0.8), M(W("bone_pile", "n", 0.5), 10.5), W("bones_named", "n", 0.5),
   W("meat_hooks", "n", 0.2), W("straw_pile", "n", 0.8)],
  [{"at": [0.5, 0.97], "kind": "lantern_by_door", "h": 2.0}], [[0.5, 0.8], [0.5, 0.35]],
  [{"at": [0.5, 0.12], "kind": "bones"}],
  "The kennels off the yard: barred pens along the walls, a trough, the bones thrown in at feeding; dog cages in the corners once the room is wide.",
  ents=[MAIN(2.4)], cover=[{"at": [0.15, 0.1], "kind": "high"}], ambush=[{"at": [0.05, 0.25], "kind": "pen_door"}],
  clues=[{"at": [0.95, 0.8], "kind": "claw_marks"}], change=fch((0.0, 0.5, "wall:w", "e")),
  variants=[{"id": "plain", "weight": 2}, {"id": "stable", "weight": 1, "remove": ["cage"], "add": [W("feed_trough", "n", 0.15), F("straw_pile")]}]))
B.append(R("ruin_watch_post", ["watch_post", "gate_winch"], ["room", "lever"], ([9, 12], [9, 12], [4, 6]),
  [W("winch", "n", 0.82), M(W("counterweight", "n", 0.35), 10.5), W("lever", "n", 0.7), W("chains", "n", 0.5), W("ladder", "w", 0.3),
   P("murder_hole", 0.5, 0.45), W("lantern_post", "e", 0.7), W("weapon_rack", "e", 0.3), W("barrel", "n", 0.15)],
  [{"at": [0.97, 0.7], "kind": "lantern", "h": 2.0}], [[0.5, 0.8], [0.3, 0.4], [0.7, 0.4]],
  [{"at": [0.7, 0.1], "kind": "lever_ledge"}, {"at": [0.94, 0.3], "kind": "weapon_rack"}],
  "The watch room over the gate: the winch that raised the portcullis (its counterweight once the room is wide), a murder hole in the floor, crossbows racked by the ladder up.",
  ents=[MAIN(), E("w", 0.55)], cover=[{"at": [0.82, 0.04], "kind": "low"}], ambush=[{"at": [0.05, 0.3], "kind": "ladder_top"}],
  clues=[{"at": [0.5, 0.0], "kind": "chain_wear"}], change=fch((1.0, 0.5, "wall:e", "w")),
  variants=[{"id": "plain", "weight": 2}, {"id": "lookout", "weight": 1, "add": [M(W("table", "s", 0.2, "n")), W("chair", "s", 0.35, "n")]}]))
B.append(R("ruin_cells", ["cells"], ["room"], ([9, 12], [9, 13], [3.5, 5]),
  [W("cell_bars", "w", 0.5, repeat=ALONG("w", (2, 2), 0.6)), W("cell_bars", "e", 0.5, repeat=ALONG("e", (2, 2), 0.6)),
   W("chains", "n", 0.3), W("chains", "n", 0.7), W("stocks", "n", 0.2), M(W("desk", "s", 0.2, "n")), W("lantern_post", "n", 0.8)],
  [{"at": [0.8, 0.03], "kind": "lantern", "h": 2.0}], [[0.5, 0.8], [0.5, 0.35]],
  [{"at": [0.2, 0.85], "kind": "jailer_desk"}],
  "The cells, as far from the gate as the keep allows: barred cells down both walls, chains, the stocks, the jailer's desk by the door once the room is wide.",
  ents=[MAIN(2.4)], ambush=[{"at": [0.1, 0.1], "kind": "in_cell"}], clues=[{"at": [0.0, 0.5], "kind": "scratched_days"}],
  change=fch((0.8, 1.0, "wall:s", "n")),
  variants=[{"id": "plain", "weight": 2}, {"id": "occupied", "weight": 1, "add": [W("bones_named", "n", 0.15), F("straw_pile")]}]))
B.append(R("ruin_ransom_cell", ["ransom_cell"], ["set_piece"], ([9, 12], [9, 12], [4, 6]),
  [M(W("cage", "n", 0.15)), M(W("cage", "w", 0.8)), W("cell_bars", "e", 0.45), W("cell_bars", "e", 0.8),
   W("stocks", "n", 0.78), M(W("table", "s", 0.2, "n")), W("chest", "n", 0.3), M(W("campfire", "w", 0.4)), W("lantern_post", "n", 0.55)],
  [{"at": [0.04, 0.4], "kind": "campfire", "h": 0.5}, {"at": [0.55, 0.03], "kind": "lantern", "h": 2.0}],
  [[0.5, 0.8], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.3, 0.08], "kind": "chest"}, {"at": [0.9, 0.6], "kind": "stall"}],
  "Where the band keeps the people worth a ransom: barred stalls, the stocks, a chest of their goods; cages round a guard fire and the letters on the table once the room is wide.",
  ents=[MAIN(3.0), E("e", 0.12, 2.0)], cover=[{"at": [0.78, 0.04], "kind": "low"}, {"at": [0.15, 0.06], "kind": "high"}],
  ambush=[{"at": [0.92, 0.9], "kind": "corner"}], clues=[{"at": [0.2, 0.92], "kind": "ransom_letter"}],
  change=fch((0.45, 0.0, "wall:n", "s")),
  variants=[{"id": "plain", "weight": 2}, {"id": "noble_guest", "weight": 1, "add": [M(W("bed", "s", 0.85, "e")), F("tapestry")]}]))
B.append(R("ruin_collapsed_wing", ["collapsed_wing"], ["side"], ([8, 12], [8, 12], [3, 5]),
  [W("rubble_heap", "n", 0.3), W("collapsed_beam", "w", 0.5), W("root_mass", "e", 0.4), W("rubble", "e", 0.8, "w")],
  [{"at": [0.5, 0.2], "kind": "sky_through_roof", "h": 4.0}], [[0.45, 0.8], [0.5, 0.5]], [{"at": [0.5, 0.35], "kind": "under_rubble"}],
  "A wing of the keep that fell in: heaped masonry, a roof beam across the floor, roots and daylight through the gap.",
  fight=False, ents=[MAIN(2.2), E("n", 0.8, 1.4)], ambush=[{"at": [0.15, 0.85], "kind": "behind_beam"}],
  clues=[{"at": [0.8, 0.0], "kind": "draught"}], change=ch(age={"add": [W("rubble", "s", 0.15, "n")]}, small=True),
  variants=[{"id": "plain", "weight": 2}, {"id": "burnt", "weight": 1, "remove": ["root_mass"], "add": [F("collapsed_beam")]}]))
B.append(R("ruin_lieutenant_quarters", ["lieutenant_quarters"], ["key"], ([9, 12], [9, 12], [3.5, 4.5]),
  [W("bed", "w", 0.15, "n"), W("chest", "w", 0.8, "e"), W("desk", "n", 0.78), W("chair", "n", 0.65), M(W("map_table", "e", 0.4, "w")),
   M(W("weapon_rack", "e", 0.8)), W("tapestry", "n", 0.2), W("candles", "n", 0.5)],
  [{"at": [0.5, 0.03], "kind": "candles", "h": 1.0}], [[0.5, 0.8], [0.45, 0.4]],
  [{"at": [0.78, 0.08], "kind": "desk"}, {"at": [0.08, 0.8], "kind": "chest"}],
  "The lieutenant's room, the old steward's chamber: a real bed, a desk with the chief's orders, the map of the roads they rob on its table once the room is wide.",
  ents=[MAIN(2.2)], cover=[{"at": [0.06, 0.15], "kind": "low"}], ambush=[{"at": [0.9, 0.9], "kind": "behind_door"}],
  clues=[{"at": [0.78, 0.05], "kind": "orders"}, {"at": [0.92, 0.4], "kind": "map"}], change=fch((0.0, 0.5, "wall:w", "e")),
  variants=[{"id": "plain", "weight": 2}, {"id": "hoarder", "weight": 1, "add": [M(W("loot_pile", "s", 0.2, "n"))]}]))
B.append(R("ruin_chieftain_hall", ["chieftain_hall"], ["boss"], ([13, 16], [13, 16], [5, 6]),
  [W("dais", "n", 0.5), M(W("throne", "n", 0.5), 14.5), M(W("loot_pile", "n", 0.2), 14.0), M(W("loot_pile", "n", 0.8), 14.0),
   W("brazier", "n", 0.35), W("brazier", "n", 0.65), W("banner", "w", 0.3), W("banner", "e", 0.3), W("banner", "n", 0.5),
   W("weapon_rack", "w", 0.55), W("weapon_rack", "e", 0.55), M(W("cage", "w", 0.2), 14.5), M(W("chest", "s", 0.85, "n"), 14.0),
   W("pillar", "n", 0.06), W("pillar", "n", 0.94), M(W("pillar", "s", 0.06), 14.5), M(W("pillar", "s", 0.94), 14.5)],
  [{"at": [0.35, 0.03], "kind": "brazier", "h": 1.0}, {"at": [0.65, 0.03], "kind": "brazier", "h": 1.0}],
  [[0.5, 0.75], [0.3, 0.45], [0.7, 0.45]], [{"at": [0.2, 0.1], "kind": "loot_pile"}, {"at": [0.85, 0.94], "kind": "chest"}],
  "The chief's hall in the old keep's great room: the dais between braziers under the band's colours, pillars at the corners; the chief's chair, the best of the loot, a cage and a chest once the hall is wide.",
  ents=[MAIN(4.0)], sight=[[[0.5, 1.0], [0.5, 0.04]]],
  cover=[{"at": [0.06, 0.04], "kind": "high"}, {"at": [0.94, 0.04], "kind": "high"}, {"at": [0.04, 0.55], "kind": "low"}, {"at": [0.96, 0.55], "kind": "low"}],
  ambush=[{"at": [0.06, 0.08], "kind": "behind_pillar"}, {"at": [0.94, 0.08], "kind": "behind_pillar"}],
  clues=[{"at": [0.5, 0.0], "kind": "old_arms_under_paint"}],
  change=fch((0.3, 1.0, "wall:s", "n"), 14.5, age={"remove": ["banner", "tapestry", "lantern_post"], "add": [F("bones_named")]},
             cult={"add": [P("ritual_circle", 0.5, 0.5), S("idol", (0.3, 1.0, "wall:s", "n"), 14.5), F("candles")], "remove": ["loot_pile"]}),
  variants=[{"id": "pillared", "weight": 2}, {"id": "open", "weight": 1, "remove": ["pillar"], "add": [W("palisade", "w", 0.82)]}]))
B.append(R("ruin_cellar_stair", ["cellar_stair", "undercroft_stair"], ["stair_up", "stair_down"], ([7, 10], [9, 13], [3.5, 5]),
  [W("stair_flight", "w", 0.5, "n"), W("barrel", "e", 0.2), W("barrel", "e", 0.4), W("barrel_rack", "e", 0.72),
   W("torch_sconce", "e", 0.05)],
  [{"at": [0.98, 0.05], "kind": "sconce", "h": 2.0}], [[0.6, 0.85], [0.6, 0.2]], [{"at": [0.8, 0.4], "kind": "barrel"}],
  "The stair between the keep and its cellars, barrels pushed against the wall where the steps come down.",
  fight=False, ents=[MAIN(2.4), E("n", 0.6, 2.2)], sight=[[[0.6, 1.0], [0.6, 0.0]]],
  ambush=[{"at": [0.15, 0.05], "kind": "stair_head"}], change=ch(age={"remove": ["torch_sconce"], "add": [F("rubble")]}, small=True),
  variants=[{"id": "plain", "weight": 2}, {"id": "cobwebbed", "weight": 1, "add": [W("web_mass", "s", 0.85, "n")]}]))
B.append(R("ruin_smugglers_tunnel", ["smugglers_tunnel"], ["secret"], ([6, 9], [9, 13], [3, 4]),
  [W("crate", "w", 0.2), W("sack_pile", "w", 0.5), W("ladder", "n", 0.3), W("barrel", "e", 0.4), W("lantern_post", "e", 0.7)],
  [{"at": [0.95, 0.7], "kind": "lantern", "h": 2.0}], [[0.55, 0.85], [0.55, 0.3]],
  [{"at": [0.12, 0.2], "kind": "crate"}, {"at": [0.15, 0.5], "kind": "sack"}],
  "A tunnel the keep's last steward dug to the river, found again by the band: contraband stacked along it, a ladder to a hatch.",
  fight=False, ents=[MAIN(2.0), E("n", 0.7, 1.4)], sight=[[[0.55, 1.0], [0.55, 0.0]]],
  ambush=[{"at": [0.85, 0.15], "kind": "dark_end"}], clues=[{"at": [0.5, 1.0], "kind": "hollow_wall"}],
  change=ch(age={"remove": ["lantern_post"], "add": [F("rubble")]}, small=True),
  variants=[{"id": "plain", "weight": 2}, {"id": "abandoned", "weight": 1, "remove": ["lantern_post"], "add": [W("bones_named", "w", 0.8, "e")]}]))
B.append(R("ruin_well_house", ["well_house"], ["room", "side"], ([9, 12], [9, 12], [4, 6]),
  [M(W("well", "n", 0.18), 10.5), W("chains", "n", 0.35), M(W("basin", "w", 0.5)), W("barrel", "e", 0.3), W("barrel", "e", 0.72),
   W("feed_trough", "n", 0.77), W("lantern_post", "e", 0.88)],
  [{"at": [0.97, 0.88], "kind": "lantern", "h": 2.0}], [[0.5, 0.8], [0.5, 0.35]], [{"at": [0.18, 0.12], "kind": "well_bucket"}],
  "The keep's well house, the water that made a siege bearable: a trough, barrels being filled, the well head in its corner once the house is wide.",
  ents=[MAIN(2.4), E("e", 0.15, 2.0)], cover=[{"at": [0.77, 0.04], "kind": "low"}], ambush=[{"at": [0.1, 0.1], "kind": "corner"}],
  clues=[{"at": [0.18, 0.05], "kind": "rope_down_the_well"}], change=fch((0.0, 0.8, "wall:w", "e")),
  variants=[{"id": "plain", "weight": 2}, {"id": "fouled", "weight": 1, "add": [F("bones_named"), M(W("bone_pile", "e", 0.5))], "remove": ["barrel"]}]))
doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": KIND,
  "programme": {"built_for": "a border keep's garrison round its yard; fallen to ruin, it is now an outlaw band's hold",
    "rooms": [
      {"purpose": "broken_gate", "count": [1, 1], "zone": "entry", "roles": ["entrance"], "required": True},
      {"purpose": "watch_post", "count": [0, 2], "zone": "entry", "roles": ["room"]},
      {"purpose": "gate_winch", "count": [0, 1], "zone": "entry", "roles": ["lever"]},
      {"purpose": "kennels", "count": [0, 1], "zone": "entry", "roles": ["room"]},
      {"purpose": "cellar_stair", "count": [0, 1], "zone": "entry", "roles": ["stair_up"]},
      {"purpose": "yard", "count": [1, 2], "zone": "any", "roles": ["hall"], "required": True},
      {"purpose": "barracks", "count": [1, 3], "zone": "any", "roles": ["room"], "required": True},
      {"purpose": "mess", "count": [0, 1], "zone": "any", "roles": ["room"]},
      {"purpose": "kitchen", "count": [0, 1], "zone": "any", "roles": ["room"]},
      {"purpose": "storeroom", "count": [0, 3], "zone": "any", "roles": ["room"]},
      {"purpose": "well_house", "count": [0, 1], "zone": "any", "roles": ["room", "side"]},
      {"purpose": "armoury", "count": [0, 1], "zone": "mid", "roles": ["room"]},
      {"purpose": "collapsed_wing", "count": [0, 4], "zone": "any", "roles": ["side"]},
      {"purpose": "lieutenant_quarters", "count": [0, 1], "zone": "mid", "roles": ["key"]},
      {"purpose": "feast_hall", "count": [0, 1], "zone": "mid", "roles": ["set_piece"]},
      {"purpose": "cells", "count": [0, 2], "zone": "deep", "roles": ["room"]},
      {"purpose": "ransom_cell", "count": [0, 1], "zone": "deep", "roles": ["set_piece"]},
      {"purpose": "loot_pile", "count": [0, 3], "zone": "deep", "roles": ["reward"]},
      {"purpose": "smugglers_tunnel", "count": [0, 2], "zone": "any", "roles": ["secret"]},
      {"purpose": "undercroft_stair", "count": [0, 1], "zone": "deep", "roles": ["stair_down"]},
      {"purpose": "chieftain_hall", "count": [1, 1], "zone": "deep", "roles": ["boss"], "required": True}],
    "near": [["kitchen", "mess"], ["kitchen", "storeroom"], ["kitchen", "well_house"], ["armoury", "barracks"],
             ["watch_post", "broken_gate"], ["gate_winch", "broken_gate"], ["kennels", "yard"], ["feast_hall", "kitchen"],
             ["lieutenant_quarters", "chieftain_hall"]],
    "far": [["cells", "broken_gate"], ["ransom_cell", "broken_gate"], ["smugglers_tunnel", "broken_gate"],
            ["chieftain_hall", "broken_gate"], ["loot_pile", "broken_gate"], ["kennels", "kitchen"]],
    "reuse": {"bandits": {"mess": "drinking_hall", "cells": "ransom_pens", "armoury": "loot_store", "barracks": "bunk_room"},
              "cult": {"feast_hall": "rite_hall", "cells": "sacrifice_pens", "chieftain_hall": "altar_of_the_rite"},
              "goblins": {"kennels": "wolf_pens", "barracks": "warren", "storeroom": "hoard"}}},
  "props": PROPS,
  "blueprints": B}
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(doc), sys.stdout, indent=1)
print()
