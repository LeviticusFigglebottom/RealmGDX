"""Authoring source of data/themes/fantasy/dungeons/blueprints/barrow.json (run: python3 -I -B this.py > out)."""
import json, sys

KIND = "barrow"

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

def ALONG(side, n=(2, 3), span=0.6, at=0.5):
    return {"along": "v" if side in ("w", "e") else "u", "n": list(n), "span": span}

# what later occupants do to any room of a barrow
DEAD = {"add": [F("bone_pile"), F("bones_named")], "remove": ["candles"]}
ROBBERS = {"add": [F("spoil_heap"), F("sack_pile")], "remove": ["grave_goods"]}
CULT = {"add": [P("ritual_circle", 0.5, 0.55), F("idol"), F("candles")]}

def occ(**over):
    o = {"restless_dead": DEAD, "grave_robbers": ROBBERS, "cult": CULT}
    o.update(over)
    return o

SMALL = {"restless_dead": {"add": [F("bones_named")], "remove": ["candles"]},
         "grave_robbers": {"add": [F("sack_pile")], "remove": ["grave_goods"]},
         "cult": {"add": [F("candles"), F("offering_bowl")]}}

def ch(age=None, flood=None, fire=None, small=False, **over):
    return {"age": age or {"remove": ["candles", "torch_sconce"], "add": [F("rubble"), F("root_mass")]},
            "flood": flood or {"water": 0.3, "remove": ["candles", "offering_bowl"]},
            "fire": fire or {"char": True, "remove": ["banner", "grave_goods"]},
            "occupant": dict(SMALL, **over) if small else occ(**over)}

# Fight rooms fit the PC generator's 9-11.75 m rooms (boss 13-14.5 m; B11, B12): at the smallest size only thin things
# along the walls and the heavy pieces in two corners; more comes with "min_side" as the room is stretched. A change's
# blocking prop goes to the room's one spare spot (changes never meet, so they share it), placed from MS m.
MS = 11.0

def S(pid, spot, ms=MS):
    """A blocking prop at a fight room's spare spot (u, v, anchor, facing), placed from ms m."""
    u, v, anchor, facing = spot
    return {"id": pid, "at": [u, v], "facing": facing, "anchor": anchor, "min_side": ms}

def fch(spot, ms=MS, age=None, **over):
    """ch() for a fight room: every blocking add at the spare spot."""
    o = {"restless_dead": {"add": [S("bone_pile", spot, ms), F("bones_named")], "remove": ["candles"]},
         "grave_robbers": {"add": [S("sack_pile", spot, ms)], "remove": ["grave_goods"]},
         "cult": {"add": [P("ritual_circle", 0.5, 0.55), S("idol", spot, ms), F("candles")]}}
    o.update(over)
    return {"age": age or {"remove": ["candles", "torch_sconce"], "add": [S("rubble", spot, ms), F("bones_named")]},
            "flood": {"water": 0.3, "remove": ["candles", "offering_bowl"]},
            "fire": {"char": True, "remove": ["banner", "grave_goods"]},
            "occupant": o}

def M(r, ms=MS):
    """A placement that comes only once the room's smaller side reaches ms m."""
    return dict(r, min_side=ms)


def R(id, purposes, roles, size, props, lights, patrol, loot, doc, fight=True, ents=None, sight=None, cover=None,
      ambush=None, clues=None, change=None, variants=None, stretch=1.3):
    return {"id": id, "kinds": [KIND], "purposes": purposes, "roles": roles, "fight": fight,
            "size": {"w": size[0], "d": size[1], "h": size[2]}, "mirror": True, "turn": True, "stretch": stretch,
            "entrances": ents or [MAIN()], "props": props, "lights": lights,
            "sight": sight or [[[0.5, 1.0], [0.5, 0.0]]], "cover": cover or [], "patrol": patrol,
            "ambush": ambush or [], "loot": loot, "clue_spots": clues or [{"at": [0.0, 0.3], "kind": "wall"}],
            "change": change or ch(), "variants": variants, "doc": doc}

PROPS = {
    "grave_goods": {"size": [1.6, 1.0, 0.6], "blocks": True, "cover": "low", "light": False, "climb": False},
    "burial_ship": {"size": [3.2, 10.0, 1.8], "blocks": True, "cover": "high", "light": False, "climb": True},
    "horse_bones": {"size": [1.2, 2.4, 0.3], "blocks": False, "cover": "", "light": False, "climb": False},
    "standing_stone": {"size": [1.0, 0.8, 2.6], "blocks": True, "cover": "high", "light": False, "climb": False},
    "stone_cist": {"size": [1.0, 2.0, 0.6], "blocks": True, "cover": "low", "light": False, "climb": True},
    "pyre_bed": {"size": [2.6, 2.0, 0.9], "blocks": True, "cover": "low", "light": True, "climb": True},
}

B = []
B.append(R("barrow_forecourt", ["forecourt"], ["entrance"], ([9, 12], [9, 12], [4, 6]),
  [W("standing_stone", "w", 0.2), W("standing_stone", "w", 0.8), M(W("standing_stone", "w", 0.5)),
   M(W("standing_stone", "e", 0.2)), M(W("standing_stone", "e", 0.5)), M(W("standing_stone", "e", 0.8)),
   W("carved_relief", "n", 0.2), W("carved_relief", "n", 0.8), W("offering_bowl", "n", 0.35), W("offering_bowl", "n", 0.65),
   W("brazier", "n", 0.08), W("brazier", "n", 0.92)],
  [{"at": [0.5, 0.95], "kind": "daylight", "h": 4.0}, {"at": [0.08, 0.03], "kind": "brazier", "h": 1.0},
   {"at": [0.92, 0.03], "kind": "brazier", "h": 1.0}],
  [[0.5, 0.8], [0.3, 0.35], [0.7, 0.35]], [{"at": [0.35, 0.08], "kind": "offering"}, {"at": [0.65, 0.08], "kind": "offering"}],
  "The forecourt before the mound: a kerb of standing stones (round both sides once the court is wide), carved door-stones flanking the passage, bowls for the last gifts.",
  ents=[MAIN(3.5), E("n", 0.5, 2.4)], cover=[{"at": [0.04, 0.2], "kind": "high"}, {"at": [0.04, 0.8], "kind": "high"}],
  ambush=[{"at": [0.06, 0.15], "kind": "behind_stone"}], clues=[{"at": [0.2, 0.0], "kind": "relief"}],
  change=fch((1.0, 0.35, "wall:e", "w"), grave_robbers={"add": [S("campfire", (1.0, 0.35, "wall:e", "w")), F("bedroll")]}),
  variants=[{"id": "kerbed", "weight": 3}, {"id": "cairned", "weight": 1, "add": [M(W("rubble", "w", 0.35, "e"))]},
            {"id": "stone_avenue", "weight": 1, "add": [M(W("standing_stone", "s", 0.15, "n")), M(W("standing_stone", "s", 0.85, "n"))]}]))
B.append(R("barrow_passage", ["entry_passage", "deeper_passage"], ["stair_up", "stair_down"], ([5, 7], [9, 13], [3, 4.5]),
  [W("stair_flight", "w", 0.5, "n"), W("carved_relief", "e", 0.3), W("carved_relief", "e", 0.7),
   W("offering_bowl", "e", 0.5), W("torch_sconce", "e", 0.15)],
  [{"at": [0.98, 0.15], "kind": "sconce", "h": 2.0}], [[0.7, 0.85], [0.7, 0.15]], [{"at": [0.75, 0.5], "kind": "offering"}],
  "The passage into (or down through) the mound: a stepped floor along one wall, the procession of the dead carved on the other.",
  fight=False, ents=[MAIN(2.4), E("n", 0.7, 2.2)], sight=[[[0.7, 1.0], [0.7, 0.0]]],
  ambush=[{"at": [0.85, 0.05], "kind": "niche"}], clues=[{"at": [1.0, 0.3], "kind": "relief"}], change=ch(age={"remove": ["torch_sconce"], "add": [F("rubble")]}, small=True),
  variants=[{"id": "plain", "weight": 3}, {"id": "lintelled", "weight": 1, "add": [W("timber_frame", "s", 0.5, "n")]}]))
B.append(R("barrow_processional", ["processional", "antechamber"], ["hall", "room"], ([9, 12], [9, 14], [4, 6]),
  [W("standing_stone", "w", 0.2), W("standing_stone", "w", 0.8), M(W("standing_stone", "e", 0.2)), M(W("standing_stone", "e", 0.8)),
   W("carved_relief", "w", 0.35), W("carved_relief", "w", 0.65), W("carved_relief", "e", 0.35), W("carved_relief", "e", 0.65),
   W("fire_bowl", "n", 0.15), W("fire_bowl", "n", 0.85), W("offering_bowl", "s", 0.2, "n"), W("offering_bowl", "s", 0.8, "n")],
  [{"at": [0.15, 0.03], "kind": "fire_bowl", "h": 1.0}, {"at": [0.85, 0.03], "kind": "fire_bowl", "h": 1.0}],
  [[0.5, 0.9], [0.5, 0.5], [0.5, 0.1]], [{"at": [0.2, 0.95], "kind": "offering"}],
  "The processional way through the mound: paired stones (both flanks once it is wide), the carved procession on both walls, chambers opening off the flanks.",
  ents=[MAIN(3.0), E("n", 0.5, 3.0), E("e", 0.5), E("w", 0.5)],
  cover=[{"at": [0.04, 0.2], "kind": "high"}, {"at": [0.04, 0.8], "kind": "high"}],
  ambush=[{"at": [0.08, 0.27], "kind": "behind_stone"}, {"at": [0.92, 0.73], "kind": "behind_stone"}],
  clues=[{"at": [0.0, 0.35], "kind": "relief"}, {"at": [1.0, 0.65], "kind": "relief"}],
  change=fch((0.27, 0.0, "wall:n", "s")),
  variants=[{"id": "plain", "weight": 3}, {"id": "fallen_stone", "weight": 1, "remove": ["standing_stone"], "add": [M(W("rubble", "w", 0.8, "e")), F("bones_named")]},
            {"id": "bowl_lined", "weight": 1, "add": [W("offering_bowl", "w", 0.5), W("offering_bowl", "e", 0.5)]}]))
B.append(R("barrow_burial_chamber", ["burial_chamber", "burial_niche"], ["room", "side"], ([9, 12], [9, 12], [3.5, 4.5]),
  [W("sarcophagus", "w", 0.15, "n"), W("sarcophagus", "w", 0.85, "n"), M(W("sarcophagus", "e", 0.2, "n")), M(W("sarcophagus", "e", 0.8, "n")),
   M(W("grave_goods", "n", 0.5), 10.5), W("offering_bowl", "n", 0.3), W("candles", "n", 0.7), W("carved_relief", "n", 0.5)],
  [{"at": [0.7, 0.03], "kind": "candles", "h": 0.5}], [[0.5, 0.8], [0.5, 0.35]],
  [{"at": [0.5, 0.08], "kind": "grave_goods"}, {"at": [0.12, 0.15], "kind": "sarcophagus"}],
  "A burial chamber off the passage: the dead of one house laid along the walls (both sides once the chamber is wide), their gifts at the far end.",
  cover=[{"at": [0.06, 0.15], "kind": "low"}, {"at": [0.06, 0.85], "kind": "low"}], ambush=[{"at": [0.1, 0.5], "kind": "sarcophagus_lid"}],
  clues=[{"at": [0.5, 0.0], "kind": "relief"}], change=fch((0.8, 0.0, "wall:n", "s")),
  variants=[{"id": "sarcophagi", "weight": 2},
            {"id": "cists", "weight": 2, "remove": ["sarcophagus"], "add": [W("stone_cist", "w", 0.15, "n"), W("stone_cist", "w", 0.85, "n"),
                                                                            M(W("stone_cist", "e", 0.5, "n"))]},
            {"id": "bone_strewn", "weight": 1, "add": [F("bones_named"), M(W("bone_pile", "e", 0.5))]}]))
B.append(R("barrow_ancestor_shelf", ["ancestor_shelf", "burial_niche"], ["room", "side"], ([9, 12], [9, 13], [3.5, 4.5]),
  [W("niche_wall", "w", 0.25), W("niche_wall", "w", 0.75), W("niche_wall", "e", 0.25), W("niche_wall", "e", 0.75),
   W("bone_shelf", "n", 0.2), W("bone_shelf", "n", 0.8), W("bones_named", "n", 0.5), W("offering_bowl", "s", 0.2, "n"),
   W("candles", "s", 0.8, "n")],
  [{"at": [0.8, 0.97], "kind": "candles", "h": 0.5}], [[0.5, 0.8], [0.5, 0.3]],
  [{"at": [0.06, 0.5], "kind": "niche"}, {"at": [0.2, 0.08], "kind": "skull_shelf"}],
  "The ancestors' shelves: skulls of the remembered dead in niches down both walls, the oldest on the far shelves.",
  ambush=[{"at": [0.9, 0.1], "kind": "corner"}], clues=[{"at": [0.5, 0.0], "kind": "names"}], change=fch((0.5, 0.0, "wall:n", "s")),
  variants=[{"id": "plain", "weight": 3}, {"id": "slab_on_floor", "weight": 1, "add": [P("bones_named", 0.5, 0.5)]}]))
B.append(R("barrow_grave_goods", ["grave_goods"], ["room"], ([9, 12], [9, 12], [3.5, 4.5]),
  [W("grave_goods", "n", 0.15), W("chest", "n", 0.3), W("grave_goods", "n", 0.85), M(W("grave_goods", "w", 0.35, "e")),
   M(W("grave_goods", "e", 0.35, "w")), W("weapon_rack", "w", 0.7), M(W("armour_stand", "e", 0.7)), W("banner", "n", 0.5),
   W("candles", "n", 0.65)],
  [{"at": [0.65, 0.03], "kind": "candles", "h": 0.5}], [[0.5, 0.8], [0.5, 0.35]],
  [{"at": [0.3, 0.08], "kind": "chest"}, {"at": [0.15, 0.1], "kind": "grave_goods"}, {"at": [0.85, 0.1], "kind": "grave_goods"}],
  "The room of gifts sent with the dead: weapons, chests and heaped goods against the walls, a war-shirt on its stand once the room is wide.",
  cover=[{"at": [0.15, 0.06], "kind": "low"}], ambush=[{"at": [0.92, 0.9], "kind": "corner"}],
  clues=[{"at": [0.5, 0.0], "kind": "banner"}],
  change=fch((0.15, 1.0, "wall:s", "n"), grave_robbers={"add": [S("sack_pile", (0.15, 1.0, "wall:s", "n")), F("bones_named")], "remove": ["grave_goods", "chest"]}),
  variants=[{"id": "untouched", "weight": 2}, {"id": "picked_over", "weight": 2, "remove": ["chest"], "add": [M(W("sack_pile", "n", 0.3))]}]))
B.append(R("barrow_offering_hall", ["offering_hall"], ["room"], ([9, 12], [9, 12], [4, 6]),
  [M(W("altar", "n", 0.5), 10.5), W("fire_bowl", "n", 0.2), W("fire_bowl", "n", 0.8), W("offering_bowl", "n", 0.35),
   W("offering_bowl", "n", 0.65), W("carved_relief", "w", 0.4), W("carved_relief", "e", 0.4), W("plinth", "w", 0.8),
   M(W("plinth", "e", 0.8))],
  [{"at": [0.2, 0.03], "kind": "fire_bowl", "h": 1.0}, {"at": [0.8, 0.03], "kind": "fire_bowl", "h": 1.0}],
  [[0.5, 0.8], [0.3, 0.4], [0.7, 0.4]], [{"at": [0.5, 0.08], "kind": "altar"}, {"at": [0.35, 0.06], "kind": "offering"}],
  "The offering hall where the living came at the turn of the year: fire bowls, gift bowls, the reliefs of the feast, the stone table once the hall is wide.",
  ents=[MAIN(), E("e", 0.2)], cover=[{"at": [0.2, 0.04], "kind": "low"}], ambush=[{"at": [0.06, 0.9], "kind": "corner"}],
  clues=[{"at": [0.0, 0.4], "kind": "relief"}],
  change=fch((0.0, 0.4, "wall:w", "e"), cult={"add": [P("ritual_circle", 0.5, 0.5), S("idol", (0.0, 0.4, "wall:w", "e")), F("candles")], "remove": ["offering_bowl"]}),
  variants=[{"id": "plain", "weight": 2}, {"id": "stone_ringed", "weight": 1, "add": [M(W("standing_stone", "s", 0.15, "n")), M(W("standing_stone", "s", 0.85, "n"))]}]))
B.append(R("barrow_pyre_chamber", ["pyre_chamber"], ["room"], ([9, 12], [9, 12], [4, 6]),
  [M(W("pyre_bed", "n", 0.87), 10.5), W("fire_bowl", "n", 0.22), M(W("bone_pile", "n", 0.35)), W("offering_bowl", "n", 0.6), M(W("basin", "w", 0.35)),
   W("carved_relief", "e", 0.35), M(W("stone_cist", "e", 0.75, "n")), W("torch_sconce", "w", 0.7)],
  [{"at": [0.22, 0.05], "kind": "embers", "h": 0.8}, {"at": [0.02, 0.7], "kind": "sconce", "h": 2.0}],
  [[0.5, 0.8], [0.5, 0.35]], [{"at": [0.22, 0.12], "kind": "ash"}, {"at": [0.9, 0.75], "kind": "cist"}],
  "The pyre chamber near the forecourt, where the dead were burned before their ash went into the cists: an ember bowl by the door-wall; the pyre bed in the corner and the cists once the chamber is wide; soot to the roof.",
  ents=[MAIN(), E("w", 0.15, 2.0)], cover=[{"at": [0.22, 0.05], "kind": "low"}], ambush=[{"at": [0.9, 0.1], "kind": "smoke_shadow"}],
  clues=[{"at": [0.5, 0.0], "kind": "soot_line"}], change=fch((1.0, 0.45, "wall:e", "w")),
  variants=[{"id": "plain", "weight": 2}, {"id": "cold", "weight": 1, "remove": ["pyre_bed"], "add": [M(W("rubble", "n", 0.88), 10.5)]}]))
B.append(R("barrow_collapsed_niche", ["collapsed_niche"], ["side"], ([7, 10], [7, 10], [3, 4]),
  [W("rubble_heap", "n", 0.4), W("root_mass", "w", 0.72), W("collapsed_beam", "e", 0.4, "w"), W("bones_named", "n", 0.85)],
  [{"at": [0.4, 0.1], "kind": "light_through_roots", "h": 3.0}], [[0.5, 0.8], [0.55, 0.5]], [{"at": [0.6, 0.45], "kind": "under_rubble"}],
  "A niche the mound pressed in: roots through the roof, a fallen lintel, a hand of bone under the earth.",
  fight=False, ents=[MAIN(2.0)], ambush=[{"at": [0.85, 0.15], "kind": "under_earth"}], clues=[{"at": [0.85, 0.05], "kind": "bones"}],
  change=ch(age={"remove": ["bones_named"], "add": [F("rubble")]}, small=True), variants=[{"id": "plain", "weight": 2}, {"id": "crawl", "weight": 1, "remove": ["collapsed_beam"], "add": [F("rubble")]}]))
B.append(R("barrow_grave_hoard", ["grave_hoard", "hidden_cist"], ["reward", "secret"], ([7, 10], [7, 10], [3, 4]),
  [W("stone_cist", "n", 0.5, "s"), W("grave_goods", "w", 0.5, "e"), W("chest", "n", 0.15), W("offering_bowl", "e", 0.4),
   W("candles", "n", 0.85)],
  [{"at": [0.85, 0.03], "kind": "candles", "h": 0.5}], [[0.5, 0.8], [0.5, 0.45]],
  [{"at": [0.5, 0.3], "kind": "cist"}, {"at": [0.15, 0.15], "kind": "chest"}],
  "The hoard laid apart from the dead, or a cist sealed in the mound's side with one more body and its gold.",
  fight=False, ents=[MAIN(2.0)], clues=[{"at": [0.5, 1.0], "kind": "loose_slab"}], change=ch(small=True),
  variants=[{"id": "hoard", "weight": 2}, {"id": "lone_cist", "weight": 1, "remove": ["chest"], "add": [W("bones_named", "s", 0.2, "n")]}]))
B.append(R("barrow_warden_tomb", ["warden_tomb"], ["key"], ([9, 12], [9, 12], [4, 5]),
  [W("sarcophagus", "n", 0.15, "e"), M(W("statue", "n", 0.8), 10.5), W("weapon_rack", "w", 0.5),
   W("weapon_rack", "e", 0.5), W("candles", "n", 0.35), W("banner", "w", 0.25), W("carved_relief", "n", 0.5)],
  [{"at": [0.35, 0.03], "kind": "candles", "h": 0.5}], [[0.5, 0.8], [0.3, 0.45], [0.7, 0.45]],
  [{"at": [0.15, 0.08], "kind": "sarcophagus"}, {"at": [0.06, 0.5], "kind": "weapon_rack"}],
  "The warden's tomb: the chieftain's sworn guard lies in the corner by the way to his lord, the key to the inner seal on his breast; his stone likeness stands watch once the room is wide.",
  cover=[{"at": [0.15, 0.04], "kind": "low"}, {"at": [0.8, 0.05], "kind": "high"}],
  ambush=[{"at": [0.9, 0.12], "kind": "behind_statue"}], clues=[{"at": [0.5, 0.0], "kind": "inscription"}],
  change=fch((0.0, 0.2, "wall:w", "e")),
  variants=[{"id": "plain", "weight": 2}, {"id": "armed_guard", "weight": 1, "add": [M(W("armour_stand", "s", 0.15, "n")), M(W("armour_stand", "s", 0.85, "n"))]}]))
B.append(R("barrow_seal_wheel", ["seal_wheel"], ["lever"], ([9, 12], [9, 12], [4, 5]),
  [W("seal_stone", "n", 0.5), M(W("counterweight", "n", 0.2), 10.5), W("lever", "n", 0.8), W("chains", "n", 0.3),
   W("carved_relief", "w", 0.4), W("carved_relief", "e", 0.4), W("offering_bowl", "w", 0.75), W("candles", "e", 0.75)],
  [{"at": [0.97, 0.75], "kind": "candles", "h": 0.5}], [[0.5, 0.8], [0.5, 0.35]],
  [{"at": [0.8, 0.08], "kind": "lever_ledge"}],
  "The seal room: a carved stone wheel in the far wall, rolled by its counterweight (in its corner once the room is wide) when the right lever is pulled.",
  ents=[MAIN(), E("e", 0.2)], cover=[{"at": [0.5, 0.03], "kind": "low"}], ambush=[{"at": [0.08, 0.9], "kind": "corner"}],
  clues=[{"at": [0.5, 0.0], "kind": "wheel_marks"}], change=fch((0.8, 0.0, "wall:n", "s")),
  variants=[{"id": "plain", "weight": 2}, {"id": "two_wheels", "weight": 1, "add": [W("seal_stone", "w", 0.2, "e")]}]))
B.append(R("barrow_chieftain_tomb", ["chieftain_tomb"], ["boss"], ([13, 16], [13, 16], [5, 6]),
  [W("dais", "n", 0.22), W("sarcophagus", "n", 0.22, "e"), M(W("statue", "n", 0.06), 14.0), M(W("statue", "n", 0.78), 14.0),
   W("brazier", "n", 0.34), W("brazier", "n", 0.66),
   W("grave_goods", "w", 0.25, "e"), W("grave_goods", "w", 0.75, "e"), M(W("grave_goods", "e", 0.25, "w"), 14.5), M(W("grave_goods", "e", 0.75, "w"), 14.5),
   W("weapon_rack", "w", 0.92), M(W("weapon_rack", "e", 0.92), 14.5), W("carved_relief", "n", 0.5), W("carved_relief", "n", 0.88)],
  [{"at": [0.34, 0.03], "kind": "brazier", "h": 1.0}, {"at": [0.66, 0.03], "kind": "brazier", "h": 1.0}],
  [[0.5, 0.75], [0.3, 0.4], [0.7, 0.4]], [{"at": [0.22, 0.08], "kind": "tomb"}, {"at": [0.08, 0.25], "kind": "grave_goods"}],
  "The chieftain's tomb at the head of the mound: his coffin on a dais against the far wall between braziers, his gifts down the walls, his stone guards once the tomb is wide.",
  ents=[MAIN(4.0)], sight=[[[0.5, 1.0], [0.22, 0.05]]],
  cover=[{"at": [0.22, 0.04], "kind": "low"}, {"at": [0.04, 0.75], "kind": "low"}],
  ambush=[{"at": [0.1, 0.08], "kind": "behind_statue"}, {"at": [0.9, 0.08], "kind": "behind_statue"}],
  clues=[{"at": [0.5, 0.0], "kind": "inscription"}],
  change=fch((0.0, 0.5, "wall:w", "e"), 14.5, age={"remove": ["candles", "torch_sconce"], "add": [F("bones_named")]}),
  variants=[{"id": "plain", "weight": 2},
            {"id": "ring_of_stones", "weight": 1, "add": [M(W("standing_stone", "s", 0.15, "n"), 14.5), M(W("standing_stone", "s", 0.85, "n"), 14.5)]}]))
B.append(R("barrow_ship_burial", ["ship_burial"], ["set_piece"], ([9, 12], [9, 14], [4, 6]),
  [W("timber_frame", "n", 0.5), W("timber_frame", "w", 0.3), W("timber_frame", "e", 0.7), M(W("collapsed_beam", "n", 0.5)),
   W("grave_goods", "n", 0.19), W("grave_goods", "n", 0.81),
   W("banner", "w", 0.65), W("banner", "e", 0.65), W("weapon_rack", "w", 0.5), W("weapon_rack", "e", 0.5),
   W("brazier", "n", 0.04), W("brazier", "n", 0.96), W("carved_relief", "n", 0.5)],
  [{"at": [0.04, 0.03], "kind": "fire_bowl", "h": 1.0}, {"at": [0.96, 0.03], "kind": "fire_bowl", "h": 1.0}],
  [[0.5, 0.8], [0.3, 0.4], [0.7, 0.4]], [{"at": [0.5, 0.08], "kind": "ship_hold"}, {"at": [0.19, 0.08], "kind": "grave_goods"}],
  "A ship dragged under the mound and buried with its lord's crew of gifts, rotted now to its ribs against the walls and its keel along the far side (once the chamber is wide); shields on the walls, the carved prow at the head.",
  ents=[MAIN(3.5), E("e", 0.25)], sight=[[[0.5, 1.0], [0.5, 0.1]]], cover=[{"at": [0.19, 0.06], "kind": "low"}],
  ambush=[{"at": [0.15, 0.15], "kind": "behind_hull"}, {"at": [0.85, 0.15], "kind": "behind_hull"}],
  clues=[{"at": [0.5, 0.0], "kind": "prow_carving"}], change=fch((0.2, 1.0, "wall:s", "n")),
  variants=[{"id": "whole", "weight": 2}, {"id": "earth_fallen", "weight": 1, "add": [M(W("rubble", "s", 0.8, "n"))]}]))
B.append(R("barrow_horse_burial", ["horse_burial"], ["set_piece"], ([9, 12], [9, 12], [4, 5]),
  [P("horse_bones", 0.5, 0.3, "n", repeat={"along": "u", "n": [3, 4], "span": 0.6}), M(W("cart", "n", 0.5, "e"), 10.5),
   W("grave_goods", "n", 0.18), W("grave_goods", "n", 0.82), W("standing_stone", "w", 0.25), M(W("standing_stone", "e", 0.3)),
   W("offering_bowl", "w", 0.6), W("offering_bowl", "e", 0.6), W("torch_sconce", "w", 0.8), W("torch_sconce", "e", 0.8)],
  [{"at": [0.02, 0.8], "kind": "sconce", "h": 2.0}, {"at": [0.98, 0.8], "kind": "sconce", "h": 2.0}],
  [[0.5, 0.8], [0.3, 0.5], [0.7, 0.5]], [{"at": [0.5, 0.08], "kind": "chariot"}, {"at": [0.18, 0.08], "kind": "grave_goods"}],
  "The horses killed to carry their lord: laid in a row in harness, his gifts in the far corners, his chariot against the far wall once the chamber is wide.",
  ents=[MAIN(3.5), E("w", 0.45)], cover=[{"at": [0.18, 0.05], "kind": "low"}],
  ambush=[{"at": [0.06, 0.2], "kind": "behind_stone"}], clues=[{"at": [0.5, 0.0], "kind": "harness"}], change=fch((1.0, 0.7, "wall:e", "w")),
  variants=[{"id": "team", "weight": 2}, {"id": "scattered", "weight": 1, "add": [F("bones_named"), M(W("bone_pile", "s", 0.2, "n")), M(W("bone_pile", "s", 0.8, "n"))]}]))
doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": KIND,
  "programme": {"built_for": "a clan's chieftain and his house, laid under a mound with their gifts and guards",
    "rooms": [
      {"purpose": "forecourt", "count": [1, 1], "zone": "entry", "roles": ["entrance"], "required": True},
      {"purpose": "entry_passage", "count": [0, 1], "zone": "entry", "roles": ["stair_up"]},
      {"purpose": "pyre_chamber", "count": [0, 1], "zone": "entry", "roles": ["room"]},
      {"purpose": "offering_hall", "count": [0, 1], "zone": "entry", "roles": ["room"]},
      {"purpose": "processional", "count": [1, 3], "zone": "any", "roles": ["hall"], "required": True},
      {"purpose": "burial_chamber", "count": [1, 8], "zone": "any", "roles": ["room", "side"], "required": True},
      {"purpose": "burial_niche", "count": [0, 8], "zone": "any", "roles": ["room", "side"]},
      {"purpose": "ancestor_shelf", "count": [0, 3], "zone": "mid", "roles": ["room"]},
      {"purpose": "grave_goods", "count": [0, 2], "zone": "deep", "roles": ["room"]},
      {"purpose": "collapsed_niche", "count": [0, 3], "zone": "any", "roles": ["side"]},
      {"purpose": "warden_tomb", "count": [0, 1], "zone": "mid", "roles": ["key"]},
      {"purpose": "seal_wheel", "count": [0, 2], "zone": "mid", "roles": ["lever"]},
      {"purpose": "antechamber", "count": [0, 1], "zone": "deep", "roles": ["room", "hall"]},
      {"purpose": "grave_hoard", "count": [0, 3], "zone": "deep", "roles": ["reward"]},
      {"purpose": "hidden_cist", "count": [0, 3], "zone": "any", "roles": ["secret"]},
      {"purpose": "deeper_passage", "count": [0, 1], "zone": "deep", "roles": ["stair_down"]},
      {"purpose": "ship_burial", "count": [0, 1], "zone": "deep", "roles": ["set_piece"]},
      {"purpose": "horse_burial", "count": [0, 1], "zone": "mid", "roles": ["set_piece"]},
      {"purpose": "chieftain_tomb", "count": [1, 1], "zone": "deep", "roles": ["boss"], "required": True}],
    "near": [["entry_passage", "forecourt"], ["pyre_chamber", "forecourt"], ["offering_hall", "forecourt"],
             ["antechamber", "chieftain_tomb"], ["grave_goods", "chieftain_tomb"], ["burial_chamber", "processional"],
             ["warden_tomb", "processional"], ["horse_burial", "chieftain_tomb"]],
    "far": [["forecourt", "chieftain_tomb"], ["hidden_cist", "forecourt"], ["grave_hoard", "forecourt"], ["pyre_chamber", "grave_goods"]],
    "reuse": {"restless_dead": {"burial_chamber": "risen_chamber", "chieftain_tomb": "barrow_king_court", "processional": "dead_march"},
              "grave_robbers": {"forecourt": "dig_camp", "grave_goods": "loot_sorting", "burial_chamber": "opened_graves"},
              "cult": {"offering_hall": "rite_hall", "chieftain_tomb": "altar_of_the_rite"}}},
  "props": PROPS,
  "blueprints": B}
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(doc), sys.stdout, indent=1)
print()
