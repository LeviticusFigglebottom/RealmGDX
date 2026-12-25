"""Authoring source of data/themes/fantasy/dungeons/blueprints/warren.json (run: python3 -I -B this.py > out).

A goblin warren: dug by the tribe itself, a family at a time, with no plan. Cramped and chaotic in its side burrows,
crawls and sentry nooks; the rooms where the tribe gathers (and fights) are scraped out wide enough to swing a club.

Fit to the PC generator (BLUEPRINTS.md B11, B12): a fight room is 9 to 12 m across and keeps a clear disc 8 m across at
its middle, so its floor is bare and the junk stands in the corners and against the walls; the bigger furniture comes
with "min_side" once the generator stretches the room.
"""
import glob, json, math, os, sys

KIND = "warren"
FIGHT = ([9, 12], [9, 12], [3.0, 4.0])   # a fight room: the generator's 9 to 11.75 m box, a little stretch


def ent(side, at=0.5, w=1.4, main=False, optional=False):
    e = {"side": side, "at": at, "w": w}
    if main:
        e["main"] = True
    if optional:
        e["optional"] = True
    return e


def ch(age=None, flood=None, fire=None, occ=None):
    return {"age": age or {"remove": ["campfire", "hearth_fire", "torch_sconce"], "add": [{"id": "rubble", "at": "wall"}]},
            "flood": flood or {"water": 0.35, "remove": ["campfire", "hearth_fire", "warren_bedding"], "add": [{"id": "fungus_cluster", "at": "wall"}]},
            "fire": fire or {"char": True, "remove": ["warren_bedding", "warren_mushroom_bed", "fungus_cluster"]},
            "occupant": occ or {"goblins": GOB, "vermin": VERMIN}}


GOB = {"add": [{"id": "warren_junk", "at": "wall"}, {"id": "torch_sconce", "at": "wall"}]}
VERMIN = {"add": [{"id": "egg_clutch", "at": "wall"}], "remove": ["campfire", "hearth_fire", "torch_sconce"]}
NEST = {"add": [{"id": "straw_pile", "at": "wall"}, {"id": "nest", "at": "wall"}], "remove": ["campfire", "hearth_fire", "warren_bedding"]}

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
bp("warren_hole_mouth", ["warren_hole"], ["entrance"], (FIGHT[0], FIGHT[1], [3.2, 4.0]),
   [ent("s", 0.5, 2.4, main=True), ent("n", 0.5, 2.0), ent("e", 0.3, 1.2)],
   [{"id": "palisade", "at": [0.18, 1.0], "facing": "n", "anchor": "wall:s"},
    {"id": "palisade", "at": [0.82, 1.0], "facing": "n", "anchor": "wall:s"},
    {"id": "warren_trophy_pole", "at": [0.0, 0.6], "anchor": "wall:w"},
    {"id": "warren_junk", "at": [0.0, 0.2], "facing": "e", "anchor": "wall:w", "min_side": 11.0},
    {"id": "torch_sconce", "at": [0.98, 0.6]}],
   [{"at": [0.98, 0.6], "kind": "sconce", "h": 1.8}, {"at": [0.5, 1.0], "kind": "daylight_mouth", "h": 2.5}],
   [[0.5, 0.8], [0.5, 0.3], [0.25, 0.5]], [{"at": [0.1, 0.25], "kind": "junk"}],
   ch(), [{"id": "staked", "weight": 3}, {"id": "drum_post", "weight": 1, "add": [{"id": "warren_war_drum", "at": "wall"}]},
          {"id": "bare", "weight": 1, "remove": ["palisade"]}],
   "The hole in the hillside: a stick palisade either side of the mouth, a skull pole to warn, a sentry crawl off one side.",
   fight=True, cover=[{"at": [0.18, 0.97], "kind": "high"}, {"at": [0.82, 0.97], "kind": "high"}],
   ambush=[{"at": [0.92, 0.3], "kind": "crawl"}, {"at": [0.08, 0.9], "kind": "behind_palisade"}],
   clue=[{"at": [0.02, 0.6], "kind": "skulls"}])

# --- tribe rooms (fight rooms: a bare floor to swing a club, junk in the corners and against the walls)
bp("warren_sleeping_heap", ["sleeping_burrow"], ["room"], (FIGHT[0], FIGHT[1], [3.0, 3.6]),
   [ent("s", 0.5, 2.2, main=True), ent("w", 0.75, 1.2), ent("n", 0.75, 1.2, optional=True)],
   [{"id": "warren_bedding", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w", "repeat": {"along": "v", "n": [2, 3], "span": 0.5}},
    {"id": "warren_bedding", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e", "repeat": {"along": "v", "n": [2, 3], "span": 0.5}},
    {"id": "warren_bedding", "at": [0.3, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "hearth_fire", "at": [0.5, 0.12]}, {"id": "chest", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"}],
   [{"at": [0.5, 0.12], "kind": "embers", "h": 0.3}],
   [[0.3, 0.75], [0.7, 0.75], [0.7, 0.3], [0.3, 0.3]], [{"at": [0.08, 0.3], "kind": "chest"}, {"at": [0.05, 0.6], "kind": "bedding"}],
   ch(occ={"goblins": GOB, "vermin": NEST}),
   [{"id": "one_fire", "weight": 3}, {"id": "cold", "weight": 1, "remove": ["hearth_fire"], "add": [{"id": "sack_pile", "at": "wall"}]},
    {"id": "crowded", "weight": 2, "add": [{"id": "warren_bedding", "at": [0.7, 0.0], "facing": "s", "anchor": "wall:n"}]}],
   "Where a goblin family sleeps in a heap: straw and furs round the walls, one fire by the back wall, a chest of stolen things.",
   fight=True, ambush=[{"at": [0.1, 0.1], "kind": "bedding"}], clue=[{"at": [0.0, 0.2], "kind": "scratched_tally"}])

bp("warren_midden_pit", ["midden", "dung_pit"], ["room", "side"], FIGHT,
   [ent("s", 0.5, 2.2, main=True), ent("e", 0.6, 1.4)],
   [{"id": "sack_pile", "at": [1.0, 0.08], "facing": "w", "anchor": "wall:e"},
    {"id": "horse_bones", "at": [0.35, 0.2]},
    {"id": "bone_pile", "at": [0.07, 0.07], "min_side": 10.5},
    {"id": "bone_midden", "at": [0.25, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 12.0},
    {"id": "bone_midden", "at": [0.75, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 12.0},
    {"id": "spoil_heap", "at": [0.0, 0.55], "facing": "e", "anchor": "wall:w", "min_side": 12.0}],
   [{"at": [0.5, 0.2], "kind": "rot_glow", "h": 0.4}],
   [[0.5, 0.8], [0.5, 0.4], [0.75, 0.6]], [{"at": [0.25, 0.18], "kind": "midden_dig"}],
   ch(occ={"goblins": GOB, "vermin": {"add": [{"id": "egg_clutch", "at": "wall"}]}}),
   [{"id": "heaped", "weight": 3}, {"id": "dug_over", "weight": 1, "add": [{"id": "rubble", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 11.0}]}],
   "The tribe's rubbish: bone and dung heaped against the far wall, gnawed, stinking, and full of what the tribe threw away.",
   fight=True, cover=[{"at": [0.25, 0.1], "kind": "low"}], ambush=[{"at": [0.75, 0.15], "kind": "under_heap"}],
   clue=[{"at": [0.35, 0.2], "kind": "bones"}])

bp("warren_fungus_farm", ["fungus_farm"], ["room"], (FIGHT[0], FIGHT[1], [3.0, 4.0]),
   [ent("s", 0.5, 2.2, main=True), ent("n", 0.3, 1.4)],
   [{"id": "warren_mushroom_bed", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w", "repeat": {"along": "v", "n": 2, "span": 0.4}, "min_side": 11.0},
    {"id": "warren_mushroom_bed", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e", "repeat": {"along": "v", "n": 2, "span": 0.4}, "min_side": 11.0},
    {"id": "barrel", "at": [0.75, 0.04], "anchor": "wall:n"}, {"id": "tool_rack", "at": [0.55, 0.0], "facing": "s", "anchor": "wall:n"}],
   [{"at": [0.06, 0.5], "kind": "glowcap", "h": 0.5}, {"at": [0.94, 0.5], "kind": "glowcap", "h": 0.5}],
   [[0.5, 0.85], [0.5, 0.25], [0.3, 0.5], [0.7, 0.5]], [{"at": [0.75, 0.1], "kind": "barrel"}],
   ch(), [{"id": "beds", "weight": 3}, {"id": "overgrown", "weight": 1, "add": [{"id": "fungus_cluster", "at": "wall"}, {"id": "fungus_cluster", "at": "wall"}]}],
   "Dung-fed mushroom beds down both walls, glowing faintly; a water barrel and the tribe's digging sticks.",
   fight=True, cover=[{"at": [0.08, 0.5], "kind": "low"}], ambush=[{"at": [0.1, 0.1], "kind": "among_caps"}])

bp("warren_trophy_den", ["trophy_den", "war_drum_den"], ["room"], (FIGHT[0], FIGHT[1], [3.2, 4.0]),
   [ent("s", 0.5, 2.4, main=True), ent("e", 0.4, 1.4)],
   [{"id": "warren_trophy_pole", "at": [0.15, 0.06]}, {"id": "warren_trophy_pole", "at": [0.85, 0.06]},
    {"id": "warren_war_drum", "at": [0.5, 0.06], "anchor": "wall:n", "min_side": 11.0},
    {"id": "weapon_rack", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"},
    {"id": "banner", "at": [0.3, 0.0], "anchor": "wall:n"}, {"id": "brazier", "at": [0.7, 0.0], "anchor": "wall:n"}],
   [{"at": [0.7, 0.04], "kind": "brazier", "h": 1.0}],
   [[0.5, 0.8], [0.3, 0.4], [0.7, 0.4]], [{"at": [0.08, 0.5], "kind": "weapon_rack"}, {"at": [0.5, 0.15], "kind": "drum_offering"}],
   ch(), [{"id": "skull_poles", "weight": 3}, {"id": "armour_trophies", "weight": 2, "add": [{"id": "armour_stand", "at": "wall"}, {"id": "armour_stand", "at": "wall"}]}],
   "The tribe's pride: skull poles, a war drum under the banner when there is room for it, the weapons of beaten foes on a rack.",
   fight=True, cover=[{"at": [0.15, 0.06], "kind": "low"}], ambush=[{"at": [0.92, 0.1], "kind": "behind_pole"}],
   clue=[{"at": [0.3, 0.0], "kind": "banner"}, {"at": [0.08, 0.5], "kind": "trophy"}])

bp("warren_cook_pit", ["cook_pit"], ["room"], (FIGHT[0], FIGHT[1], [3.2, 4.0]),
   [ent("s", 0.5, 2.2, main=True), ent("w", 0.7, 1.4), ent("n", 0.2, 1.2, optional=True)],
   [{"id": "warren_spit", "at": [0.85, 0.06], "anchor": "wall:n"}, {"id": "hearth_fire", "at": [0.85, 0.14]},
    {"id": "barrel", "at": [1.0, 0.9], "anchor": "wall:e"}, {"id": "meat_hooks", "at": [0.0, 0.3], "facing": "e", "anchor": "wall:w"},
    {"id": "butcher_block", "at": [1.0, 0.5], "facing": "w", "anchor": "wall:e", "min_side": 10.0},
    {"id": "cauldron", "at": [1.0, 0.25], "anchor": "wall:e", "min_side": 10.5}],
   [{"at": [0.85, 0.14], "kind": "fire", "h": 0.4}, {"at": [0.95, 0.25], "kind": "cauldron_glow", "h": 0.9}],
   [[0.5, 0.8], [0.3, 0.45], [0.75, 0.45]], [{"at": [0.9, 0.5], "kind": "block"}],
   ch(occ={"goblins": GOB, "vermin": {"add": [{"id": "bone_midden", "at": "wall"}], "remove": ["hearth_fire"]}}),
   [{"id": "spit", "weight": 3}, {"id": "stewpot", "weight": 2, "remove": ["warren_spit"], "add": [{"id": "cauldron", "at": "wall"}]}],
   "A fire pit in the corner under a roasting spit, the stewpot, hooks of meat no one should ask about.",
   fight=True, ambush=[{"at": [0.1, 0.1], "kind": "smoke"}], clue=[{"at": [0.0, 0.3], "kind": "hooks"}])

bp("warren_pen", ["pen", "wolf_kennel"], ["room", "side"], ([9, 13], [9, 13], [3.0, 3.6]),
   [ent("s", 0.5, 2.2, main=True), ent("e", 0.75, 1.2)],
   [{"id": "warren_pen_fence", "at": [0.2, 0.2], "facing": "s", "min_side": 12.0},
    {"id": "warren_pen_fence", "at": [0.8, 0.2], "facing": "s", "min_side": 12.0},
    {"id": "straw_pile", "at": [0.2, 0.07]}, {"id": "quench_trough", "at": [0.8, 0.02], "anchor": "wall:n"},
    {"id": "chains", "at": [0.5, 0.04]}],
   [{"at": [0.5, 0.95], "kind": "torch", "h": 1.6}],
   [[0.5, 0.75], [0.3, 0.5], [0.7, 0.5]], [{"at": [0.5, 0.25], "kind": "feed_sack"}],
   ch(occ={"goblins": GOB, "vermin": NEST}),
   [{"id": "two_pens", "weight": 3}, {"id": "open_pen", "weight": 1, "remove": ["warren_pen_fence"], "add": [{"id": "bone_pile", "at": "wall"}]}],
   "Pens along the back wall for wolves, boars or worse, fenced with lashed sticks in a bigger burrow; a trough, a stake and its chain.",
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

bp("warren_shaman_den", ["shaman_den"], ["key", "room"], (FIGHT[0], FIGHT[1], [3.0, 3.8]),
   [ent("s", 0.5, 2.0, main=True), ent("w", 0.25, 1.2, optional=True)],
   [{"id": "cauldron", "at": [1.0, 0.08], "anchor": "wall:e"}, {"id": "jar_shelf", "at": [1.0, 0.4], "facing": "w", "anchor": "wall:e"},
    {"id": "warren_bedding", "at": [0.0, 0.6], "facing": "e", "anchor": "wall:w"}, {"id": "idol", "at": [0.1, 0.0], "anchor": "wall:n"},
    {"id": "candles", "at": [0.3, 0.1]}, {"id": "bone_pile", "at": [0.88, 0.88], "min_side": 10.5}],
   [{"at": [0.94, 0.08], "kind": "cauldron_glow", "h": 0.9}, {"at": [0.3, 0.1], "kind": "candles", "h": 0.4}],
   [[0.5, 0.8], [0.5, 0.35]], [{"at": [0.9, 0.4], "kind": "jar"}, {"at": [0.12, 0.18], "kind": "idol_offering"}],
   ch(occ={"goblins": {"add": [{"id": "ritual_circle", "at": [0.5, 0.55]}, {"id": "warren_trophy_pole", "at": "wall"}]}, "vermin": VERMIN}),
   [{"id": "stewing", "weight": 3}, {"id": "bone_reader", "weight": 1, "add": [{"id": "ritual_circle", "at": [0.5, 0.55]}]}],
   "The shaman's den: a bubbling pot in the corner, jars of things, a crude idol; the shaman keeps the key to the chief's door on a thong.",
   fight=True, ambush=[{"at": [0.12, 0.2], "kind": "behind_idol"}], clue=[{"at": [0.1, 0.06], "kind": "idol"}, {"at": [0.9, 0.4], "kind": "jar"}])

bp("warren_drop_gate", ["drop_gate"], ["lever"], (FIGHT[0], FIGHT[1], [4.0, 5.0]),
   [ent("s", 0.5, 2.2, main=True), ent("n", 0.5, 2.0)],
   [{"id": "counterweight", "at": [0.08, 0.08], "min_side": 10.5}, {"id": "winch", "at": [0.9, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "lever", "at": [0.95, 0.3]}, {"id": "chains", "at": [0.08, 0.3]},
    {"id": "rubble", "at": [0.0, 0.85], "facing": "e", "anchor": "wall:w", "min_side": 11.0}],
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
bp("warren_mushroom_court", ["mushroom_court"], ["set_piece", "room"], ([9, 14], [9, 14], [4.0, 6.0]),
   [ent("s", 0.5, 3.0, main=True), ent("e", 0.3, 1.4), ent("w", 0.6, 1.4), ent("n", 0.5, 2.0)],
   [{"id": "warren_mushroom_bed", "at": [0.0, 0.36], "facing": "e", "anchor": "wall:w", "min_side": 10.5},
    {"id": "warren_mushroom_bed", "at": [1.0, 0.75], "facing": "w", "anchor": "wall:e", "min_side": 10.5},
    {"id": "fungus_cluster", "at": [0.1, 0.9], "min_side": 12.0}, {"id": "fungus_cluster", "at": [0.9, 0.1], "min_side": 12.0},
    {"id": "fungus_cluster", "at": [0.3, 0.06], "min_side": 13.0}, {"id": "fungus_cluster", "at": [0.7, 0.94], "min_side": 13.0},
    {"id": "warren_war_drum", "at": [0.15, 0.15], "min_side": 11.0}, {"id": "hearth_fire", "at": [0.5, 0.5]}],
   [{"at": [0.5, 0.5], "kind": "bonfire", "h": 0.4}, {"at": [0.1, 0.9], "kind": "glowcap", "h": 1.0}, {"at": [0.9, 0.1], "kind": "glowcap", "h": 1.0}],
   [[0.5, 0.8], [0.2, 0.5], [0.5, 0.2], [0.8, 0.5]], [{"at": [0.85, 0.2], "kind": "under_cap"}],
   ch(), [{"id": "giant_caps", "weight": 3}, {"id": "feast_night", "weight": 1, "add": [{"id": "table", "at": "wall"}, {"id": "warren_spit", "at": "wall"}]}],
   "A natural hollow the burrows broke into, grown over with giant glowing caps round its edge: the tribe's court, its dance floor round a fire you can stamp through.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.0]], [[0.0, 0.3], [1.0, 0.3]]],
   cover=[{"at": [0.1, 0.9], "kind": "low"}, {"at": [0.9, 0.1], "kind": "low"}],
   ambush=[{"at": [0.3, 0.12], "kind": "behind_cap"}, {"at": [0.7, 0.88], "kind": "behind_cap"}],
   clue=[{"at": [0.0, 0.5], "kind": "daub"}])

bp("warren_slave_pen", ["slave_pen"], ["set_piece"], ([9, 13], [9, 12], [3.5, 4.5]),
   [ent("s", 0.5, 2.6, main=True), ent("e", 0.5, 1.4)],
   [{"id": "cage", "at": [0.1, 0.0], "anchor": "wall:n", "min_side": 11.0}, {"id": "cage", "at": [0.9, 0.0], "anchor": "wall:n", "min_side": 11.0},
    {"id": "cage", "at": [0.3, 0.0], "anchor": "wall:n", "min_side": 12.0},
    {"id": "cell_bars", "at": [0.0, 0.5], "facing": "e", "anchor": "wall:w"}, {"id": "stocks", "at": [0.85, 1.0], "facing": "n", "anchor": "wall:s"},
    {"id": "chains", "at": [0.6, 0.05]}, {"id": "brazier", "at": [0.0, 0.28], "anchor": "wall:w"},
    {"id": "butcher_block", "at": [0.0, 0.88], "facing": "e", "anchor": "wall:w"}],
   [{"at": [0.04, 0.28], "kind": "brazier", "h": 1.0}],
   [[0.5, 0.8], [0.5, 0.35], [0.75, 0.45]], [{"at": [0.3, 0.18], "kind": "cage"}, {"at": [0.85, 0.88], "kind": "stocks"}],
   ch(occ={"goblins": {"add": [{"id": "palisade", "at": "wall"}], "remove": ["stocks"]}, "vermin": NEST}),
   [{"id": "cages", "weight": 3}, {"id": "pit", "weight": 1, "add": [{"id": "trapdoor", "at": [0.5, 0.55]}]}],
   "Captives in cages and stocks, made to dig: the warren grows on their backs. Freeing them is a reason to come.",
   fight=True, cover=[{"at": [0.1, 0.08], "kind": "high"}, {"at": [0.9, 0.08], "kind": "high"}],
   ambush=[{"at": [0.95, 0.9], "kind": "corner"}], clue=[{"at": [0.0, 0.5], "kind": "scratched_names"}])

bp("warren_boss_den", ["boss_den"], ["boss"], ([13, 17], [13, 18], [5.0, 6.0]),
   [ent("s", 0.5, 3.0, main=True), ent("w", 0.2, 1.4, optional=True)],
   [{"id": "dais", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "warren_junk_throne", "at": [0.5, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 15.75},
    {"id": "chest", "at": [0.08, 0.0], "facing": "s", "anchor": "wall:n"}, {"id": "chest", "at": [0.92, 0.0], "facing": "s", "anchor": "wall:n"},
    {"id": "loot_pile", "at": [0.25, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 14.5},
    {"id": "loot_pile", "at": [0.75, 0.0], "facing": "s", "anchor": "wall:n", "min_side": 14.5},
    {"id": "warren_trophy_pole", "at": [0.0, 0.3], "anchor": "wall:w"}, {"id": "warren_trophy_pole", "at": [1.0, 0.3], "anchor": "wall:e"},
    {"id": "hearth_fire", "at": [0.05, 0.75]}, {"id": "hearth_fire", "at": [0.95, 0.75]},
    {"id": "warren_war_drum", "at": [1.0, 0.2], "anchor": "wall:e", "min_side": 15.0}],
   [{"at": [0.05, 0.75], "kind": "fire", "h": 0.4}, {"at": [0.95, 0.75], "kind": "fire", "h": 0.4}],
   [[0.5, 0.3], [0.3, 0.55], [0.7, 0.55]], [{"at": [0.25, 0.08], "kind": "hoard"}, {"at": [0.5, 0.1], "kind": "throne"}],
   ch(occ={"goblins": {"add": [{"id": "warren_junk", "at": "wall"}, {"id": "banner", "at": "wall"}]},
           "vermin": {"add": [{"id": "straw_pile", "at": "wall"}, {"id": "rat_heap", "at": "wall"}], "remove": ["hearth_fire"]}}),
   [{"id": "junk_throne", "weight": 3}, {"id": "troll_seat", "weight": 1, "add": [{"id": "bone_midden", "at": "wall"}]}],
   "The chief's den, dug out of a hollow tall enough for his troll: a dais of junk (a throne on it when the hollow is wide), chests of loot either side, and room to die in.",
   fight=True, sight=[[[0.5, 1.0], [0.5, 0.05]]], cover=[{"at": [0.08, 0.05], "kind": "low"}],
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
  "programme": {"built_for": "a goblin tribe",
  "wild_origin": "A goblin tribe dug these burrows a family at a time, with no plan, to sleep, breed, hoard and raid from",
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
