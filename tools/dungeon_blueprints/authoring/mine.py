"""Authoring source of data/themes/fantasy/dungeons/blueprints/mine.json (run: python3 -I -B this.py > out)."""
import json, sys

KIND = "mine"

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

# what later occupants do to any room of a mine
GOBLINS = {"add": [F("bone_midden"), F("campfire")], "remove": ["tally_board"]}
BEASTS = {"add": [F("nest"), F("bone_pile")], "remove": ["lantern_post"]}
BANDITS = {"add": [F("bedroll"), F("loot_pile")]}
VERMIN = {"add": [F("egg_clutch"), F("web_mass")]}
DEAD = {"add": [F("bones_named"), F("bone_pile")], "remove": ["lantern_post"]}

def occ(**over):
    o = {"goblins": GOBLINS, "beasts": BEASTS, "bandits": BANDITS, "vermin": VERMIN, "restless_dead": DEAD}
    o.update(over)
    return o

SMALL = {"goblins": {"add": [F("bone_pile")]}, "beasts": {"add": [F("bone_pile")]}, "bandits": {"add": [F("bedroll")]},
         "vermin": {"add": [F("egg_clutch")]}, "restless_dead": {"add": [F("bones_named")], "remove": ["lantern_post"]}}

def ch(age=None, flood=None, fire=None, small=False, **over):
    return {"age": age or {"remove": ["lantern_post"], "add": [F("rubble"), F("collapsed_beam")]},
            "flood": flood or {"water": 0.4, "remove": ["lantern_post"]},
            "fire": fire or {"char": True, "remove": ["timber_frame", "tally_board"]},
            "occupant": dict(SMALL, **over) if small else occ(**over)}

# Fight rooms fit the PC generator's 9-11.75 m rooms (boss 13-14.5 m; B11, B12): at the smallest size only thin things
# along the walls and the heavy gear in two corners; more comes with "min_side" as the room is stretched. A change's
# blocking prop goes to the room's one spare spot (changes never meet, so they share it), placed from MS m.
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
    o = {"goblins": {"add": [S("campfire", spot, ms), F("bedroll")], "remove": ["tally_board"]},
         "beasts": {"add": [S("bone_pile", spot, ms), F("bones_named")], "remove": ["lantern_post"]},
         "bandits": {"add": [S("loot_pile", spot, ms), F("bedroll")]},
         "vermin": {"add": [S("egg_clutch", spot, ms)]},
         "restless_dead": {"add": [S("bone_pile", spot, ms), F("bones_named")], "remove": ["lantern_post"]}}
    o.update(over)
    return {"age": age or {"remove": ["lantern_post"], "add": [S("rubble", spot, ms)]},
            "flood": flood or {"water": 0.4, "remove": ["lantern_post"]},
            "fire": fire or {"char": True, "remove": ["timber_frame", "tally_board"]},
            "occupant": o}

# timber props against the side walls at the corners (free-standing ones would close the clear floor of a small room)
PROPPED_W = {"id": "propped", "weight": 2, "add": [W("timber_prop", "w", 0.12), W("timber_prop", "e", 0.12),
                                                    W("timber_prop", "w", 0.88), W("timber_prop", "e", 0.88)]}


def R(id, purposes, roles, size, props, lights, patrol, loot, doc, fight=True, ents=None, sight=None, cover=None,
      ambush=None, clues=None, change=None, variants=None, stretch=1.3):
    return {"id": id, "kinds": [KIND], "purposes": purposes, "roles": roles, "fight": fight,
            "size": {"w": size[0], "d": size[1], "h": size[2]}, "mirror": True, "turn": True, "stretch": stretch,
            "entrances": ents or [MAIN()], "props": props, "lights": lights,
            "sight": sight or [[[0.5, 1.0], [0.5, 0.0]]], "cover": cover or [], "patrol": patrol,
            "ambush": ambush or [], "loot": loot, "clue_spots": clues or [{"at": [0.0, 0.3], "kind": "wall"}],
            "change": change or ch(), "variants": variants, "doc": doc}

PROPS = {
    "ore_chute_mouth": {"size": [1.6, 1.0, 2.6], "blocks": True, "cover": "high", "light": False, "climb": False},
    "pump_rods": {"size": [1.2, 0.8, 3.0], "blocks": True, "cover": "", "light": False, "climb": False},
    "powder_keg_stack": {"size": [1.4, 1.0, 1.2], "blocks": True, "cover": "low", "light": False, "climb": False},
}

RAILS_AXIS = P("rails", 0.5, 0.5, "n", repeat={"along": "v", "n": [2, 3], "span": 0.5})

B = []
B.append(R("mine_adit_mouth", ["adit_mouth"], ["entrance"], ([9, 12], [9, 12], [4, 6]),
  [W("timber_frame", "s", 0.5), W("timber_frame", "n", 0.5), RAILS_AXIS,
   M(W("cart", "e", 0.3, "n")), M(W("ore_pile", "w", 0.25)), W("lantern_post", "w", 0.7), W("tally_board", "e", 0.75),
   W("crate_stack", "n", 0.15), W("crate", "n", 0.85)],
  [{"at": [0.5, 0.95], "kind": "daylight", "h": 4.0}, {"at": [0.03, 0.7], "kind": "lantern", "h": 2.0}],
  [[0.5, 0.8], [0.5, 0.25]], [{"at": [0.15, 0.08], "kind": "crate"}],
  "The adit where the miners walked in: rails out of the dark, crates by the far frame, the tally board by the door; a loaded cart and the ore heap once the adit is wide.",
  ents=[MAIN(3.5), E("n", w=3.0)], ambush=[{"at": [0.1, 0.1], "kind": "corner"}],
  cover=[{"at": [0.15, 0.04], "kind": "high"}, {"at": [0.85, 0.04], "kind": "low"}],
  clues=[{"at": [1.0, 0.75], "kind": "tally"}], change=fch((0.0, 0.55, "wall:w", "e")),
  variants=[{"id": "plain", "weight": 3}, PROPPED_W, {"id": "spoil_heaped", "weight": 1, "add": [M(W("spoil_heap", "s", 0.88, "n"))]}]))
B.append(R("mine_headframe", ["mine_head", "shaft_top"], ["entrance", "room", "stair_up"], ([9, 12], [9, 12], [4, 6]),
  [W("timber_frame", "n", 0.5), W("winch", "n", 0.15), W("ladder", "n", 0.72), W("rails", "e", 0.5, "n"),
   M(W("winding_drum", "e", 0.75)), M(W("cart", "e", 0.55, "n")), W("tool_rack", "w", 0.6), W("barrel", "w", 0.25), W("lantern_post", "w", 0.85)],
  [{"at": [0.03, 0.85], "kind": "lantern", "h": 2.0}, {"at": [0.5, 0.05], "kind": "shaft_daylight", "h": 4.0}],
  [[0.5, 0.75], [0.35, 0.35], [0.65, 0.35]], [{"at": [0.08, 0.25], "kind": "barrel"}, {"at": [0.5, 0.08], "kind": "shaft_ledge"}],
  "The mine head: the shaft collar in the far wall framed in timber with its ladderway and winch, the winding drum and the waiting cart once the room is wide.",
  ents=[MAIN(3.5), E("e", 0.3)], cover=[{"at": [0.15, 0.04], "kind": "low"}, {"at": [0.94, 0.75], "kind": "high"}],
  ambush=[{"at": [0.25, 0.05], "kind": "behind_winch"}], sight=[[[0.5, 1.0], [0.5, 0.05]]],
  clues=[{"at": [0.5, 0.0], "kind": "shaft_wall"}], change=fch((0.5, 0.0, "wall:n", "s")),
  variants=[{"id": "plain", "weight": 3}, {"id": "sheds", "weight": 1, "add": [M(W("workbench", "s", 0.85, "n"))]}]))
B.append(R("mine_drift_junction", ["drift_junction"], ["junction"], ([7, 9], [7, 9], [3.5, 4.5]),
  [W("timber_frame", "n", 0.5), W("timber_frame", "s", 0.5), P("rails", 0.5, 0.5, "n"), P("timber_prop", 0.08, 0.08),
   P("timber_prop", 0.92, 0.92), W("torch_sconce", "w", 0.15)],
  [{"at": [0.02, 0.15], "kind": "sconce", "h": 2.0}], [[0.5, 0.5], [0.5, 0.85]], [{"at": [0.2, 0.25], "kind": "dropped_pack"}],
  "Where cross-cuts meet the main drift: timber sets, rails straight through, a sconce at the corner.",
  fight=False, ents=[MAIN(3.0), E("n"), E("e"), E("w", 0.6)], sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.5], [1.0, 0.5]]],
  ambush=[{"at": [0.85, 0.85], "kind": "corner"}],
  change=ch(age={"remove": ["torch_sconce"], "add": [P("rubble", 0.85, 0.2)]}, small=True),
  variants=[{"id": "plain", "weight": 3}, {"id": "points", "weight": 1, "add": [P("rails", 0.5, 0.5, "e")]}]))
B.append(R("mine_winding_room", ["winding_room", "winch"], ["room", "lever"], ([9, 12], [9, 12], [4, 6]),
  [M(W("winding_drum", "n", 0.8), 10.5), W("winch", "n", 0.15), M(W("counterweight", "w", 0.3)), W("lever", "n", 0.8), W("ladder", "e", 0.15),
   W("chains", "n", 0.65), W("tool_rack", "w", 0.65), W("lantern_post", "e", 0.75), W("tally_board", "w", 0.3)],
  [{"at": [0.97, 0.75], "kind": "lantern", "h": 2.0}], [[0.3, 0.75], [0.7, 0.75], [0.5, 0.35]],
  [{"at": [0.8, 0.08], "kind": "lever_ledge"}],
  "The winding room: the winch and its brake lever, the great drum that wound the cage and its counterweight once the room is wide.",
  ents=[MAIN(), E("e", 0.45)],
  cover=[{"at": [0.15, 0.04], "kind": "low"}], ambush=[{"at": [0.1, 0.9], "kind": "corner"}],
  clues=[{"at": [0.0, 0.3], "kind": "tally"}], change=fch((1.0, 0.25, "wall:e", "w")),
  variants=[{"id": "plain", "weight": 2}, {"id": "two_drums", "weight": 1, "add": [M(W("winch", "s", 0.85, "n"))]}]))
B.append(R("mine_smithy", ["smithy"], ["room"], ([9, 12], [9, 12], [4, 6]),
  [M(W("forge", "n", 0.2), 10.5), M(W("bellows", "n", 0.4), 10.5), W("anvil", "n", 0.5), W("quench_trough", "w", 0.3),
   W("tool_rack", "w", 0.1), M(W("workbench", "e", 0.75)), W("barrel", "w", 0.75), M(W("ore_pile", "n", 0.82), 10.5)],
  [{"at": [0.2, 0.05], "kind": "forge", "h": 1.2}], [[0.5, 0.75], [0.5, 0.35]],
  [{"at": [0.95, 0.75], "kind": "workbench"}, {"at": [0.2, 0.12], "kind": "forge_ash"}],
  "The smithy where picks were drawn out and sharpened: anvil, quench trough, racks of tools; the forge and its bellows once the room is wide.",
  ents=[MAIN(), E("e", 0.5)],
  cover=[{"at": [0.06, 0.3], "kind": "low"}], ambush=[{"at": [0.9, 0.1], "kind": "corner"}],
  clues=[{"at": [0.2, 0.0], "kind": "maker_mark"}],
  change=fch((0.0, 0.55, "wall:w", "e"), goblins={"add": [S("weapon_rack", (0.0, 0.55, "wall:w", "e")), F("bedroll")], "remove": ["tally_board"]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "tool_heaped", "weight": 1, "add": [M(W("crate", "s", 0.15, "n")), M(W("sack_pile", "s", 0.85, "n"))]}]))
B.append(R("mine_tool_store", ["tool_store"], ["room", "side"], ([9, 12], [9, 12], [3.5, 5]),
  [W("tool_rack", "w", 0.3), W("tool_rack", "w", 0.7), W("tool_rack", "e", 0.3), W("crate_stack", "n", 0.2),
   W("crate", "n", 0.8), M(W("cart", "e", 0.75, "n")), W("lantern_post", "n", 0.7)],
  [{"at": [0.7, 0.03], "kind": "lantern", "h": 2.0}], [[0.5, 0.75], [0.5, 0.35]],
  [{"at": [0.8, 0.06], "kind": "crate"}],
  "The tool store: racks of picks, shovels and wedges, spare timbers, and a cart for hauling them once the store is wide.",
  ents=[MAIN(2.4)], cover=[{"at": [0.2, 0.06], "kind": "high"}], ambush=[{"at": [0.1, 0.9], "kind": "corner"}],
  change=fch((1.0, 0.55, "wall:e", "w")),
  variants=[{"id": "plain", "weight": 2}, {"id": "timber_pile", "weight": 1, "add": [M(W("collapsed_beam", "n", 0.5), 10.5)]}]))
B.append(R("mine_powder_store", ["powder_store"], ["room", "side"], ([9, 12], [9, 12], [3.5, 4.5]),
  [W("barrel_rack", "n", 0.18), W("barrel_rack", "n", 0.82), W("powder_keg_stack", "w", 0.2),
   M(W("powder_keg_stack", "e", 0.3)), W("crate", "w", 0.8), M(W("shelf", "e", 0.65))],
  [{"at": [0.5, 0.98], "kind": "lantern_outside", "h": 2.0}], [[0.5, 0.8], [0.5, 0.4]],
  [{"at": [0.05, 0.8], "kind": "crate"}],
  "The powder store, kept far from the bunks: kegs on racks, no flame inside, the lamp hung outside the door.",
  ents=[MAIN(2.2)], cover=[{"at": [0.18, 0.04], "kind": "high"}], ambush=[{"at": [0.9, 0.9], "kind": "corner"}],
  clues=[{"at": [0.5, 0.0], "kind": "warning_mark"}],
  change=fch((0.5, 0.0, "wall:n", "s"), fire={"char": True, "remove": ["powder_keg_stack", "barrel_rack"], "add": [S("rubble", (0.5, 0.0, "wall:n", "s"))]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "half_used", "weight": 2, "remove": ["powder_keg_stack"], "add": [W("barrel", "w", 0.2)]}]))
B.append(R("mine_bunks", ["miners_bunks"], ["room"], ([9, 12], [9, 12], [3.5, 4.5]),
  [W("bunk", "w", 0.15, "n"), W("bunk", "w", 0.85, "n"), M(W("bunk", "e", 0.15, "n")), M(W("bunk", "e", 0.85, "n")),
   M(W("hearth", "n", 0.5), 10.5), M(W("table", "n", 0.25)), W("chest", "n", 0.82), W("lantern_post", "n", 0.65)],
  [{"at": [0.5, 0.05], "kind": "hearth", "h": 1.0}, {"at": [0.65, 0.03], "kind": "lantern", "h": 2.0}],
  [[0.5, 0.8], [0.5, 0.3]], [{"at": [0.82, 0.05], "kind": "chest"}],
  "The miners' bunks: bunks along the long walls (both, once the room is wide), the hearth at the head and a table for dice in a bigger room.",
  ents=[MAIN(2.4)], cover=[{"at": [0.06, 0.15], "kind": "high"}, {"at": [0.06, 0.85], "kind": "high"}],
  ambush=[{"at": [0.1, 0.3], "kind": "behind_bunk"}], clues=[{"at": [0.82, 0.0], "kind": "carved_name"}],
  change=fch((0.0, 0.5, "wall:w", "e"), goblins={"add": [S("bone_pile", (0.0, 0.5, "wall:w", "e")), F("bedroll")], "remove": ["table"]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "cots", "weight": 1, "remove": ["bunk"],
            "add": [W("cot", "w", 0.15, "n"), W("cot", "w", 0.85, "n"), M(W("cot", "e", 0.15, "n")), M(W("cot", "e", 0.85, "n"))]}]))
B.append(R("mine_foremans_office", ["foremans_office"], ["key", "room"], ([9, 12], [9, 12], [3.5, 4.5]),
  [W("desk", "n", 0.22), M(W("map_table", "e", 0.35)), W("strongbox", "n", 0.7), W("shelf", "w", 0.35),
   W("tally_board", "w", 0.7), W("chair", "n", 0.4), W("lantern_post", "e", 0.75)],
  [{"at": [0.97, 0.75], "kind": "lantern", "h": 2.0}], [[0.5, 0.8], [0.45, 0.4]],
  [{"at": [0.7, 0.05], "kind": "strongbox"}, {"at": [0.22, 0.05], "kind": "desk"}],
  "The foreman's office: the desk with the shift book, the strongbox with the keys, the map of the workings on its table once the office is wide.",
  ents=[MAIN(2.2)], clues=[{"at": [0.22, 0.05], "kind": "ledger"}, {"at": [0.0, 0.7], "kind": "map"}],
  change=fch((0.0, 0.7, "wall:w", "e"), bandits={"add": [S("loot_pile", (0.0, 0.7, "wall:w", "e")), F("bedroll")], "remove": ["tally_board"]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "cot_in_corner", "weight": 1, "add": [W("cot", "n", 0.86, "e")]}]))
B.append(R("mine_stope", ["stope", "worked_out_stope"], ["room", "side"], ([9, 12], [9, 13], [4, 6]),
  [M(W("ore_pile", "n", 0.2), 10.5), M(W("spoil_heap", "n", 0.8)), W("ladder", "w", 0.3), W("timber_frame", "w", 0.6, "e"),
   W("timber_frame", "e", 0.6, "w"), M(W("cart", "e", 0.4, "n")), P("rails", 0.5, 0.75, "n"), W("lantern_post", "w", 0.72)],
  [{"at": [0.03, 0.72], "kind": "lantern", "h": 2.0}], [[0.5, 0.85], [0.3, 0.4], [0.7, 0.4]],
  [{"at": [0.2, 0.1], "kind": "ore_pile"}],
  "A stope where the vein was followed up and out: timbered walls, rails to the face; ore piled at the face, spoil kicked back and a cart at the rail end once the stope is wide.",
  cover=[{"at": [0.2, 0.06], "kind": "low"}, {"at": [0.8, 0.08], "kind": "low"}], ambush=[{"at": [0.95, 0.05], "kind": "ledge"}],
  clues=[{"at": [0.5, 0.0], "kind": "face_marks"}], change=fch((0.0, 0.5, "wall:w", "e")),
  variants=[{"id": "working", "weight": 2}, PROPPED_W,
            {"id": "worked_out", "weight": 2, "remove": ["ore_pile", "cart"], "add": [M(W("rubble", "n", 0.2), 10.5), F("bones_named")]}]))
B.append(R("mine_ore_chute", ["ore_chute"], ["room"], ([9, 12], [9, 12], [4, 6]),
  [W("ore_chute_mouth", "n", 0.18), W("ladder", "n", 0.35), M(W("cart", "w", 0.45, "n")), P("rails", 0.5, 0.55, "n", repeat={"along": "v", "n": [2, 2], "span": 0.4}),
   M(W("ore_pile", "n", 0.8), 10.5), W("tool_rack", "e", 0.6), W("lantern_post", "w", 0.85)],
  [{"at": [0.03, 0.85], "kind": "lantern", "h": 2.0}], [[0.5, 0.8], [0.5, 0.35]],
  [{"at": [0.8, 0.1], "kind": "ore_pile"}],
  "Under an ore chute: the timber mouth where the stope above dropped its ore, a ladder beside; the ore heap and a waiting cart once the room is wide.",
  ents=[MAIN(), E("e", 0.3)],
  cover=[{"at": [0.18, 0.04], "kind": "high"}], ambush=[{"at": [0.2, 0.05], "kind": "from_above"}],
  clues=[{"at": [0.18, 0.0], "kind": "chute_scratches"}], change=fch((1.0, 0.85, "wall:e", "w")),
  variants=[{"id": "plain", "weight": 2}, {"id": "choked", "weight": 1, "add": [M(W("rubble", "n", 0.5))]}]))
B.append(R("mine_pump_room", ["pump_room"], ["room", "lever"], ([9, 12], [9, 12], [4, 6]),
  [W("pump_rods", "n", 0.2), M(W("sluice", "n", 0.5), 10.5), W("valve_wheel", "n", 0.8), W("lever", "e", 0.3),
   P("pool", 0.5, 0.35), W("drain_grate", "w", 0.6), W("walkway_rail", "w", 0.3), W("lantern_post", "e", 0.75)],
  [{"at": [0.97, 0.75], "kind": "lantern", "h": 2.0}], [[0.5, 0.8], [0.3, 0.5], [0.7, 0.5]],
  [{"at": [0.8, 0.08], "kind": "valve_ledge"}],
  "The pump room that kept the deep workings dry: the pump rods, a valve wheel and the sump water, the sluice once the room is wide.",
  ents=[MAIN(), E("w", 0.8)],
  cover=[{"at": [0.2, 0.04], "kind": "high"}], ambush=[{"at": [0.1, 0.9], "kind": "corner"}],
  clues=[{"at": [0.5, 0.0], "kind": "water_line"}],
  change=fch((1.0, 0.4, "wall:e", "w"), flood={"water": 0.8, "remove": ["lantern_post", "drain_grate"]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "broken_rods", "weight": 1, "remove": ["pump_rods"], "add": [W("collapsed_beam", "n", 0.2)]}]))
B.append(R("mine_ore_cache", ["ore_cache", "sealed_stope"], ["reward", "secret"], ([7, 10], [7, 10], [3, 4]),
  [W("strongbox", "n", 0.3), W("ore_pile", "n", 0.7), W("crate", "w", 0.5), W("sack_pile", "e", 0.5),
   W("candles", "n", 0.5)],
  [{"at": [0.5, 0.03], "kind": "candles", "h": 0.5}], [[0.5, 0.8], [0.5, 0.45]],
  [{"at": [0.3, 0.15], "kind": "strongbox"}, {"at": [0.7, 0.25], "kind": "ore_pile"}],
  "A pocket where the best ore was kept back, or a stope walled up when the vein ran rich and someone meant to come back.",
  change=ch(small=True),
  fight=False, ents=[MAIN(2.0)], clues=[{"at": [0.5, 1.0], "kind": "dry_stone_wall"}],
  variants=[{"id": "cache", "weight": 2}, {"id": "sealed", "weight": 1, "add": [W("bones_named", "s", 0.2, "n")]}]))
B.append(R("mine_shaft_bottom", ["shaft_bottom", "shaft_top"], ["stair_down", "stair_up"], ([9, 12], [9, 12], [4, 6]),
  [W("ladder", "n", 0.3), W("counterweight", "n", 0.7), W("winch", "w", 0.35), W("rails", "e", 0.5, "n"),
   W("cart", "e", 0.2, "n"), W("timber_frame", "s", 0.5, "n"), W("torch_sconce", "w", 0.75)],
  [{"at": [0.02, 0.75], "kind": "sconce", "h": 2.0}, {"at": [0.5, 0.1], "kind": "shaft_light", "h": 4.0}],
  [[0.5, 0.8], [0.5, 0.4]], [{"at": [0.95, 0.2], "kind": "cart"}],
  "The foot (or head) of a shaft between workings: the ladderway, the counterweight's well, a winch for the kibble.",
  fight=False, ents=[MAIN(3.0), E("e", 0.75)], ambush=[{"at": [0.1, 0.1], "kind": "from_above"}],
  clues=[{"at": [0.3, 0.0], "kind": "shaft_wall"}],
  variants=[{"id": "plain", "weight": 2}, {"id": "sump_puddle", "weight": 1, "add": [P("drain_grate", 0.5, 0.4)]}]))
B.append(R("mine_collapsed_gallery", ["collapsed_gallery"], ["set_piece"], ([9, 12], [9, 14], [4, 6]),
  [M(W("rubble", "n", 0.2), 10.5), M(W("rubble", "n", 0.8), 10.5), W("collapsed_beam", "w", 0.2, "e"), M(W("collapsed_beam", "e", 0.8, "w")),
   M(W("cart", "e", 0.2, "s")), P("rails", 0.5, 0.5, "n", repeat={"along": "v", "n": [2, 2], "span": 0.4}),
   W("timber_prop", "n", 0.35), W("timber_prop", "n", 0.65), W("lantern_post", "w", 0.9)],
  [{"at": [0.03, 0.9], "kind": "lantern", "h": 2.0}], [[0.5, 0.85], [0.5, 0.3], [0.3, 0.55], [0.7, 0.55]],
  [{"at": [0.9, 0.2], "kind": "overturned_cart"}, {"at": [0.2, 0.08], "kind": "under_rubble"}],
  "A gallery where the roof came down: a beam fallen along the wall, props still standing at the far end; heaps against the far wall and an overturned cart once the gallery is wide.",
  ents=[MAIN(3.5), E("e", 0.45), E("w", 0.55)], sight=[[[0.5, 1.0], [0.5, 0.1]], [[0.0, 0.55], [1.0, 0.35]]],
  cover=[{"at": [0.35, 0.03], "kind": "high"}, {"at": [0.65, 0.03], "kind": "high"}, {"at": [0.04, 0.2], "kind": "low"}],
  ambush=[{"at": [0.25, 0.12], "kind": "behind_rubble"}, {"at": [0.75, 0.12], "kind": "behind_rubble"}],
  clues=[{"at": [0.5, 0.0], "kind": "draught_through_rubble"}], change=fch((0.0, 0.75, "wall:w", "e")),
  variants=[{"id": "fresh_fall", "weight": 2}, {"id": "old_fall", "weight": 1, "remove": ["timber_prop"], "add": [W("timber_frame", "n", 0.5), F("bones_named")]}]))
B.append(R("mine_collapsed_face", ["collapsed_face", "worked_out_stope"], ["side", "set_piece"], ([9, 12], [9, 12], [4, 6]),
  [M(W("rubble", "n", 0.5)), W("collapsed_beam", "w", 0.2, "e"), W("timber_frame", "e", 0.4, "w"), M(W("ore_pile", "e", 0.7)),
   W("tool_rack", "w", 0.75), W("bones_named", "n", 0.15)],
  [{"at": [0.5, 0.95], "kind": "lantern_dropped", "h": 0.3}], [[0.5, 0.8], [0.5, 0.35]],
  [{"at": [0.2, 0.25], "kind": "buried_miner"}, {"at": [0.85, 0.7], "kind": "ore_pile"}],
  "The face where the roof came in on the last shift: picks still racked, a crushed beam, a hand under the stone.",
  ents=[MAIN(), E("e", 0.2)],
  ambush=[{"at": [0.9, 0.1], "kind": "behind_rubble"}], cover=[{"at": [0.04, 0.2], "kind": "low"}],
  clues=[{"at": [0.15, 0.03], "kind": "bones"}],
  change=fch((0.8, 0.0, "wall:n", "s"), restless_dead={"add": [S("bone_pile", (0.8, 0.0, "wall:n", "s")), F("candles")], "remove": ["lantern_post"]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "dug_at", "weight": 1, "add": [M(W("spoil_heap", "n", 0.2))]}]))
B.append(R("mine_flooded_sump", ["flooded_sump"], ["set_piece"], ([9, 12], [9, 12], [4, 6]),
  [P("pool", 0.3, 0.35), P("pool", 0.7, 0.35), P("pool", 0.5, 0.6), M(W("sluice", "n", 0.5), 10.5), W("walkway_rail", "w", 0.2),
   W("walkway_rail", "e", 0.3), W("pump_rods", "n", 0.2), W("valve_wheel", "e", 0.7), W("timber_prop", "w", 0.72),
   W("lantern_post", "w", 0.85), M(W("cart", "n", 0.8, "e"), 10.5)],
  [{"at": [0.03, 0.85], "kind": "lantern", "h": 2.0}], [[0.5, 0.85], [0.3, 0.5], [0.7, 0.5]],
  [{"at": [0.8, 0.08], "kind": "half_sunk_cart"}, {"at": [0.5, 0.6], "kind": "underwater"}],
  "The sump the pumps lost: black water over the low floor, rails running into it, the pump rods idle (the sluice jammed open, a cart half sunk, in a bigger sump).",
  ents=[MAIN(3.0), E("w", 0.5)], cover=[{"at": [0.2, 0.04], "kind": "high"}],
  ambush=[{"at": [0.5, 0.35], "kind": "under_water"}], clues=[{"at": [0.5, 0.0], "kind": "water_line"}],
  change=fch((1.0, 0.55, "wall:e", "w"), flood={"water": 1.2, "remove": ["lantern_post"]}),
  variants=[{"id": "knee_deep", "weight": 2}, {"id": "drained", "weight": 1, "remove": ["pool"], "add": [M(W("ore_pile", "s", 0.2, "n"))]}]))
B.append(R("mine_mother_lode", ["mother_lode"], ["boss"], ([13, 16], [13, 16], [5, 6]),
  [M(W("ore_pile", "n", 0.25), 14.5), M(W("ore_pile", "n", 0.75), 14.5), M(W("crystal_cluster", "n", 0.5), 14.0), W("crystal_cluster", "n", 0.1),
   W("crystal_cluster", "w", 0.25), W("crystal_cluster", "w", 0.75), M(W("crystal_cluster", "e", 0.25), 14.5),
   W("timber_frame", "w", 0.55, "e"), W("timber_frame", "e", 0.55, "w"),
   M(W("cart", "w", 0.5, "n"), 14.5), M(W("winch", "e", 0.8), 14.5), W("brazier", "n", 0.9),
   P("rails", 0.5, 0.6, "n", repeat={"along": "v", "n": [2, 2], "span": 0.3})],
  [{"at": [0.1, 0.04], "kind": "crystal_glow", "h": 1.0}, {"at": [0.9, 0.04], "kind": "brazier", "h": 1.0}],
  [[0.5, 0.75], [0.3, 0.4], [0.7, 0.4]], [{"at": [0.5, 0.06], "kind": "lode"}, {"at": [0.25, 0.08], "kind": "ore_pile"}],
  "The mother lode: the vein opens into a glittering chamber the miners never finished, crystal along the walls, ore heaped and gear left once the chamber is wide; whatever woke here keeps it.",
  ents=[MAIN(4.0), E("e", 0.4)], sight=[[[0.5, 1.0], [0.5, 0.05]]],
  cover=[{"at": [0.04, 0.25], "kind": "high"}, {"at": [0.04, 0.75], "kind": "high"}],
  ambush=[{"at": [0.05, 0.05], "kind": "corner"}, {"at": [0.95, 0.05], "kind": "corner"}],
  clues=[{"at": [0.5, 0.0], "kind": "vein"}],
  change=fch((0.6, 0.0, "wall:n", "s"), 14.5, age={"remove": ["lantern_post"], "add": [S("collapsed_beam", (0.2, 1.0, "wall:s", "n"), 14.5)]},
             vermin={"add": [S("web_mass", (1.0, 0.62, "wall:e", "w"), 14.5)]}),
  variants=[{"id": "open", "weight": 3}, {"id": "propped", "weight": 1,
            "add": [W("timber_prop", "w", 0.12), W("timber_prop", "w", 0.4), W("timber_prop", "w", 0.92), M(W("timber_prop", "e", 0.92), 14.5)]}]))
doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": KIND,
  "programme": {"built_for": "miners driving drifts after a metal vein, with a winding shaft, a smithy and bunks underground",
    "rooms": [
      {"purpose": "adit_mouth", "count": [1, 1], "zone": "entry", "roles": ["entrance"], "required": True},
      {"purpose": "mine_head", "count": [0, 1], "zone": "entry", "roles": ["entrance", "room"]},
      {"purpose": "drift_junction", "count": [1, 10], "zone": "any", "roles": ["junction"]},
      {"purpose": "foremans_office", "count": [0, 1], "zone": "entry", "roles": ["key", "room"]},
      {"purpose": "miners_bunks", "count": [0, 2], "zone": "entry", "roles": ["room"]},
      {"purpose": "smithy", "count": [0, 1], "zone": "entry", "roles": ["room"]},
      {"purpose": "tool_store", "count": [0, 2], "zone": "entry", "roles": ["room", "side"]},
      {"purpose": "winding_room", "count": [0, 1], "zone": "any", "roles": ["room", "lever"]},
      {"purpose": "winch", "count": [0, 2], "zone": "any", "roles": ["lever"]},
      {"purpose": "powder_store", "count": [0, 1], "zone": "mid", "roles": ["room", "side"]},
      {"purpose": "ore_chute", "count": [0, 3], "zone": "mid", "roles": ["room"]},
      {"purpose": "stope", "count": [1, 8], "zone": "any", "roles": ["room", "side"], "required": True},
      {"purpose": "worked_out_stope", "count": [0, 6], "zone": "any", "roles": ["side", "room", "set_piece"]},
      {"purpose": "pump_room", "count": [0, 1], "zone": "deep", "roles": ["room", "lever"]},
      {"purpose": "ore_cache", "count": [0, 3], "zone": "mid", "roles": ["reward"]},
      {"purpose": "sealed_stope", "count": [0, 3], "zone": "any", "roles": ["secret"]},
      {"purpose": "shaft_top", "count": [0, 1], "zone": "entry", "roles": ["stair_up"]},
      {"purpose": "shaft_bottom", "count": [0, 1], "zone": "deep", "roles": ["stair_down"]},
      {"purpose": "collapsed_gallery", "count": [0, 1], "zone": "mid", "roles": ["set_piece"]},
      {"purpose": "collapsed_face", "count": [0, 2], "zone": "deep", "roles": ["side", "set_piece"]},
      {"purpose": "flooded_sump", "count": [0, 1], "zone": "deep", "roles": ["set_piece"]},
      {"purpose": "mother_lode", "count": [1, 1], "zone": "deep", "roles": ["boss"], "required": True}],
    "near": [["smithy", "tool_store"], ["winding_room", "shaft_top"], ["mine_head", "adit_mouth"], ["foremans_office", "adit_mouth"],
             ["miners_bunks", "adit_mouth"], ["ore_chute", "stope"], ["pump_room", "flooded_sump"], ["winding_room", "mine_head"]],
    "far": [["miners_bunks", "powder_store"], ["smithy", "powder_store"], ["adit_mouth", "mother_lode"], ["foremans_office", "collapsed_face"]],
    "reuse": {"goblins": {"miners_bunks": "warren_den", "smithy": "goblin_forge", "drift_junction": "toll_post"},
              "beasts": {"worked_out_stope": "lair", "stope": "den"},
              "bandits": {"foremans_office": "chief_quarters", "tool_store": "stash", "adit_mouth": "lookout"},
              "vermin": {"stope": "nest", "powder_store": "nest"},
              "restless_dead": {"collapsed_face": "miners_grave", "miners_bunks": "risen_shift"}}},
  "props": PROPS,
  "blueprints": B}
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(doc), sys.stdout, indent=1)
print()
