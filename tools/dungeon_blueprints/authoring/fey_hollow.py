"""Authoring source of data/themes/fantasy/dungeons/blueprints/fey_hollow.json (run: python3 -I -B this.py > out).

A fey hollow was grown, not built: the roots of an old tree drew back to make halls for the folk under the hill, and
toadstools and glowworms do for lamps. Time runs differently here; manners matter; never eat the food.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("fey_hollow", "the folk under the hill",
         {"fey_court": ["fey_toadstool", "fey_thorn_hedge"], "beasts": ["web_mass", "root_mass"]},
         age_add="root_mass", fragile=["fey_glowworm_drape", "fey_toadstool"], burnable=["fey_thorn_hedge", "fey_glowworm_drape"],
         soakable=["fey_toadstool"],
         wild_origin="This was grown and not built: the roots of an old tree drew back to make halls for the folk under the hill")
k.prop("fey_toadstool", [1.2, 1.2, 1.6], cover="low", light=True)
k.prop("fey_glowworm_drape", [3.0, 0.2, 2.2], blocks=False, light=True)
k.prop("fey_thorn_hedge", [3.0, 0.5, 1.8])
k.prop("fey_root_throne", [2.4, 1.6, 2.6], cover="high")
k.prop("fey_banquet_board", [4.0, 1.4, 0.9], cover="low")

k.room("fey_root_gate", ["root_gate"], ["entrance"],
       "The root gate: a round door of roots that closes behind you, glowworms in the roof like stars.",
       wall=["root_mass", "fey_glowworm_drape"], lights=[("glowworms", (0.5, 0.05), 2.2)], count=(1, 1), zone="entry", required=True,
       clue="ring_of_mushrooms")
k.room("fey_toadstool_court", ["toadstool_court"], ["room"],
       "A court of toadstools as tall as a man, lit from within, a seat on each for someone small.",
       wall=["fey_toadstool", "fey_toadstool", "fey_toadstool"], lights=[("glow", (0.2, 0.2), 1.4)], count=(1, 3), required=True,
       clue="tiny_seats")
k.room("fey_glowworm_grotto", ["glowworm_grotto"], ["room"],
       "A grotto whose roof is all glowworms: stand still long enough and the patterns spell names.",
       wall=["fey_glowworm_drape", "fey_glowworm_drape", "root_mass"], lights=[("glowworms", (0.5, 0.05), 2.4)], count=(0, 2),
       clue="spelled_names")
k.room("fey_dancing_ring", ["dancing_ring"], ["room", "set_piece"],
       "A ring of trodden moss where they dance; step into it and the music starts, and does not stop when you want it to.",
       wall=["fey_toadstool", "fey_toadstool"], floor=[("ritual_circle", (0.5, 0.5))], count=(0, 1), zone="mid", clue="trodden_ring")
k.room("fey_dew_pool", ["dew_pool"], ["room"],
       "A pool of dew collected leaf by leaf, still as glass; the reflection in it is not quite yours.",
       wall=["root_mass", "fey_toadstool"], floor=[("pool", (0.5, 0.4))], count=(0, 1), clue="wrong_reflection")
k.room("fey_thorn_maze", ["thorn_maze"], ["room"],
       "A maze of thorn hedges grown in the dark, shifting when you are not looking.",
       wall=["fey_thorn_hedge", "fey_thorn_hedge", "fey_thorn_hedge"], count=(0, 1), clue="torn_cloth")
k.room("fey_changeling_crib", ["changeling_crib"], ["side"],
       "A crib of woven willow with a mortal baby's blanket in it, and something else asleep under the blanket.",
       size="store", wall=["root_mass", "fey_toadstool"], count=(0, 2), loot="mortal_blanket", clue="lullaby_wrong")
k.room("fey_trinket_trove", ["trinket_trove"], ["reward"],
       "A magpie's trove: thimbles, buttons, a ring, a silver spoon, a promise written on a leaf.",
       size="small", wall=["chest", "fey_toadstool"], count=(0, 3), zone="deep", loot="trinkets", clue="leaf_promise")
k.room("fey_hob_pantry", ["hob_pantry"], ["key"],
       "A hob's pantry full of food that smells of home; the key hangs over it. Do not eat anything.",
       size="small", wall=["shelf", "jar_shelf", "table"], count=(0, 1), zone="mid", loot="key", clue="tempting_food")
k.room("fey_root_curtain", ["root_curtain"], ["lever"],
       "A curtain of hanging roots that draws aside when you ask it properly, and not otherwise.",
       size="small", wall=["root_mass", "fey_glowworm_drape"], count=(0, 1), clue="proper_words")
k.room("fey_throne_under_the_hill", ["throne_under_the_hill"], ["boss"],
       "The throne under the hill: a hall of living roots, a throne grown from them, and the lord or lady of the hollow on it, smiling.",
       size="boss", wall=["fey_root_throne", "fey_toadstool", "fey_toadstool", "fey_glowworm_drape"],
       lights=[("glowworms", (0.5, 0.05), 3.0)], count=(1, 1), zone="deep", required=True, loot="hawthorn_crown", clue="true_name")
k.room("fey_mortal_bower", ["mortal_bower"], ["secret"],
       "A bower where a mortal was kept for what they thought was a night: a hundred years of dust on the bed.",
       size="store", wall=["bed", "chest"], count=(0, 1), loot="mortal_name", clue="dusty_footprints")
k.room("fey_root_ways", ["root_ladder", "deep_root_way"], ["stair_up", "stair_down"],
       "A way between the hollow's levels down the inside of a root, its bark worn into steps.",
       wall=["root_mass"], count=(0, 1), clue="bark_steps")
k.room("fey_midnight_banquet", ["midnight_banquet"], ["set_piece"],
       "The midnight banquet: a board laid with food that never spoils, guests that never leave, and a place set for you.",
       size="hall", wall=["fey_toadstool", "fey_glowworm_drape"], floor=[("fey_banquet_board", (0.5, 0.2))], count=(0, 1), zone="mid",
       clue="place_card")

k.near(["hob_pantry", "midnight_banquet"], ["changeling_crib", "throne_under_the_hill"], ["dew_pool", "glowworm_grotto"])
k.far(["throne_under_the_hill", "root_gate"], ["mortal_bower", "root_gate"])
k.reuse("beasts", {"toadstool_court": "web_cave", "dancing_ring": "trampled_ring"})
k.emit()
