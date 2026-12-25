"""Authoring source of data/themes/fantasy/dungeons/blueprints/dragon_roost.json (run: python3 -I -B this.py > out).

A dragon's roost was formed by fire, not hands: an old lava chamber high in a crag, its tubes cooled into halls. A
dragon claimed it; its hoard grew with every town that would not pay; drakes and small servants live on its
leavings, and the knights who came for it are part of the floor.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("dragon_roost", "a dragon's hoard",
         {"dragon_brood": ["roost_scorch_mark", "bone_pile"], "goblins": ["campfire", "sack_pile"], "cult": ["idol", "candles"]},
         age_add="rubble", fragile=["candles", "banner"], burnable=["banner", "sack_pile", "bedroll"], soakable=["campfire"],
         wild_origin="This is an old lava chamber high in a crag, which a dragon claimed and filled with everything it ever took")
k.prop("roost_hoard_slope", [5.0, 2.5, 1.8], cover="high", climb=True)
k.prop("roost_scorch_mark", [3.0, 0.1, 2.5], blocks=False)
k.prop("roost_slag_flow", [3.0, 1.2, 0.8], cover="low", climb=True)
k.prop("roost_burnt_knight", [1.0, 2.0, 0.6], cover="low")
k.prop("roost_egg", [1.0, 1.0, 1.2], cover="low")

k.room("roost_scorched_ledge", ["scorched_ledge"], ["entrance"],
       "A ledge open to the sky, the rock glassed black where the dragon lands, coins dropped from its hoard winking in the cracks.",
       wall=["roost_scorch_mark", "boulder", "bone_pile"], floor=[("loot_pile", (0.2, 0.75))], count=(1, 1), zone="entry",
       required=True, lights=[("daylight_mouth", (0.5, 1.0), 4.0)], clue="claw_gouges")
k.room("roost_slag_hall", ["slag_hall"], ["room"],
       "A hall of cooled slag in frozen waves, warm underfoot, the walls streaked where fire ran.",
       wall=["roost_slag_flow", "roost_slag_flow", "roost_scorch_mark"], count=(1, 3), required=True, clue="melt_line")
k.room("roost_bone_ledge", ["bone_ledge"], ["room"],
       "A ledge where it eats: cattle bones by the cartload, a horse's skull, a cartwheel.",
       wall=["bone_midden", "bone_pile", "bone_pile", "cart"], floor=[("bones_named", (0.3, 0.3))], count=(0, 2), clue="branded_hide")
k.room("roost_ember_vent", ["ember_vent_cave"], ["room"],
       "A cave where the old fire still breathes through vents in the floor, the air shimmering.",
       wall=["roost_slag_flow", "roost_scorch_mark"], floor=[("lava_vent", (0.25, 0.3)), ("lava_vent", (0.75, 0.7))],
       lights=[("vents", (0.25, 0.3), 0.2)], count=(0, 2), clue="hot_draught")
k.room("roost_servants_warren", ["servants_warren"], ["room", "side"],
       "Where the dragon's small servants sleep in heaps of stolen bedding, close enough to be called, far enough to run.",
       wall=["bedroll", "bedroll", "sack_pile", "campfire"], count=(0, 2), zone="mid", clue="tally_scratches")
k.room("roost_tribute_hall", ["tribute_hall"], ["room", "set_piece"],
       "The tribute hall: where the towns' carts were left, still standing in rows with their shafts empty.",
       size="hall", wall=["cart", "cart", "crate_stack", "sack_pile"], count=(0, 1), zone="mid", clue="town_seal")
k.room("roost_egg_hollow", ["egg_hollow"], ["side"],
       "A warm hollow where the dragon's eggs lie in a bed of ash, one of them cracked.",
       size="store", wall=["nest", "roost_egg", "roost_egg", "bone_pile"], count=(0, 2), zone="deep",
       loot="egg", clue="cracked_shell")
k.room("roost_hoard_spill", ["hoard_spill"], ["reward"],
       "Where the hoard has spilled over from the great cavern: a slope of coin and plate in a side passage.",
       size="store", wall=["roost_hoard_slope", "strongbox"], count=(0, 3), zone="deep", loot="hoard", clue="old_crowns")
k.room("roost_tribute_keepers_niche", ["tribute_keepers_niche"], ["key"],
       "The niche of the servant who keeps the tally of tribute: a desk of stolen boards, the key to the chain gate on a nail.",
       size="small", wall=["desk", "tally_board", "chest"], count=(0, 1), zone="mid", loot="key", clue="tally_ledger")
k.room("roost_chain_gate", ["chain_gate"], ["lever"],
       "A gate of chain across a fire tube, the winch the servants built to let the dragon through and keep visitors out.",
       size="small", wall=["winch", "chains", "chains"], count=(0, 1), clue="greased_chain")
k.room("roost_hoard_cavern", ["hoard_cavern"], ["boss"],
       "The hoard cavern: a dome of black glass, a hill of gold in the middle of it, and on the gold, asleep or not, the dragon.",
       size="boss", wall=["roost_hoard_slope", "roost_scorch_mark", "roost_scorch_mark", "bone_pile"],
       floor=[("loot_pile", (0.3, 0.2)), ("loot_pile", (0.7, 0.2))], lights=[("hoard_glint", (0.5, 0.1), 1.0)],
       count=(1, 1), zone="deep", required=True, loot="hoard", clue="old_wound")
k.room("roost_dead_knights_cleft", ["dead_knights_cleft"], ["secret"],
       "A cleft too narrow for the dragon where a knight crawled to die, his shield over him, his notes on how it fights in his pack.",
       size="narrow", wall=["roost_burnt_knight", "chest"], count=(0, 1), zone="mid", loot="knights_notes", clue="shield_arms")
k.room("roost_chimney", ["updraft_chimney", "lower_roost"], ["stair_up", "stair_down"],
       "A chimney of the old fire, a hot draught going up it, ledges cut by claws for a way between the roost's levels.",
       wall=["roost_slag_flow", "roost_scorch_mark"], count=(0, 1), clue="updraft")
k.room("roost_burnt_army", ["burnt_army"], ["set_piece"],
       "The field of the burnt army: a whole company that came up the mountain, lying where the fire caught them, in rows.",
       size="hall", wall=["roost_burnt_knight", "roost_burnt_knight", "banner", "weapon_rack"],
       floor=[("roost_burnt_knight", (0.3, 0.5)), ("roost_burnt_knight", (0.7, 0.4))], count=(0, 1), zone="mid", clue="captains_seal")

k.near(["egg_hollow", "hoard_cavern"], ["hoard_spill", "hoard_cavern"], ["tribute_keepers_niche", "tribute_hall"], ["chain_gate", "servants_warren"])
k.far(["hoard_cavern", "scorched_ledge"], ["servants_warren", "hoard_cavern"])
k.reuse("goblins", {"tribute_hall": "loot_sorting", "servants_warren": "goblin_den"})
k.emit()
