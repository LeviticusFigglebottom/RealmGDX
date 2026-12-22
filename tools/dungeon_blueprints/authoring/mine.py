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
PROPPED = {"id": "propped", "weight": 2, "add": [P("timber_prop", 0.08, 0.12), P("timber_prop", 0.92, 0.12),
                                                  P("timber_prop", 0.08, 0.88), P("timber_prop", 0.92, 0.88)]}

B = []
B.append(R("mine_adit_mouth", ["adit_mouth"], ["entrance"], ([13, 16], [13, 18], [4, 6]),
  [W("timber_frame", "s", 0.5), W("timber_frame", "n", 0.5), RAILS_AXIS,
   W("cart", "e", 0.3, "n"), W("ore_pile", "w", 0.25), W("lantern_post", "w", 0.7), W("tally_board", "e", 0.75),
   W("crate_stack", "e", 0.55)],
  [{"at": [0.5, 0.95], "kind": "daylight", "h": 4.0}, {"at": [0.03, 0.7], "kind": "lantern", "h": 2.0}],
  [[0.5, 0.8], [0.5, 0.25]], [{"at": [0.9, 0.55], "kind": "crate"}],
  "The adit where the miners walked in: rails out of the dark, a loaded cart, the tally board by the door.",
  ents=[MAIN(3.5), E("n", w=3.0)], ambush=[{"at": [0.1, 0.1], "kind": "corner"}],
  cover=[{"at": [0.9, 0.3], "kind": "low"}, {"at": [0.9, 0.55], "kind": "high"}],
  clues=[{"at": [1.0, 0.75], "kind": "tally"}],
  variants=[{"id": "plain", "weight": 3}, PROPPED, {"id": "spoil_heaped", "weight": 1, "add": [F("spoil_heap")]}]))
B.append(R("mine_headframe", ["mine_head", "shaft_top"], ["entrance", "room", "stair_up"], ([14, 18], [14, 18], [7, 10]),
  [W("headframe", "n", 0.5), W("winding_drum", "w", 0.2), W("ladder", "n", 0.72), W("rails", "e", 0.5, "n"),
   W("cart", "e", 0.75, "n"), W("tool_rack", "w", 0.6), W("barrel", "s", 0.15, "n"), W("lantern_post", "w", 0.85)],
  [{"at": [0.03, 0.85], "kind": "lantern", "h": 2.0}, {"at": [0.5, 0.1], "kind": "shaft_daylight", "h": 9.0}],
  [[0.5, 0.75], [0.35, 0.35], [0.65, 0.35]], [{"at": [0.15, 0.93], "kind": "barrel"}, {"at": [0.5, 0.27], "kind": "shaft_ledge"}],
  "The mine head: a headframe over the shaft against the far wall, the winding drum beside it, carts waiting.",
  ents=[MAIN(3.5), E("e", 0.3)], cover=[{"at": [0.1, 0.2], "kind": "high"}, {"at": [0.5, 0.1], "kind": "high"}],
  ambush=[{"at": [0.25, 0.05], "kind": "behind_headframe"}], sight=[[[0.5, 1.0], [0.5, 0.12]]],
  clues=[{"at": [0.5, 0.0], "kind": "shaft_wall"}],
  variants=[{"id": "plain", "weight": 3}, {"id": "sheds", "weight": 1, "add": [W("workbench", "e", 0.55)]}]))
B.append(R("mine_drift_junction", ["drift_junction"], ["junction"], ([7, 9], [7, 9], [3.5, 4.5]),
  [W("timber_frame", "n", 0.5), W("timber_frame", "s", 0.5), P("rails", 0.5, 0.5, "n"), P("timber_prop", 0.08, 0.08),
   P("timber_prop", 0.92, 0.92), W("torch_sconce", "w", 0.15)],
  [{"at": [0.02, 0.15], "kind": "sconce", "h": 2.0}], [[0.5, 0.5], [0.5, 0.85]], [{"at": [0.2, 0.25], "kind": "dropped_pack"}],
  "Where cross-cuts meet the main drift: timber sets, rails straight through, a sconce at the corner.",
  fight=False, ents=[MAIN(3.0), E("n"), E("e"), E("w", 0.6)], sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.5], [1.0, 0.5]]],
  ambush=[{"at": [0.85, 0.85], "kind": "corner"}],
  change=ch(age={"remove": ["torch_sconce"], "add": [P("rubble", 0.85, 0.2)]}, small=True),
  variants=[{"id": "plain", "weight": 3}, {"id": "points", "weight": 1, "add": [P("rails", 0.5, 0.5, "e")]}]))
B.append(R("mine_winding_room", ["winding_room", "winch"], ["room", "lever"], ([12, 16], [12, 16], [5, 8]),
  [W("winding_drum", "n", 0.5), W("counterweight", "n", 0.15), W("lever", "n", 0.8), W("ladder", "e", 0.15),
   W("chains", "n", 0.65), W("tool_rack", "w", 0.65), W("lantern_post", "e", 0.75), W("tally_board", "w", 0.3)],
  [{"at": [0.97, 0.75], "kind": "lantern", "h": 2.0}], [[0.3, 0.75], [0.7, 0.75], [0.5, 0.35]],
  [{"at": [0.8, 0.2], "kind": "lever_ledge"}],
  "The winding room: the great drum that wound the cage, its brake lever, a counterweight hanging in its slot.",
  ents=[MAIN(), E("e", 0.45)],
  cover=[{"at": [0.5, 0.08], "kind": "high"}], ambush=[{"at": [0.1, 0.9], "kind": "corner"}],
  clues=[{"at": [0.0, 0.3], "kind": "tally"}],
  variants=[{"id": "plain", "weight": 2}, {"id": "two_drums", "weight": 1, "add": [W("winch", "w", 0.35)]}]))
B.append(R("mine_smithy", ["smithy"], ["room"], ([13, 15], [13, 15], [4, 6]),
  [W("forge", "n", 0.3), W("bellows", "n", 0.55), W("anvil", "n", 0.75), W("quench_trough", "w", 0.3),
   W("tool_rack", "e", 0.3), W("workbench", "e", 0.7), W("barrel", "w", 0.75), W("ore_pile", "w", 0.55)],
  [{"at": [0.3, 0.05], "kind": "forge", "h": 1.2}], [[0.5, 0.75], [0.5, 0.35]],
  [{"at": [0.95, 0.7], "kind": "workbench"}, {"at": [0.3, 0.2], "kind": "forge_ash"}],
  "The smithy where picks were drawn out and sharpened: forge, bellows, anvil, quench trough, racks of tools.",
  ents=[MAIN(), E("e", 0.5)],
  cover=[{"at": [0.3, 0.06], "kind": "low"}], ambush=[{"at": [0.9, 0.1], "kind": "corner"}],
  clues=[{"at": [0.3, 0.0], "kind": "maker_mark"}],
  change=ch(goblins={"add": [F("bone_midden"), F("weapon_rack")]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "tool_heaped", "weight": 1, "add": [F("crate"), F("sack_pile")]}]))
B.append(R("mine_tool_store", ["tool_store"], ["room", "side"], ([13, 15], [13, 15], [3.5, 5]),
  [W("tool_rack", "w", 0.3), W("tool_rack", "w", 0.7), W("tool_rack", "e", 0.3), W("crate_stack", "n", 0.2),
   W("crate", "n", 0.4), W("cart", "e", 0.75, "n"), W("lantern_post", "n", 0.8)],
  [{"at": [0.8, 0.03], "kind": "lantern", "h": 2.0}], [[0.5, 0.75], [0.5, 0.35]],
  [{"at": [0.4, 0.06], "kind": "crate"}],
  "The tool store: racks of picks, shovels and wedges, spare timbers and a cart for hauling them.",
  ents=[MAIN(2.4)], cover=[{"at": [0.2, 0.06], "kind": "high"}], ambush=[{"at": [0.1, 0.9], "kind": "corner"}],
  change=ch(bandits={"add": [F("loot_pile"), F("strongbox")]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "timber_pile", "weight": 1, "add": [F("collapsed_beam")]}]))
B.append(R("mine_powder_store", ["powder_store"], ["room", "side"], ([13, 15], [13, 15], [3.5, 4.5]),
  [W("barrel_rack", "n", 0.3), W("barrel_rack", "n", 0.7), W("powder_keg_stack", "w", 0.3),
   W("powder_keg_stack", "e", 0.3), W("crate", "w", 0.65), W("shelf", "e", 0.65)],
  [{"at": [0.5, 0.98], "kind": "lantern_outside", "h": 2.0}], [[0.5, 0.8], [0.5, 0.4]],
  [{"at": [0.05, 0.65], "kind": "crate"}],
  "The powder store, kept far from the bunks: kegs on racks, no flame inside, the lamp hung outside the door.",
  ents=[MAIN(2.2)], cover=[{"at": [0.3, 0.05], "kind": "high"}], ambush=[{"at": [0.9, 0.9], "kind": "corner"}],
  clues=[{"at": [0.5, 0.0], "kind": "warning_mark"}],
  change=ch(fire={"char": True, "remove": ["powder_keg_stack", "barrel_rack"], "add": [F("rubble_heap")]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "half_used", "weight": 2, "remove": ["powder_keg_stack"], "add": [F("barrel")]}]))
B.append(R("mine_bunks", ["miners_bunks"], ["room"], ([13, 16], [13, 16], [3.5, 4.5]),
  [W("bunk", "w", 0.5, repeat={"along": "v", "n": [2, 3], "span": 0.5}),
   W("bunk", "e", 0.5, repeat={"along": "v", "n": [2, 3], "span": 0.5}),
   W("hearth", "n", 0.5), W("table", "n", 0.2), W("chest", "n", 0.82), W("lantern_post", "s", 0.2)],
  [{"at": [0.5, 0.05], "kind": "hearth", "h": 1.0}, {"at": [0.2, 0.97], "kind": "lantern", "h": 2.0}],
  [[0.5, 0.8], [0.5, 0.3]], [{"at": [0.82, 0.05], "kind": "chest"}],
  "The miners' bunks: two rows of bunks down the long walls, a hearth at the head, a table for dice.",
  ents=[MAIN(2.4)], cover=[{"at": [0.1, 0.5], "kind": "high"}, {"at": [0.9, 0.5], "kind": "high"}],
  ambush=[{"at": [0.1, 0.1], "kind": "behind_bunk"}], clues=[{"at": [0.82, 0.0], "kind": "carved_name"}],
  change=ch(goblins={"add": [F("bone_midden"), F("bedroll")], "remove": ["table"]}, beasts={"add": [F("bone_pile"), F("bone_pile")], "remove": ["lantern_post"]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "cots", "weight": 1, "remove": ["bunk"],
            "add": [W("cot", "w", 0.4, repeat={"along": "v", "n": [2, 3], "span": 0.5})]}]))
B.append(R("mine_foremans_office", ["foremans_office"], ["key", "room"], ([13, 15], [13, 15], [3.5, 4.5]),
  [W("desk", "n", 0.3), W("map_table", "e", 0.35), W("strongbox", "n", 0.7), W("shelf", "w", 0.35),
   W("tally_board", "w", 0.7), W("chair", "n", 0.45), W("lantern_post", "e", 0.75)],
  [{"at": [0.97, 0.75], "kind": "lantern", "h": 2.0}], [[0.5, 0.8], [0.45, 0.4]],
  [{"at": [0.7, 0.05], "kind": "strongbox"}, {"at": [0.3, 0.05], "kind": "desk"}],
  "The foreman's office: the desk with the shift book, the map of the workings, the strongbox with the keys.",
  ents=[MAIN(2.2)], clues=[{"at": [0.3, 0.05], "kind": "ledger"}, {"at": [0.95, 0.35], "kind": "map"}],
  change=ch(bandits={"add": [F("loot_pile"), F("bedroll")], "remove": ["tally_board"]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "cot_in_corner", "weight": 1, "add": [W("cot", "s", 0.2, "n")]}]))
B.append(R("mine_stope", ["stope", "worked_out_stope"], ["room", "side"], ([13, 16], [13, 18], [4, 7]),
  [W("ore_pile", "n", 0.3), W("spoil_heap", "n", 0.72), W("ladder", "w", 0.3), W("timber_frame", "w", 0.6, "e"),
   W("timber_frame", "e", 0.6, "w"), W("cart", "e", 0.25, "n"), P("rails", 0.5, 0.75, "n"), W("lantern_post", "w", 0.85)],
  [{"at": [0.03, 0.85], "kind": "lantern", "h": 2.0}], [[0.5, 0.85], [0.3, 0.4], [0.7, 0.4]],
  [{"at": [0.3, 0.1], "kind": "ore_pile"}],
  "A stope where the vein was followed up and out: ore piled at the face, spoil kicked back, a cart at the rail end.",
  cover=[{"at": [0.3, 0.08], "kind": "low"}, {"at": [0.72, 0.08], "kind": "low"}], ambush=[{"at": [0.95, 0.05], "kind": "ledge"}],
  clues=[{"at": [0.5, 0.0], "kind": "face_marks"}],
  change=ch(beasts={"add": [F("nest"), F("bone_midden")]}, vermin={"add": [F("egg_clutch"), F("web_mass")]}),
  variants=[{"id": "working", "weight": 2}, PROPPED,
            {"id": "worked_out", "weight": 2, "remove": ["ore_pile", "cart"], "add": [F("rubble"), F("spoil_heap")]}]))
B.append(R("mine_ore_chute", ["ore_chute"], ["room"], ([13, 15], [13, 15], [6, 9]),
  [W("ore_chute_mouth", "n", 0.5), W("ladder", "n", 0.2), W("cart", "n", 0.75, "s"), P("rails", 0.5, 0.55, "n", repeat={"along": "v", "n": [2, 2], "span": 0.4}),
   W("ore_pile", "w", 0.6), W("tool_rack", "e", 0.6), W("lantern_post", "w", 0.85)],
  [{"at": [0.03, 0.85], "kind": "lantern", "h": 2.0}], [[0.5, 0.8], [0.5, 0.35]],
  [{"at": [0.15, 0.6], "kind": "ore_pile"}],
  "Under an ore chute: the timber mouth where the stope above dropped its ore, a cart run up beneath it, a ladder beside.",
  ents=[MAIN(), E("e", 0.3)],
  cover=[{"at": [0.75, 0.08], "kind": "low"}], ambush=[{"at": [0.2, 0.05], "kind": "from_above"}],
  clues=[{"at": [0.5, 0.0], "kind": "chute_scratches"}],
  variants=[{"id": "plain", "weight": 2}, {"id": "choked", "weight": 1, "add": [F("rubble")]}]))
B.append(R("mine_pump_room", ["pump_room"], ["room", "lever"], ([12, 15], [12, 15], [5, 8]),
  [W("pump_rods", "n", 0.5), W("sluice", "n", 0.2), W("valve_wheel", "n", 0.8), W("lever", "e", 0.3),
   P("pool", 0.5, 0.35), W("drain_grate", "w", 0.6), W("walkway_rail", "w", 0.3), W("lantern_post", "e", 0.75)],
  [{"at": [0.97, 0.75], "kind": "lantern", "h": 2.0}], [[0.5, 0.8], [0.3, 0.5], [0.7, 0.5]],
  [{"at": [0.8, 0.15], "kind": "valve_ledge"}],
  "The pump room that kept the deep workings dry: the pump rods, the sluice, a valve wheel and the sump water.",
  ents=[MAIN(), E("w", 0.8)],
  cover=[{"at": [0.2, 0.05], "kind": "high"}], ambush=[{"at": [0.1, 0.9], "kind": "corner"}],
  clues=[{"at": [0.5, 0.0], "kind": "water_line"}],
  change=ch(flood={"water": 0.8, "remove": ["lantern_post", "drain_grate"]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "broken_rods", "weight": 1, "remove": ["pump_rods"], "add": [F("collapsed_beam")]}]))
B.append(R("mine_ore_cache", ["ore_cache", "sealed_stope"], ["reward", "secret"], ([7, 10], [7, 10], [3, 4]),
  [W("strongbox", "n", 0.3), W("ore_pile", "n", 0.7), W("crate", "w", 0.5), W("sack_pile", "e", 0.5),
   W("candles", "n", 0.5)],
  [{"at": [0.5, 0.03], "kind": "candles", "h": 0.5}], [[0.5, 0.8], [0.5, 0.45]],
  [{"at": [0.3, 0.15], "kind": "strongbox"}, {"at": [0.7, 0.25], "kind": "ore_pile"}],
  "A pocket where the best ore was kept back, or a stope walled up when the vein ran rich and someone meant to come back.",
  change=ch(small=True),
  fight=False, ents=[MAIN(2.0)], clues=[{"at": [0.5, 1.0], "kind": "dry_stone_wall"}],
  variants=[{"id": "cache", "weight": 2}, {"id": "sealed", "weight": 1, "add": [W("bones_named", "s", 0.2, "n")]}]))
B.append(R("mine_shaft_bottom", ["shaft_bottom", "shaft_top"], ["stair_down", "stair_up"], ([10, 14], [10, 14], [6, 10]),
  [W("ladder", "n", 0.3), W("counterweight", "n", 0.7), W("winch", "w", 0.35), W("rails", "e", 0.5, "n"),
   W("cart", "e", 0.2, "n"), W("timber_frame", "s", 0.5, "n"), W("torch_sconce", "w", 0.75)],
  [{"at": [0.02, 0.75], "kind": "sconce", "h": 2.0}, {"at": [0.5, 0.1], "kind": "shaft_light", "h": 8.0}],
  [[0.5, 0.8], [0.5, 0.4]], [{"at": [0.95, 0.2], "kind": "cart"}],
  "The foot (or head) of a shaft between workings: the ladderway, the counterweight's well, a winch for the kibble.",
  fight=False, ents=[MAIN(3.0), E("e", 0.75)], ambush=[{"at": [0.1, 0.1], "kind": "from_above"}],
  clues=[{"at": [0.3, 0.0], "kind": "shaft_wall"}],
  variants=[{"id": "plain", "weight": 2}, {"id": "sump_puddle", "weight": 1, "add": [P("drain_grate", 0.5, 0.4)]}]))
B.append(R("mine_collapsed_gallery", ["collapsed_gallery"], ["set_piece"], ([18, 24], [18, 26], [5, 8]),
  [W("rubble_heap", "n", 0.25), W("rubble_heap", "n", 0.75), W("collapsed_beam", "w", 0.3), W("collapsed_beam", "e", 0.6),
   W("cart", "e", 0.25, "s"), P("rails", 0.5, 0.6, "n", repeat={"along": "v", "n": [2, 3], "span": 0.5}),
   P("timber_prop", 0.2, 0.5), P("timber_prop", 0.8, 0.5), W("spoil_heap", "w", 0.75), W("lantern_post", "e", 0.85)],
  [{"at": [0.97, 0.85], "kind": "lantern", "h": 2.0}], [[0.5, 0.85], [0.5, 0.3], [0.3, 0.55], [0.7, 0.55]],
  [{"at": [0.9, 0.25], "kind": "overturned_cart"}, {"at": [0.5, 0.2], "kind": "under_rubble"}],
  "A long gallery where the roof came down: heaps against the far wall, beams fallen across, props still standing.",
  ents=[MAIN(3.5), E("e", 0.45), E("w", 0.55)], sight=[[[0.5, 1.0], [0.5, 0.1]], [[0.0, 0.55], [1.0, 0.35]]],
  cover=[{"at": [0.2, 0.5], "kind": "high"}, {"at": [0.8, 0.5], "kind": "high"}, {"at": [0.25, 0.06], "kind": "high"}],
  ambush=[{"at": [0.25, 0.12], "kind": "behind_rubble"}, {"at": [0.75, 0.12], "kind": "behind_rubble"}],
  clues=[{"at": [0.5, 0.0], "kind": "draught_through_rubble"}],
  variants=[{"id": "fresh_fall", "weight": 2}, {"id": "old_fall", "weight": 1, "remove": ["timber_prop"], "add": [F("root_mass")]}]))
B.append(R("mine_collapsed_face", ["collapsed_face", "worked_out_stope"], ["side", "set_piece"], ([13, 16], [13, 16], [4, 6]),
  [W("rubble_heap", "n", 0.5), W("collapsed_beam", "w", 0.4), W("timber_frame", "e", 0.4, "w"), W("ore_pile", "e", 0.7),
   W("tool_rack", "w", 0.75), W("bones_named", "n", 0.15)],
  [{"at": [0.5, 0.95], "kind": "lantern_dropped", "h": 0.3}], [[0.5, 0.8], [0.5, 0.35]],
  [{"at": [0.2, 0.2], "kind": "buried_miner"}, {"at": [0.85, 0.7], "kind": "ore_pile"}],
  "The face where the roof came in on the last shift: picks still racked, a crushed beam, a hand under the stone.",
  ents=[MAIN(), E("e", 0.2)],
  ambush=[{"at": [0.9, 0.1], "kind": "behind_rubble"}], cover=[{"at": [0.5, 0.08], "kind": "high"}],
  clues=[{"at": [0.15, 0.03], "kind": "bones"}],
  change=ch(restless_dead={"add": [F("bone_pile"), F("candles")]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "dug_at", "weight": 1, "add": [F("spoil_heap")]}]))
B.append(R("mine_flooded_sump", ["flooded_sump"], ["set_piece"], ([18, 24], [18, 24], [5, 9]),
  [P("pool", 0.3, 0.35), P("pool", 0.7, 0.35), P("pool", 0.5, 0.6), W("sluice", "n", 0.5), W("walkway_rail", "w", 0.3),
   W("walkway_rail", "e", 0.3), W("pump_rods", "n", 0.2), W("valve_wheel", "e", 0.7), W("timber_prop", "w", 0.72),
   W("lantern_post", "w", 0.85), W("cart", "n", 0.8, "s")],
  [{"at": [0.03, 0.85], "kind": "lantern", "h": 2.0}], [[0.5, 0.85], [0.3, 0.5], [0.7, 0.5]],
  [{"at": [0.8, 0.08], "kind": "half_sunk_cart"}, {"at": [0.5, 0.6], "kind": "underwater"}],
  "The sump the pumps lost: black water over the low floor, rails running into it, the sluice jammed open.",
  ents=[MAIN(3.0), E("w", 0.5)], cover=[{"at": [0.2, 0.05], "kind": "high"}],
  ambush=[{"at": [0.5, 0.35], "kind": "under_water"}], clues=[{"at": [0.5, 0.0], "kind": "water_line"}],
  change=ch(flood={"water": 1.2, "remove": ["lantern_post"]}),
  variants=[{"id": "knee_deep", "weight": 2}, {"id": "drained", "weight": 1, "remove": ["pool"], "add": [F("ore_pile")]}]))
B.append(R("mine_mother_lode", ["mother_lode"], ["boss"], ([22, 28], [22, 30], [7, 11]),
  [W("ore_pile", "n", 0.3), W("ore_pile", "n", 0.7), W("crystal_cluster", "n", 0.5), W("crystal_cluster", "w", 0.25),
   W("crystal_cluster", "e", 0.25), W("timber_frame", "w", 0.55, "e"), W("timber_frame", "e", 0.55, "w"),
   W("cart", "w", 0.8, "n"), W("winch", "e", 0.8), W("spoil_heap", "n", 0.1), W("brazier", "n", 0.9),
   P("rails", 0.5, 0.7, "n", repeat={"along": "v", "n": [2, 3], "span": 0.4})],
  [{"at": [0.5, 0.04], "kind": "crystal_glow", "h": 1.0}, {"at": [0.9, 0.04], "kind": "brazier", "h": 1.0}],
  [[0.5, 0.75], [0.3, 0.4], [0.7, 0.4]], [{"at": [0.5, 0.06], "kind": "lode"}, {"at": [0.3, 0.08], "kind": "ore_pile"}],
  "The mother lode: the vein opens into a glittering chamber the miners never finished; whatever woke here keeps it.",
  ents=[MAIN(4.0), E("e", 0.4)], sight=[[[0.5, 1.0], [0.5, 0.05]]],
  cover=[{"at": [0.3, 0.06], "kind": "low"}, {"at": [0.7, 0.06], "kind": "low"}],
  ambush=[{"at": [0.05, 0.05], "kind": "corner"}, {"at": [0.95, 0.05], "kind": "corner"}],
  clues=[{"at": [0.5, 0.0], "kind": "vein"}],
  variants=[{"id": "open", "weight": 3}, {"id": "propped", "weight": 1,
            "add": [P("timber_prop", 0.12, 0.2), P("timber_prop", 0.88, 0.2), P("timber_prop", 0.12, 0.9), P("timber_prop", 0.88, 0.9)]}]))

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
