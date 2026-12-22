"""Authoring source of data/themes/fantasy/dungeons/blueprints/warren.json (run: python3 -I -B this.py > out).

A goblin warren: dug by the tribe itself, a family at a time, with no plan. Cramped and chaotic in its side burrows,
crawls and sentry nooks; the rooms where the tribe gathers (and fights) are scraped out wide enough to swing a club.
"""
import json, sys

KIND = "warren"


def ent(side, at=0.5, w=1.4, main=False, optional=False):
    e = {"side": side, "at": at, "w": w}
    if main:
        e["main"] = True
    if optional:
        e["optional"] = True
    return e


def ch(age=None, flood=None, fire=None, occ=None):
    return {"age": age or {"remove": ["campfire", "torch_sconce"], "add": [{"id": "rubble", "at": "wall"}]},
            "flood": flood or {"water": 0.35, "remove": ["campfire", "warren_bedding"], "add": [{"id": "fungus_cluster", "at": "wall"}]},
            "fire": fire or {"char": True, "remove": ["warren_bedding", "warren_mushroom_bed", "fungus_cluster"]},
            "occupant": occ or {"goblins": GOB, "vermin": VERMIN}}


GOB = {"add": [{"id": "warren_junk", "at": "wall"}, {"id": "torch_sconce", "at": "wall"}]}
VERMIN = {"add": [{"id": "egg_clutch", "at": "wall"}], "remove": ["campfire", "torch_sconce"]}
NEST = {"add": [{"id": "nest", "at": "wall"}], "remove": ["campfire", "warren_bedding"]}

B = []


def bp(id, purposes, roles, size, entrances, props, lights, patrol, loot, change, variants, doc, fight=False, sight=None,
       cover=None, ambush=None, clue=None, stretch=1.3):
    B.append({"id": id, "kinds": [KIND], "purposes": purposes, "roles": roles, "fight": fight,
              "size": {"w": size[0], "d": size[1], "h": size[2]}, "mirror": True, "turn": True, "stretch": stretch,
              "entrances": entrances, "props": props, "lights": lights,
              "sight": sight or [[[0.5, 1.0], [0.5, 0.1]]], "cover": cover or [], "patrol": patrol,
              "ambush": ambush or [], "loot": loot, "clue_spots": clue or [], "change": change, "variants": variants,
              "doc": doc})


# --- the way in
bp("warren_hole_mouth", ["warren_hole"], ["entrance"], ([12, 15], [12, 15], [3.2, 4.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.5, 2.0), ent("e", 0.3, 1.2)],
   [{"id": "palisade", "at": [0.14, 0.97], "facing": "n", "anchor": "wall:s"},
    {"id": "palisade", "at": [0.86, 0.97], "facing": "n", "anchor": "wall:s"},
    {"id": "warren_trophy_pole", "at": [0.04, 0.6]},
    {"id": "warren_junk", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"},
    {"id": "torch_sconce", "at": [0.98, 0.6]}],
   [{"at": [0.98, 0.6], "kind": "sconce", "h": 1.8}, {"at": [0.5, 1.0], "kind": "daylight_mouth", "h": 2.5}],
   [[0.5, 0.8], [0.5, 0.3], [0.25, 0.5]], [{"at": [0.1, 0.25], "kind": "junk"}],
   ch(), [{"id": "staked", "weight": 3}, {"id": "drum_post", "weight": 1, "add": [{"id": "warren_war_drum", "at": "wall"}]},
          {"id": "bare", "weight": 1, "remove": ["palisade"]}],
   "The hole in the hillside: a stick palisade either side of the mouth, a skull pole to warn, a sentry crawl off one side.",
   fight=True, cover=[{"at": [0.14, 0.95], "kind": "high"}, {"at": [0.86, 0.95], "kind": "high"}],
   ambush=[{"at": [0.92, 0.3], "kind": "crawl"}, {"at": [0.08, 0.9], "kind": "behind_palisade"}],
   clue=[{"at": [0.04, 0.6], "kind": "skulls"}])

# --- tribe rooms (fight rooms: wide floors, junk against the walls)
bp("warren_sleeping_heap", ["sleeping_burrow"], ["room"], ([12, 15], [12, 15], [3.0, 3.6]),
   [ent("s", 0.5, 2.2, main=True), ent("w", 0.75, 1.2), ent("n", 0.75, 1.2, optional=True)],
   [{"id": "warren_bedding", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w", "repeat": {"along": "v", "n": [2, 3], "span": 0.5}},
    {"id": "warren_bedding", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e", "repeat": {"along": "v", "n": [2, 3], "span": 0.5}},
    {"id": "warren_bedding", "at": [0.3, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "campfire", "at": [0.5, 0.1]}, {"id": "chest", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}],
   [{"at": [0.5, 0.1], "kind": "embers", "h": 0.3}],
   [[0.3, 0.75], [0.7, 0.75], [0.7, 0.3], [0.3, 0.3]], [{"at": [0.08, 0.3], "kind": "chest"}, {"at": [0.05, 0.6], "kind": "bedding"}],
   ch(occ={"goblins": GOB, "vermin": NEST}),
   [{"id": "one_fire", "weight": 3}, {"id": "cold", "weight": 1, "remove": ["campfire"], "add": [{"id": "sack_pile", "at": "wall"}]},
    {"id": "crowded", "weight": 2, "add": [{"id": "warren_bedding", "at": [0.7, 0.0], "facing": "s", "anchor": "wall:n"}]}],
   "Where a goblin family sleeps in a heap: straw and furs round the walls, one fire in the middle, a chest of stolen things.",
   fight=True, ambush=[{"at": [0.1, 0.1], "kind": "bedding"}], clue=[{"at": [0.0, 0.2], "kind": "scratched_tally"}])

bp("warren_midden_pit", ["midden", "dung_pit"], ["room", "side"], ([12, 15], [12, 16], [3.0, 3.8]),
   [ent("s", 0.5, 2.2, main=True), ent("e", 0.6, 1.4)],
   [{"id": "bone_midden", "at": [0.25, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "bone_midden", "at": [0.75, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "spoil_heap", "at": [0.0, 0.55], "facing": "e", "anchor": "wall:w"},
    {"id": "sack_pile", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}],
   [{"at": [0.5, 0.2], "kind": "rot_glow", "h": 0.4}],
   [[0.5, 0.8], [0.5, 0.4], [0.75, 0.6]], [{"at": [0.25, 0.18], "kind": "midden_dig"}],
   ch(occ={"goblins": GOB, "vermin": {"add": [{"id": "egg_clutch", "at": "wall"}]}}),
   [{"id": "heaped", "weight": 3}, {"id": "dug_over", "weight": 1, "add": [{"id": "rubble", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}]}],
   "The tribe's rubbish: bone and dung heaped against the far wall, gnawed, stinking, and full of what the tribe threw away.",
   fight=True, cover=[{"at": [0.25, 0.1], "kind": "low"}], ambush=[{"at": [0.75, 0.15], "kind": "under_heap"}],
   clue=[{"at": [0.75, 0.15], "kind": "bones"}])

bp("warren_fungus_farm", ["fungus_farm"], ["room"], ([12, 15], [11, 15], [3.0, 4.0]),
   [ent("s", 0.5, 2.2, main=True), ent("n", 0.3, 1.4)],
   [{"id": "warren_mushroom_bed", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w", "repeat": {"along": "v", "n": [2, 3], "span": 0.55}},
    {"id": "warren_mushroom_bed", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e", "repeat": {"along": "v", "n": [2, 3], "span": 0.55}},
    {"id": "barrel", "at": [0.75, 0.04], "anchor": "wall:n"}, {"id": "tool_rack", "at": [0.55, 0.0], "facing": "s", "anchor": "wall:n"}],
   [{"at": [0.06, 0.5], "kind": "glowcap", "h": 0.5}, {"at": [0.94, 0.5], "kind": "glowcap", "h": 0.5}],
   [[0.5, 0.85], [0.5, 0.25], [0.3, 0.5], [0.7, 0.5]], [{"at": [0.75, 0.1], "kind": "barrel"}],
   ch(), [{"id": "beds", "weight": 3}, {"id": "overgrown", "weight": 1, "add": [{"id": "fungus_cluster", "at": "wall"}, {"id": "fungus_cluster", "at": "wall"}]}],
   "Dung-fed mushroom beds down both walls, glowing faintly; a water barrel and the tribe's digging sticks.",
   fight=True, cover=[{"at": [0.08, 0.5], "kind": "low"}], ambush=[{"at": [0.1, 0.1], "kind": "among_caps"}])

bp("warren_trophy_den", ["trophy_den", "war_drum_den"], ["room"], ([12, 15], [12, 15], [3.2, 4.2]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.4, 1.4)],
   [{"id": "warren_trophy_pole", "at": [0.15, 0.1]}, {"id": "warren_trophy_pole", "at": [0.85, 0.1]},
    {"id": "warren_war_drum", "at": [0.5, 0.06], "anchor": "wall:n"}, {"id": "weapon_rack", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
    {"id": "banner", "at": [0.3, 0.0], "anchor": "wall:n"}, {"id": "brazier", "at": [0.7, 0.07]}],
   [{"at": [0.7, 0.07], "kind": "brazier", "h": 1.0}],
   [[0.5, 0.8], [0.3, 0.4], [0.7, 0.4]], [{"at": [0.08, 0.5], "kind": "weapon_rack"}, {"at": [0.5, 0.15], "kind": "drum_offering"}],
   ch(), [{"id": "skull_poles", "weight": 3}, {"id": "armour_trophies", "weight": 2, "add": [{"id": "armour_stand", "at": "wall"}, {"id": "armour_stand", "at": "wall"}]}],
   "The tribe's pride: skull poles, a war drum under the banner, the weapons of beaten foes on a rack.",
   fight=True, cover=[{"at": [0.5, 0.06], "kind": "low"}], ambush=[{"at": [0.92, 0.1], "kind": "behind_pole"}],
   clue=[{"at": [0.3, 0.0], "kind": "banner"}, {"at": [0.08, 0.5], "kind": "trophy"}])

bp("warren_cook_pit", ["cook_pit"], ["room"], ([12, 15], [12, 15], [3.2, 4.0]),
   [ent("s", 0.5, 2.2, main=True), ent("w", 0.7, 1.4), ent("n", 0.2, 1.2, optional=True)],
   [{"id": "warren_spit", "at": [0.5, 0.06], "anchor": "wall:n"}, {"id": "campfire", "at": [0.5, 0.17]},
    {"id": "cauldron", "at": [0.9, 0.12]}, {"id": "butcher_block", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e"},
    {"id": "meat_hooks", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "barrel", "at": [0.95, 0.88]}],
   [{"at": [0.5, 0.17], "kind": "fire", "h": 0.4}, {"at": [0.9, 0.12], "kind": "cauldron_glow", "h": 0.9}],
   [[0.5, 0.8], [0.3, 0.45], [0.75, 0.45]], [{"at": [0.95, 0.5], "kind": "block"}],
   ch(occ={"goblins": GOB, "vermin": {"add": [{"id": "bone_midden", "at": "wall"}], "remove": ["campfire"]}}),
   [{"id": "spit", "weight": 3}, {"id": "stewpot", "weight": 2, "remove": ["warren_spit"], "add": [{"id": "cauldron", "at": "wall"}]}],
   "A fire pit under a roasting spit, the stewpot, hooks of meat no one should ask about.",
   fight=True, ambush=[{"at": [0.1, 0.1], "kind": "smoke"}], clue=[{"at": [0.0, 0.3], "kind": "hooks"}])

bp("warren_pen", ["pen", "wolf_kennel"], ["room", "side"], ([12, 15], [12, 15], [3.0, 3.6]),
   [ent("s", 0.5, 2.2, main=True), ent("e", 0.75, 1.2)],
   [{"id": "warren_pen_fence", "at": [0.2, 0.3], "facing": "s"}, {"id": "warren_pen_fence", "at": [0.8, 0.3], "facing": "s"},
    {"id": "nest", "at": [0.2, 0.0], "anchor": "wall:n"}, {"id": "quench_trough", "at": [0.8, 0.02], "anchor": "wall:n"},
    {"id": "chains", "at": [0.5, 0.04]}],
   [{"at": [0.5, 0.95], "kind": "torch", "h": 1.6}],
   [[0.5, 0.75], [0.3, 0.5], [0.7, 0.5]], [{"at": [0.5, 0.25], "kind": "feed_sack"}],
   ch(occ={"goblins": GOB, "vermin": NEST}),
   [{"id": "two_pens", "weight": 3}, {"id": "open_pen", "weight": 1, "remove": ["warren_pen_fence"], "add": [{"id": "bone_pile", "at": "wall"}]}],
   "Pens of lashed sticks along the back wall for wolves, boars or worse; a trough, a stake and its chain.",
   fight=True, cover=[{"at": [0.2, 0.18], "kind": "low"}, {"at": [0.8, 0.18], "kind": "low"}],
   ambush=[{"at": [0.2, 0.06], "kind": "pen"}], clue=[{"at": [0.5, 0.04], "kind": "chain"}])

# --- burrows, crawls, nooks: the cramped part
bp("warren_dead_burrow", ["dead_burrow", "crawl"], ["side"], ([5, 7], [7, 9], [3.0, 3.0]),
   [ent("s", 0.5, 2.0, main=True), ent("n", 0.5, 1.2, optional=True)],
   [{"id": "rubble", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}, {"id": "bone_pile", "at": [1.0, 0.55], "facing": "w", "anchor": "wall:e"},
    {"id": "warren_crawl_hole", "at": [0.5, 0.0], "anchor": "wall:n"}],
   [], [[0.5, 0.85], [0.5, 0.35]], [{"at": [0.85, 0.55], "kind": "bones"}],
   ch(age={"add": [{"id": "rubble", "at": "wall"}]}, flood={"water": 0.6}, fire={"char": True, "remove": ["bone_pile"]}),
   [{"id": "dug_out", "weight": 2}, {"id": "rooted", "weight": 2, "add": [{"id": "root_mass", "at": "wall"}]},
    {"id": "fallen", "weight": 1, "add": [{"id": "collapsed_beam", "at": "wall"}]}],
   "A burrow given up when it fell in or something died in it: rubble, old bones, a crawl hole on into the dark.",
   ambush=[{"at": [0.5, 0.1], "kind": "crawl"}], clue=[{"at": [0.85, 0.55], "kind": "bones"}])

bp("warren_sentry_nook", ["sentry_nook", "crawl"], ["side", "junction"], ([4, 6], [4, 6], [3.0, 3.2]),
   [ent("s", 0.5, 2.0, main=True), ent("w", 0.5, 1.2), ent("e", 0.5, 1.2, optional=True)],
   [{"id": "warren_bedding", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "torch_sconce", "at": [0.9, 0.1]}],
   [{"at": [0.9, 0.1], "kind": "sconce", "h": 1.6}], [[0.5, 0.75], [0.5, 0.4]], [{"at": [0.5, 0.15], "kind": "bedding"}],
   ch(), [{"id": "plain", "weight": 2}, {"id": "spyhole", "weight": 1, "add": [{"id": "murder_hole", "at": [0.5, 0.5]}]}],
   "A scraped nook where one goblin is meant to keep watch and usually sleeps.",
   sight=[[[0.0, 0.5], [1.0, 0.5]]], ambush=[{"at": [0.15, 0.15], "kind": "nook"}])

bp("warren_shiny_hoard", ["shiny_hoard"], ["reward", "secret"], ([6, 8], [6, 9], [3.0, 3.4]),
   [ent("s", 0.5, 2.0, main=True)],
   [{"id": "loot_pile", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "chest", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"},
    {"id": "warren_junk", "at": [1.0, 0.45], "facing": "w", "anchor": "wall:e"}, {"id": "candles", "at": [0.3, 0.1]}],
   [{"at": [0.3, 0.1], "kind": "stolen_candles", "h": 0.4}], [[0.5, 0.8], [0.5, 0.4]],
   [{"at": [0.5, 0.15], "kind": "hoard"}, {"at": [0.1, 0.4], "kind": "chest"}],
   ch(), [{"id": "heap", "weight": 3}, {"id": "trapped", "weight": 1, "add": [{"id": "pressure_plate", "at": [0.5, 0.55]}]}],
   "Everything shiny the tribe ever stole, heaped in a hole only the chief may enter: coins, buckles, a bent crown.",
   ambush=[], clue=[{"at": [0.9, 0.45], "kind": "junk"}])

bp("warren_shaman_den", ["shaman_den"], ["key", "room"], ([11, 13], [11, 13], [3.0, 3.8]),
   [ent("s", 0.5, 2.0, main=True), ent("w", 0.25, 1.2, optional=True)],
   [{"id": "cauldron", "at": [0.5, 0.12]}, {"id": "jar_shelf", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"},
    {"id": "warren_bedding", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"}, {"id": "idol", "at": [0.12, 0.08]},
    {"id": "candles", "at": [0.3, 0.1]}, {"id": "bone_pile", "at": [0.88, 0.85]}],
   [{"at": [0.5, 0.12], "kind": "cauldron_glow", "h": 0.9}, {"at": [0.3, 0.1], "kind": "candles", "h": 0.4}],
   [[0.5, 0.8], [0.5, 0.35]], [{"at": [0.9, 0.4], "kind": "jar"}, {"at": [0.12, 0.18], "kind": "idol_offering"}],
   ch(occ={"goblins": {"add": [{"id": "ritual_circle", "at": [0.5, 0.55]}, {"id": "warren_trophy_pole", "at": "wall"}]}, "vermin": VERMIN}),
   [{"id": "stewing", "weight": 3}, {"id": "bone_reader", "weight": 1, "add": [{"id": "ritual_circle", "at": [0.5, 0.55]}]}],
   "The shaman's den: a bubbling pot, jars of things, a crude idol; the shaman keeps the key to the chief's door on a thong.",
   fight=True, ambush=[{"at": [0.12, 0.2], "kind": "behind_idol"}], clue=[{"at": [0.12, 0.08], "kind": "idol"}, {"at": [0.9, 0.4], "kind": "jar"}])

bp("warren_drop_gate", ["drop_gate"], ["lever"], ([12, 14], [12, 14], [4.0, 5.0]),
   [ent("s", 0.5, 2.2, main=True), ent("n", 0.5, 2.0)],
   [{"id": "counterweight", "at": [0.08, 0.08]}, {"id": "winch", "at": [0.9, 0.08]}, {"id": "lever", "at": [0.95, 0.3]},
    {"id": "chains", "at": [0.08, 0.3]}, {"id": "rubble", "at": [0.0, 0.85], "facing": "e", "anchor": "wall:w"}],
   [{"at": [0.9, 0.9], "kind": "torch", "h": 1.6}], [[0.5, 0.8], [0.5, 0.3]], [{"at": [0.85, 0.2], "kind": "winch"}],
   ch(), [{"id": "rock_gate", "weight": 3}, {"id": "log_gate", "weight": 2, "add": [{"id": "collapsed_beam", "at": "wall"}]}],
   "The rock on a rope that drops to shut the deep tunnel; a winch to haul it up, a lever to let it fall.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]]], ambush=[{"at": [0.92, 0.9], "kind": "corner"}],
   clue=[{"at": [0.08, 0.3], "kind": "rope_marks"}])

bp("warren_escape_hole", ["escape_hole"], ["secret"], ([4, 6], [6, 9], [3.0, 3.2]),
   [ent("s", 0.5, 2.0, main=True), ent("n", 0.5, 1.2)],
   [{"id": "sack_pile", "at": [0.0, 0.4], "facing": "e", "anchor": "wall:w"}, {"id": "root_mass", "at": [1.0, 0.6], "facing": "w", "anchor": "wall:e"},
    {"id": "ladder", "at": [0.5, 0.0], "anchor": "wall:n"}],
   [], [[0.5, 0.85], [0.5, 0.2]], [{"at": [0.12, 0.4], "kind": "escape_sack"}],
   ch(), [{"id": "plain", "weight": 2}, {"id": "propped", "weight": 1, "add": [{"id": "timber_prop", "at": "wall"}]}],
   "The chief's bolt-hole: a tight crawl behind a hanging of roots, a sack packed for running, a ladder up to daylight.",
   ambush=[], clue=[{"at": [0.5, 0.0], "kind": "draught"}])

bp("warren_up_burrow", ["up_burrow", "down_burrow"], ["stair_up", "stair_down"], ([6, 9], [8, 11], [3.5, 5.0]),
   [ent("s", 0.5, 2.0, main=True), ent("n", 0.5, 1.4)],
   [{"id": "stair_flight", "at": [0.0, 0.45], "facing": "n", "anchor": "wall:w"}, {"id": "timber_prop", "at": [0.95, 0.2]},
    {"id": "timber_prop", "at": [0.95, 0.75]}, {"id": "torch_sconce", "at": [0.95, 0.5]}],
   [{"at": [0.95, 0.5], "kind": "sconce", "h": 1.6}], [[0.6, 0.85], [0.6, 0.2]], [{"at": [0.6, 0.5], "kind": "dropped"}],
   ch(), [{"id": "ramp", "weight": 3}, {"id": "ladder_pit", "weight": 2, "remove": ["stair_flight"], "add": [{"id": "ladder", "at": [0.1, 0.4]}]}],
   "A steep scraped ramp up or down to the next layer of burrows, shored with stolen timber.",
   ambush=[{"at": [0.15, 0.05], "kind": "top_of_ramp"}])

bp("warren_tangle_burrow", ["crawl", "sentry_nook"], ["side", "junction"], ([7, 9], [7, 9], [3.0, 3.0]),
   [ent("s", 0.3, 2.0, main=True), ent("e", 0.3, 1.2), ent("n", 0.7, 1.2), ent("w", 0.7, 1.2, optional=True)],
   [{"id": "root_mass", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w"}, {"id": "warren_junk", "at": [1.0, 0.8], "facing": "w", "anchor": "wall:e"}],
   [], [[0.4, 0.6], [0.6, 0.35]], [{"at": [0.85, 0.8], "kind": "junk"}],
   ch(), [{"id": "plain", "weight": 2}, {"id": "dripping", "weight": 1, "add": [{"id": "fungus_cluster", "at": "wall"}]}],
   "Four burrows meeting at odd angles round a knot of roots; a goblin could come from anywhere.",
   sight=[[[0.3, 1.0], [0.7, 0.0]]], ambush=[{"at": [0.15, 0.45], "kind": "roots"}, {"at": [0.85, 0.55], "kind": "junk"}])

# --- set pieces and the boss
bp("warren_mushroom_court", ["mushroom_court"], ["set_piece", "room"], ([18, 24], [18, 24], [5.0, 7.0]),
   [ent("s", 0.5, 3.0, main=True), ent("e", 0.3, 1.4), ent("w", 0.6, 1.4), ent("n", 0.5, 2.0)],
   [{"id": "warren_mushroom_bed", "at": [0.0, 0.25], "facing": "e", "anchor": "wall:w"}, {"id": "warren_mushroom_bed", "at": [1.0, 0.75], "facing": "w", "anchor": "wall:e"},
    {"id": "fungus_cluster", "at": [0.15, 0.85]}, {"id": "fungus_cluster", "at": [0.85, 0.15]},
    {"id": "fungus_cluster", "at": [0.3, 0.1]}, {"id": "fungus_cluster", "at": [0.7, 0.9]},
    {"id": "warren_war_drum", "at": [0.15, 0.15]}, {"id": "campfire", "at": [0.5, 0.5]}],
   [{"at": [0.5, 0.5], "kind": "bonfire", "h": 0.4}, {"at": [0.15, 0.85], "kind": "glowcap", "h": 1.0}, {"at": [0.85, 0.15], "kind": "glowcap", "h": 1.0}],
   [[0.5, 0.8], [0.2, 0.5], [0.5, 0.2], [0.8, 0.5]], [{"at": [0.85, 0.2], "kind": "under_cap"}],
   ch(), [{"id": "giant_caps", "weight": 3}, {"id": "feast_night", "weight": 1, "add": [{"id": "long_table", "at": "wall"}, {"id": "warren_spit", "at": "wall"}]}],
   "A natural hollow the burrows broke into, grown over with giant glowing caps: the tribe's court, its dance floor round the fire.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.3], [1.0, 0.3]]],
   cover=[{"at": [0.15, 0.85], "kind": "low"}, {"at": [0.85, 0.15], "kind": "low"}],
   ambush=[{"at": [0.3, 0.12], "kind": "behind_cap"}, {"at": [0.7, 0.88], "kind": "behind_cap"}],
   clue=[{"at": [0.0, 0.5], "kind": "daub"}])

bp("warren_slave_pen", ["slave_pen"], ["set_piece"], ([16, 20], [14, 18], [4.0, 5.0]),
   [ent("s", 0.5, 2.6, main=True), ent("e", 0.5, 1.4)],
   [{"id": "cage", "at": [0.12, 0.08]}, {"id": "cage", "at": [0.32, 0.08]}, {"id": "cage", "at": [0.88, 0.08]},
    {"id": "cell_bars", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}, {"id": "stocks", "at": [1.0, 0.65], "facing": "w", "anchor": "wall:e"},
    {"id": "chains", "at": [0.6, 0.05]}, {"id": "brazier", "at": [0.6, 0.12]}, {"id": "butcher_block", "at": [1.0, 0.25], "facing": "w", "anchor": "wall:e"}],
   [{"at": [0.6, 0.12], "kind": "brazier", "h": 1.0}],
   [[0.5, 0.8], [0.5, 0.35], [0.75, 0.45]], [{"at": [0.32, 0.18], "kind": "cage"}, {"at": [0.9, 0.65], "kind": "stocks"}],
   ch(occ={"goblins": {"add": [{"id": "palisade", "at": "wall"}], "remove": ["stocks"]}, "vermin": NEST}),
   [{"id": "cages", "weight": 3}, {"id": "pit", "weight": 1, "add": [{"id": "trapdoor", "at": [0.5, 0.55]}]}],
   "Captives in cages and stocks, made to dig: the warren grows on their backs. Freeing them is a reason to come.",
   fight=True, cover=[{"at": [0.12, 0.08], "kind": "high"}, {"at": [0.88, 0.08], "kind": "high"}],
   ambush=[{"at": [0.95, 0.9], "kind": "corner"}], clue=[{"at": [0.0, 0.5], "kind": "scratched_names"}])

bp("warren_boss_den", ["boss_den"], ["boss"], ([18, 22], [18, 24], [6.0, 7.5]),
   [ent("s", 0.5, 3.0, main=True), ent("w", 0.2, 1.4, optional=True)],
   [{"id": "warren_junk_throne", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "loot_pile", "at": [0.25, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "loot_pile", "at": [0.75, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "warren_trophy_pole", "at": [0.04, 0.3]}, {"id": "warren_trophy_pole", "at": [0.96, 0.3]},
    {"id": "campfire", "at": [0.04, 0.75]}, {"id": "campfire", "at": [0.96, 0.75]}, {"id": "warren_war_drum", "at": [0.96, 0.05]}],
   [{"at": [0.04, 0.75], "kind": "fire", "h": 0.4}, {"at": [0.96, 0.75], "kind": "fire", "h": 0.4}],
   [[0.5, 0.3], [0.3, 0.55], [0.7, 0.55]], [{"at": [0.25, 0.08], "kind": "hoard"}, {"at": [0.5, 0.1], "kind": "throne"}],
   ch(occ={"goblins": {"add": [{"id": "warren_junk", "at": "wall"}, {"id": "banner", "at": "wall"}]}, "vermin": {"add": [{"id": "nest", "at": "wall"}], "remove": ["campfire"]}}),
   [{"id": "junk_throne", "weight": 3}, {"id": "troll_seat", "weight": 1, "add": [{"id": "bone_midden", "at": "wall"}]}],
   "The chief's den, dug out of a hollow tall enough for his troll: a throne of junk between two heaps of loot, and room to die in.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.05]]], cover=[{"at": [0.25, 0.05], "kind": "low"}],
   ambush=[{"at": [0.04, 0.05], "kind": "behind_pole"}], clue=[{"at": [0.5, 0.0], "kind": "throne_carving"}])

PROPS = {
    "warren_bedding": {"size": [2.0, 1.5, 0.4], "blocks": False, "cover": "", "light": False, "climb": False},
    "warren_junk": {"size": [1.8, 1.2, 1.0], "blocks": True, "cover": "low", "light": False, "climb": True},
    "warren_junk_throne": {"size": [2.4, 1.8, 2.2], "blocks": True, "cover": "high", "light": False, "climb": True},
    "warren_spit": {"size": [2.0, 0.8, 1.2], "blocks": True, "cover": "", "light": False, "climb": False},
    "warren_trophy_pole": {"size": [0.5, 0.5, 2.4], "blocks": True, "cover": "", "light": False, "climb": False},
    "warren_war_drum": {"size": [1.4, 1.4, 1.2], "blocks": True, "cover": "low", "light": False, "climb": True},
    "warren_mushroom_bed": {"size": [3.0, 1.2, 0.6], "blocks": True, "cover": "low", "light": True, "climb": True},
    "warren_pen_fence": {"size": [3.0, 0.3, 1.4], "blocks": True, "cover": "low", "light": False, "climb": True},
    "warren_crawl_hole": {"size": [1.0, 0.3, 1.0], "blocks": False, "cover": "", "light": False, "climb": False},
}

doc = {"format": "realm-dungeon-blueprints", "schema_version": 1, "kind": KIND, "props": PROPS,
  "programme": {"built_for": "a goblin tribe's burrows, dug a family at a time with no plan, to sleep, breed, hoard and raid from",
    "rooms": [
      {"purpose": "warren_hole", "count": [1, 1], "zone": "entry", "roles": ["entrance"], "required": True},
      {"purpose": "sentry_nook", "count": [0, 4], "zone": "entry", "roles": ["side", "junction"]},
      {"purpose": "crawl", "count": [0, 8], "zone": "any", "roles": ["side", "junction"]},
      {"purpose": "sleeping_burrow", "count": [1, 6], "zone": "any", "roles": ["room"], "required": True},
      {"purpose": "cook_pit", "count": [1, 2], "zone": "mid", "roles": ["room"], "required": True},
      {"purpose": "midden", "count": [0, 2], "zone": "any", "roles": ["room"]},
      {"purpose": "dung_pit", "count": [0, 2], "zone": "any", "roles": ["side"]},
      {"purpose": "fungus_farm", "count": [0, 3], "zone": "any", "roles": ["room"]},
      {"purpose": "pen", "count": [0, 2], "zone": "any", "roles": ["room"]},
      {"purpose": "wolf_kennel", "count": [0, 1], "zone": "entry", "roles": ["room", "side"]},
      {"purpose": "trophy_den", "count": [0, 2], "zone": "mid", "roles": ["room"]},
      {"purpose": "war_drum_den", "count": [0, 1], "zone": "mid", "roles": ["room"]},
      {"purpose": "dead_burrow", "count": [0, 6], "zone": "any", "roles": ["side"]},
      {"purpose": "shiny_hoard", "count": [0, 3], "zone": "deep", "roles": ["reward", "secret"]},
      {"purpose": "shaman_den", "count": [0, 1], "zone": "mid", "roles": ["key", "room"]},
      {"purpose": "drop_gate", "count": [0, 2], "zone": "any", "roles": ["lever"]},
      {"purpose": "escape_hole", "count": [0, 3], "zone": "deep", "roles": ["secret"]},
      {"purpose": "up_burrow", "count": [0, 1], "zone": "entry", "roles": ["stair_up"]},
      {"purpose": "down_burrow", "count": [0, 1], "zone": "deep", "roles": ["stair_down"]},
      {"purpose": "mushroom_court", "count": [0, 1], "zone": "mid", "roles": ["set_piece", "room"]},
      {"purpose": "slave_pen", "count": [0, 1], "zone": "deep", "roles": ["set_piece"]},
      {"purpose": "boss_den", "count": [1, 1], "zone": "deep", "roles": ["boss"], "required": True}],
    "near": [["cook_pit", "midden"], ["cook_pit", "pen"], ["fungus_farm", "midden"], ["sentry_nook", "warren_hole"],
             ["wolf_kennel", "warren_hole"], ["shiny_hoard", "boss_den"], ["escape_hole", "boss_den"], ["slave_pen", "dead_burrow"],
             ["trophy_den", "boss_den"], ["sleeping_burrow", "cook_pit"]],
    "far": [["sleeping_burrow", "warren_hole"], ["shiny_hoard", "warren_hole"], ["boss_den", "warren_hole"],
            ["shaman_den", "midden"], ["slave_pen", "warren_hole"]],
    "reuse": {"goblins": {"trophy_den": "chief_hall", "slave_pen": "fighting_pit", "shaman_den": "totem_den",
                          "dead_burrow": "dung_hole", "sleeping_burrow": "sleeping_burrow"},
              "vermin": {"sleeping_burrow": "rat_nest", "midden": "feeding_ground", "pen": "nest", "fungus_farm": "gnawed_farm",
                         "boss_den": "rat_king_den"}}},
  "blueprints": B}
sys.path.insert(0, __import__("os").path.dirname(__import__("os").path.abspath(__file__)))
from _placements import placements  # noqa: E402
json.dump(placements(doc), sys.stdout, indent=1)
print()
