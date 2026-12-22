"""Authoring source of data/themes/fantasy/dungeons/blueprints/catacomb.json (run: python3 -I -B this.py > out)."""
import json, sys

def ch(age=None, flood=None, fire=None, occ=None):
    return {"age": age or {"remove": ["candles"], "add": [{"id": "rubble", "at": "wall"}]},
            "flood": flood or {"water": 0.3, "remove": ["candles"]},
            "fire": fire or {"char": True, "remove": ["tapestry"]},
            "occupant": occ or {}}

DEAD = {"add": [{"id": "bone_pile", "at": "wall"}], "remove": ["candles"]}
CULT = {"add": [{"id": "ritual_circle", "at": [0.5, 0.5]}, {"id": "candles", "at": [0.5, 0.2]}]}
ROBBERS = {"add": [{"id": "sack_pile", "at": "wall"}], "remove": ["sarcophagus"]}
VERMIN = {"add": [{"id": "bone_midden", "at": "wall"}]}

# Fight rooms fit the PC generator's 9-11.75 m rooms (B11, B12): at 9 m only thin things along two walls and the
# corners; the heavy furniture comes with "min_side" once the room is stretched. A change's blocking prop goes to the
# room's one spare spot (changes never meet, so they share it) and only from MS m; a light trace marks it below that.
MS = 11.0


def S(pid, spot, ms=MS):
    """A blocking prop at a fight room's spare spot (u, v, anchor, facing), placed from ms m."""
    u, v, anchor, facing = spot
    r = {"id": pid, "at": [u, v], "facing": facing, "min_side": ms}
    if anchor:
        r["anchor"] = anchor
    return r


def fch(spot, occ_keys=("restless_dead", "cult", "grave_robbers"), cult=None, robbers_remove=("sarcophagus",)):
    occ = {"restless_dead": {"add": [S("bone_pile", spot), {"id": "bones_named", "at": "wall"}], "remove": ["candles"]},
           "cult": cult or CULT,
           "grave_robbers": {"add": [S("sack_pile", spot), {"id": "bones_named", "at": "wall"}], "remove": list(robbers_remove)},
           "vermin": {"add": [S("egg_clutch", spot)]}}
    return ch(age={"remove": ["candles"], "add": [S("rubble", spot), {"id": "bones_named", "at": "wall"}]},
              occ={k: occ[k] for k in occ_keys})

B = []
B.append({"id": "catacomb_chapel_stair", "kinds": ["catacomb"], "purposes": ["chapel_stair"], "roles": ["entrance", "stair_up"],
  "fight": False, "size": {"w": [8, 12], "d": [8, 12], "h": [4, 6]}, "mirror": True, "turn": True, "stretch": 1.3,
  "entrances": [{"side": "s", "at": 0.5, "w": 3.0, "main": True}, {"side": "n", "at": 0.5, "w": 3.0}],
  "props": [{"id": "stair_flight", "at": [0.15, 0.5], "facing": "n", "anchor": "wall:w"},
            {"id": "shrine_niche", "at": [0.95, 0.5], "facing": "w", "anchor": "wall:e"},
            {"id": "candles", "at": [0.85, 0.5]}],
  "lights": [{"at": [0.85, 0.5], "kind": "candles", "h": 1.0}, {"at": [0.15, 0.2], "kind": "daylight_shaft", "h": 5.0}],
  "sight": [[[0.5, 1.0], [0.5, 0.0]]], "cover": [], "patrol": [[0.5, 0.8], [0.5, 0.25]],
  "ambush": [{"at": [0.85, 0.1], "kind": "corner"}], "loot": [{"at": [0.9, 0.5], "kind": "offering"}],
  "clue_spots": [{"at": [0.95, 0.2], "kind": "wall"}],
  "change": ch(occ={"cult": CULT, "grave_robbers": ROBBERS}),
  "variants": [{"id": "plain", "weight": 3}, {"id": "pillared", "weight": 2, "add": [{"id": "pillar", "at": [0.45, 0.2]}, {"id": "pillar", "at": [0.75, 0.2]}]}],
  "doc": "The way down from the town chapel: a stair against one wall, a shrine niche for the last prayer."})
B.append({"id": "catacomb_niche_crossing", "kinds": ["catacomb"], "purposes": ["niche_crossing", "niche_gallery", "lower_gallery"], "roles": ["junction", "side", "stair_down"],
  "fight": False, "size": {"w": [6, 9], "d": [6, 9], "h": [3.5, 4.5]}, "mirror": True, "turn": True, "stretch": 1.5,
  "entrances": [{"side": "s", "at": 0.5, "w": 3.0, "main": True}, {"side": "n", "at": 0.5, "w": 3.0}, {"side": "e", "at": 0.5, "w": 2.2}, {"side": "w", "at": 0.5, "w": 2.2}],
  "props": [{"id": "shrine_niche", "at": [0.12, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "shrine_niche", "at": [0.88, 1.0], "facing": "n", "anchor": "wall:s"},
            {"id": "torch_sconce", "at": [0.02, 0.15]}],
  "lights": [{"at": [0.02, 0.15], "kind": "sconce", "h": 2.0}], "sight": [[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.5], [1.0, 0.5]]],
  "cover": [], "patrol": [[0.5, 0.5], [0.5, 0.85]], "ambush": [{"at": [0.15, 0.85], "kind": "niche"}],
  "loot": [{"at": [0.12, 0.05], "kind": "niche"}], "clue_spots": [{"at": [0.02, 0.6], "kind": "wall"}],
  "change": ch(age={"remove": ["torch_sconce"], "add": [{"id": "bone_pile", "at": [0.88, 0.88]}]}, occ={"vermin": {"add": [{"id": "egg_clutch", "at": [0.12, 0.88]}]}, "restless_dead": DEAD}),
  "variants": [{"id": "plain", "weight": 3}, {"id": "bones_spilled", "weight": 1, "add": [{"id": "bones_named", "at": [0.75, 0.25]}]}],
  "doc": "Where galleries cross: niches on two corners, a sconce."})
B.append({"id": "catacomb_ossuary_stacks", "kinds": ["catacomb"], "purposes": ["ossuary", "columbarium"], "roles": ["room", "side"],
  "fight": True, "size": {"w": [9, 12], "d": [9, 13], "h": [3.5, 5]}, "mirror": True, "turn": True, "stretch": 1.3,
  "entrances": [{"side": "s", "at": 0.5, "w": 3.0, "main": True}, {"side": "n", "at": 0.5, "w": 2.2}],
  "props": [{"id": "bone_shelf", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "bone_shelf", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"},
            {"id": "bone_shelf", "at": [1.0, 0.2], "facing": "w", "anchor": "wall:e", "min_side": 11.0},
            {"id": "bone_shelf", "at": [1.0, 0.8], "facing": "w", "anchor": "wall:e", "min_side": 11.0},
            {"id": "candles", "at": [0.5, 0.06]}],
  "lights": [{"at": [0.5, 0.06], "kind": "candles", "h": 1.0}], "sight": [[[0.5, 1.0], [0.5, 0.0]]],
  "cover": [], "patrol": [[0.3, 0.8], [0.3, 0.3], [0.7, 0.3], [0.7, 0.8]], "ambush": [{"at": [0.15, 0.1], "kind": "corner"}],
  "loot": [{"at": [0.12, 0.5], "kind": "skull_niche"}], "clue_spots": [{"at": [1.0, 0.15], "kind": "wall"}],
  "change": fch((1.0, 0.5, "wall:e", "w"), occ_keys=("restless_dead", "cult", "grave_robbers", "vermin"), robbers_remove=()),
  "variants": [{"id": "plain", "weight": 3}, {"id": "skull_pillars", "weight": 2, "add": [{"id": "pillar", "at": [0.25, 0.0], "anchor": "wall:n"}, {"id": "pillar", "at": [0.75, 0.0], "anchor": "wall:n"}]},
               {"id": "heaped", "weight": 1, "add": [{"id": "bones_named", "at": [0.85, 0.12]}, {"id": "bone_pile", "at": [0.15, 1.0], "anchor": "wall:s", "min_side": 11.0}]}],
  "doc": "Shelves of skulls along the long walls (the second wall's once the room is stretched); the floor kept open between them."})
B.append({"id": "catacomb_chapel_nave", "kinds": ["catacomb"], "purposes": ["chapel", "bone_chapel"], "roles": ["room", "set_piece"],
  "fight": True, "size": {"w": [9, 12], "d": [9, 14], "h": [4, 6]}, "mirror": True, "turn": True, "stretch": 1.25,
  "entrances": [{"side": "s", "at": 0.5, "w": 3.5, "main": True}, {"side": "e", "at": 0.25, "w": 2.2}],
  "props": [{"id": "altar", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 10.5}, {"id": "dais", "at": [0.5, 0.0], "anchor": "wall:n"},
            {"id": "pew", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "pew", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"},
            {"id": "candles", "at": [0.35, 0.06]}, {"id": "candles", "at": [0.65, 0.06]}, {"id": "carved_relief", "at": [0.5, 0.0], "anchor": "wall:n"}],
  "lights": [{"at": [0.35, 0.06], "kind": "candles", "h": 1.0}, {"at": [0.65, 0.06], "kind": "candles", "h": 1.0}],
  "sight": [[[0.5, 1.0], [0.5, 0.08]]], "cover": [{"at": [0.05, 0.2], "kind": "low"}, {"at": [0.05, 0.8], "kind": "low"}],
  "patrol": [[0.5, 0.9], [0.5, 0.3]], "ambush": [{"at": [0.08, 0.5], "kind": "behind_pew"}],
  "loot": [{"at": [0.5, 0.12], "kind": "altar"}], "clue_spots": [{"at": [0.5, 0.0], "kind": "relief"}],
  "change": fch((0.92, 0.0, "wall:n", "n"),
                cult={"add": [{"id": "idol", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 10.5}, {"id": "ritual_circle", "at": [0.5, 0.5]}], "remove": ["candles", "altar"]}),
  "variants": [{"id": "nave", "weight": 3}, {"id": "aisled", "weight": 2, "add": [{"id": "pillar", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "pillar", "at": [0.8, 0.0], "anchor": "wall:n"},
                                                                                {"id": "pillar", "at": [0.2, 1.0], "anchor": "wall:s", "min_side": 11.0}, {"id": "pillar", "at": [0.8, 1.0], "anchor": "wall:s", "min_side": 11.0}]},
               {"id": "bone_vault", "weight": 1, "remove": ["pew"], "add": [{"id": "bone_shelf", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "bone_shelf", "at": [0.0, 0.8], "facing": "e", "anchor": "wall:w"}]}],
  "doc": "An underground chapel: the relief and dais at the far end (the altar on it once the nave is long enough), pews as stalls along one wall, the aisle the whole floor."})
B.append({"id": "catacomb_embalmers", "kinds": ["catacomb"], "purposes": ["embalming_room", "sexton_vault"], "roles": ["room", "key"],
  "fight": True, "size": {"w": [9, 12], "d": [9, 12], "h": [3.5, 4.5]}, "mirror": True, "turn": True, "stretch": 1.3,
  "entrances": [{"side": "s", "at": 0.5, "w": 3.0, "main": True}],
  "props": [{"id": "embalming_slab", "at": [0.15, 0.0], "facing": "e", "anchor": "wall:n"}, {"id": "jar_shelf", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
            {"id": "basin", "at": [1.0, 0.4], "anchor": "wall:e", "min_side": 11.0}, {"id": "desk", "at": [0.0, 0.75], "facing": "e", "anchor": "wall:w"},
            {"id": "lantern_post", "at": [0.3, 0.0], "anchor": "wall:n"}],
  "lights": [{"at": [0.3, 0.03], "kind": "lantern", "h": 2.0}], "sight": [[[0.5, 1.0], [0.5, 0.2]]],
  "cover": [{"at": [0.15, 0.05], "kind": "low"}], "patrol": [[0.3, 0.8], [0.7, 0.8], [0.6, 0.45]],
  "ambush": [{"at": [0.9, 0.9], "kind": "corner"}], "loot": [{"at": [0.1, 0.75], "kind": "desk"}, {"at": [0.5, 0.06], "kind": "jar"}],
  "clue_spots": [{"at": [0.05, 0.75], "kind": "ledger"}],
  "change": fch((1.0, 0.7, "wall:e", "n"), occ_keys=("grave_robbers", "cult", "restless_dead"), robbers_remove=()),
  "variants": [{"id": "plain", "weight": 2}, {"id": "two_slabs", "weight": 2, "add": [{"id": "embalming_slab", "at": [0.85, 0.0], "facing": "e", "anchor": "wall:n"}]}],
  "doc": "The embalmers' room and the sexton's key: slab, jars, the sexton's desk with its ledger; a basin once the room is wide enough."})
B.append({"id": "catacomb_family_vault", "kinds": ["catacomb"], "purposes": ["family_vault", "reliquary", "bricked_vault"], "roles": ["room", "reward", "secret"],
  "fight": False, "size": {"w": [7, 10], "d": [7, 10], "h": [3.5, 4.5]}, "mirror": True, "turn": True, "stretch": 1.3,
  "entrances": [{"side": "s", "at": 0.5, "w": 2.2, "main": True}],
  "props": [{"id": "sarcophagus", "at": [0.5, 0.25], "facing": "s"}, {"id": "niche_wall", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
            {"id": "niche_wall", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e"}, {"id": "bones_named", "at": [0.5, 0.05]}, {"id": "candles", "at": [0.2, 0.08]}],
  "lights": [{"at": [0.2, 0.08], "kind": "candles", "h": 1.0}], "sight": [[[0.5, 1.0], [0.5, 0.0]]], "cover": [{"at": [0.5, 0.25], "kind": "low"}],
  "patrol": [[0.5, 0.8], [0.3, 0.55]], "ambush": [], "loot": [{"at": [0.5, 0.25], "kind": "sarcophagus"}, {"at": [0.06, 0.5], "kind": "niche"}],
  "clue_spots": [{"at": [0.5, 0.0], "kind": "names"}],
  "change": ch(occ={"grave_robbers": ROBBERS, "restless_dead": DEAD, "cult": CULT, "vermin": VERMIN}),
  "variants": [{"id": "one_tomb", "weight": 3}, {"id": "two_tombs", "weight": 1, "add": [{"id": "bones_named", "at": [0.5, 0.6]}]}],
  "doc": "One family's vault: a sarcophagus, niches down both sides, the names cut over the far wall."})
B.append({"id": "catacomb_bell_room", "kinds": ["catacomb"], "purposes": ["bell_rope"], "roles": ["lever"],
  "fight": True, "size": {"w": [9, 12], "d": [9, 12], "h": [4, 6]}, "mirror": True, "turn": True, "stretch": 1.2,
  "entrances": [{"side": "s", "at": 0.5, "w": 3.0, "main": True}, {"side": "w", "at": 0.5, "w": 2.2}],
  "props": [{"id": "bell", "at": [0.85, 0.0], "anchor": "wall:n", "min_side": 10.5}, {"id": "lever", "at": [0.9, 0.1]}, {"id": "chains", "at": [0.75, 0.05]}],
  "lights": [{"at": [0.8, 0.05], "kind": "bell_shaft_daylight", "h": 4.0}], "sight": [[[0.5, 1.0], [0.5, 0.1]]], "cover": [],
  "patrol": [[0.3, 0.7], [0.7, 0.7]], "ambush": [{"at": [0.9, 0.9], "kind": "corner"}], "loot": [{"at": [0.9, 0.12], "kind": "ledge"}],
  "clue_spots": [{"at": [0.0, 0.2], "kind": "wall"}],
  "change": fch((0.12, 0.0, "wall:n", "n"), occ_keys=("cult", "restless_dead")),
  "variants": [{"id": "plain", "weight": 2}, {"id": "fallen_bell", "weight": 1, "remove": ["bell"], "add": [{"id": "rubble", "at": [1.0, 0.1], "anchor": "wall:e", "min_side": 10.5}]}],
  "doc": "The bell that called the town to a burial, hung in the corner under its shaft once the room is big enough; its rope works the lower gates."})
B.append({"id": "catacomb_saint_crypt", "kinds": ["catacomb"], "purposes": ["saint_crypt", "mass_grave"], "roles": ["boss", "set_piece"],
  "fight": True, "size": {"w": [13, 16], "d": [13, 16], "h": [5, 6]}, "mirror": True, "turn": True, "stretch": 1.2,
  "entrances": [{"side": "s", "at": 0.5, "w": 4.0, "main": True}],
  "props": [{"id": "sarcophagus", "at": [0.22, 0.0], "facing": "e", "anchor": "wall:n"}, {"id": "dais", "at": [0.22, 0.0], "anchor": "wall:n"},
            {"id": "pillar", "at": [0.06, 0.0], "anchor": "wall:n"}, {"id": "pillar", "at": [0.94, 0.0], "anchor": "wall:n"},
            {"id": "pillar", "at": [0.06, 1.0], "anchor": "wall:s", "min_side": 14.5}, {"id": "pillar", "at": [0.94, 1.0], "anchor": "wall:s", "min_side": 14.5},
            {"id": "brazier", "at": [0.34, 0.0], "anchor": "wall:n"}, {"id": "brazier", "at": [0.66, 0.0], "anchor": "wall:n"},
            {"id": "carved_relief", "at": [0.5, 0.0], "anchor": "wall:n"}],
  "lights": [{"at": [0.34, 0.03], "kind": "brazier", "h": 1.0}, {"at": [0.66, 0.03], "kind": "brazier", "h": 1.0}],
  "sight": [[[0.5, 1.0], [0.22, 0.05]]], "cover": [{"at": [0.06, 0.05], "kind": "high"}, {"at": [0.94, 0.05], "kind": "high"}],
  "patrol": [[0.5, 0.3], [0.3, 0.5], [0.7, 0.5]], "ambush": [{"at": [0.05, 0.05], "kind": "behind_pillar"}],
  "loot": [{"at": [0.22, 0.08], "kind": "tomb"}], "clue_spots": [{"at": [0.5, 0.0], "kind": "inscription"}],
  "change": ch(age={"remove": ["candles"], "add": [S("rubble", (0.0, 0.35, "wall:w", "e"), 14.5), {"id": "bones_named", "at": "wall"}]},
               occ={"cult": {"add": [{"id": "ritual_circle", "at": [0.5, 0.5]}]},
                    "restless_dead": {"add": [S("bone_pile", (0.0, 0.35, "wall:w", "e"), 14.5), {"id": "bones_named", "at": "wall"}], "remove": ["candles"]},
                    "grave_robbers": {"add": [S("sack_pile", (0.0, 0.35, "wall:w", "e"), 14.5), {"id": "bones_named", "at": "wall"}], "remove": ["sarcophagus"]}}),
  "variants": [{"id": "four_pillars", "weight": 3}, {"id": "open", "weight": 1, "remove": ["pillar"], "add": [{"id": "statue", "at": [0.94, 0.0], "anchor": "wall:n", "min_side": 14.0}]}],
  "doc": "The saint's crypt: the tomb on its dais against the far wall between braziers, pillars at the corners (the near pair once the crypt is long), a wide floor to fight on."})
B.append({"id": "catacomb_priest_cell", "kinds": ["catacomb"], "purposes": ["priest_cell"], "roles": ["room", "key", "side"],
  "fight": False, "size": {"w": [6, 8], "d": [6, 8], "h": [3, 4]}, "mirror": True, "turn": True, "stretch": 1.2,
  "entrances": [{"side": "s", "at": 0.5, "w": 2.0, "main": True}],
  "props": [{"id": "cot", "at": [0.1, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "desk", "at": [0.85, 0.12], "facing": "s"},
            {"id": "shrine_niche", "at": [0.5, 0.0], "anchor": "wall:n"}, {"id": "candles", "at": [0.85, 0.3]}],
  "lights": [{"at": [0.85, 0.3], "kind": "candles", "h": 0.9}], "sight": [[[0.5, 1.0], [0.5, 0.0]]], "cover": [],
  "patrol": [[0.5, 0.8], [0.5, 0.5]], "ambush": [], "loot": [{"at": [0.85, 0.12], "kind": "desk"}],
  "clue_spots": [{"at": [0.85, 0.12], "kind": "journal"}],
  "change": ch(occ={"cult": CULT, "grave_robbers": ROBBERS}),
  "variants": [{"id": "plain", "weight": 2}, {"id": "book_lined", "weight": 1, "add": [{"id": "bookcase", "at": [1.0, 0.6], "facing": "w", "anchor": "wall:e"}]}],
  "doc": "Where the priest who kept the dead slept: a cot, a desk with a journal that tells the site's history."})

doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": "catacomb",
  "programme": {"built_for": "the burial of a town's dead under its chapel",
    "rooms": [
      {"purpose": "chapel_stair", "count": [1, 1], "zone": "entry", "roles": ["entrance", "stair_up"], "required": True},
      {"purpose": "niche_crossing", "count": [1, 8], "zone": "any", "roles": ["junction"]},
      {"purpose": "niche_gallery", "count": [0, 6], "zone": "any", "roles": ["side"]},
      {"purpose": "chapel", "count": [1, 1], "zone": "entry", "roles": ["room"], "required": True},
      {"purpose": "priest_cell", "count": [0, 1], "zone": "entry", "roles": ["room", "key", "side"]},
      {"purpose": "embalming_room", "count": [0, 1], "zone": "entry", "roles": ["room"]},
      {"purpose": "ossuary", "count": [1, 6], "zone": "any", "roles": ["room", "side"]},
      {"purpose": "columbarium", "count": [0, 3], "zone": "mid", "roles": ["room", "side"]},
      {"purpose": "family_vault", "count": [0, 6], "zone": "mid", "roles": ["room"]},
      {"purpose": "sexton_vault", "count": [0, 2], "zone": "mid", "roles": ["key"]},
      {"purpose": "bell_rope", "count": [0, 2], "zone": "any", "roles": ["lever"]},
      {"purpose": "reliquary", "count": [0, 3], "zone": "deep", "roles": ["reward"]},
      {"purpose": "bricked_vault", "count": [0, 4], "zone": "any", "roles": ["secret"]},
      {"purpose": "lower_gallery", "count": [0, 1], "zone": "deep", "roles": ["stair_down"]},
      {"purpose": "bone_chapel", "count": [0, 1], "zone": "mid", "roles": ["set_piece"]},
      {"purpose": "mass_grave", "count": [0, 1], "zone": "deep", "roles": ["set_piece"]},
      {"purpose": "saint_crypt", "count": [1, 1], "zone": "deep", "roles": ["boss"], "required": True}],
    "near": [["embalming_room", "chapel"], ["priest_cell", "chapel"], ["chapel", "chapel_stair"], ["ossuary", "niche_crossing"],
             ["reliquary", "saint_crypt"], ["sexton_vault", "embalming_room"]],
    "far": [["priest_cell", "saint_crypt"], ["mass_grave", "chapel"], ["chapel_stair", "saint_crypt"]],
    "reuse": {"cult": {"chapel": "rite_hall", "ossuary": "bone_store", "saint_crypt": "altar_of_the_rite"},
              "grave_robbers": {"embalming_room": "loot_sorting", "family_vault": "opened_vault"},
              "vermin": {"ossuary": "nest"}, "restless_dead": {"family_vault": "risen_vault"}}},
  "blueprints": B}
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(doc), sys.stdout, indent=1)
print()
