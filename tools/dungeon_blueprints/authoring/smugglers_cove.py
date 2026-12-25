"""Authoring source of data/themes/fantasy/dungeons/blueprints/smugglers_cove.json (run: python3 -I -B this.py > out).

A smugglers' cove was cut by the tide and improved by free-traders: a quay at the water, stores cut back into the
rock, a lookout over the sea, a counting room, and a stair that comes up somewhere respectable. The sea comes in
twice a day and the trade waits on it.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("smugglers_cove", "free-traders in the tide's own caves, with a quay, stores cut into the rock and a stair up to somewhere respectable",
         {"smugglers": ["crate", "barrel"], "sea_raiders": ["weapon_rack", "cove_cask_stack"], "drowned": ["flood_weed", "bone_pile"]},
         age_add="rubble", fragile=["lantern_post"], burnable=["cove_net_rack", "crate", "sack_pile"], soakable=["sack_pile"],
         wild_origin="The tide cut these caves, and free-traders gave them a quay, stores in the rock and a stair up to somewhere respectable")
k.prop("cove_cask_stack", [2.0, 1.0, 1.6], cover="high")
k.prop("cove_net_rack", [2.4, 0.4, 1.8])
k.prop("cove_mooring_post", [0.5, 0.5, 1.2], cover="low")
k.prop("cove_wreck_hull", [5.0, 3.0, 2.5], cover="high", climb=True)
k.prop("cove_quay_edge", [4.0, 1.0, 0.0], blocks=False)

k.room("cove_cliff_stair", ["cliff_stair"], ["entrance"],
       "The stair cut down from the cliff, a rope rail, a lantern hook, and the sea loud below.",
       wall=["lantern_post", "cove_mooring_post"], lights=[("lantern", (0.1, 0.1), 1.8)], count=(1, 1), zone="entry", required=True,
       clue="lantern_hook")
k.room("cove_tidal_quay", ["tidal_quay"], ["hall"],
       "The quay: a shelf of dressed rock along the tide water, ring bolts and posts, a boat or two pulled up.",
       size="hall", wall=["cove_mooring_post", "cove_mooring_post", "crate_stack", "barrel"], floor=[("cove_quay_edge", (0.5, 0.2))],
       count=(0, 1), zone="mid", clue="tide_marks")
k.room("cove_contraband_store", ["contraband_store"], ["room"],
       "A store cut back into the rock: bales, casks and crates stacked to the roof with chalk marks for their owners.",
       wall=["crate_stack", "cove_cask_stack", "sack_pile", "crate"], count=(1, 3), required=True, clue="chalk_marks")
k.room("cove_rum_cellar", ["rum_cellar"], ["room"],
       "A cellar of casks lying on racks, a tap in one, cups on a barrel head.",
       wall=["barrel_rack", "barrel_rack", "barrel"], count=(0, 2), clue="cask_brands")
k.room("cove_lookout_gallery", ["lookout_gallery"], ["room"],
       "A gallery to a slit in the cliff where a lookout watches for the excise cutter, a lamp to signal with.",
       wall=["bench", "lantern_post"], lights=[("lantern", (0.5, 0.05), 1.6)], count=(0, 1), clue="signal_code")
k.room("cove_net_loft", ["net_loft"], ["room", "side"],
       "A loft of nets and floats, honest gear for honest fishermen, should anyone ask.",
       wall=["cove_net_rack", "cove_net_rack", "sack_pile"], count=(0, 2), clue="false_bottom")
k.room("cove_counting_room", ["counting_room"], ["room"],
       "The counting room: a desk, a strongbox, a ledger of who was paid to look the other way.",
       wall=["desk", "strongbox", "shelf"], count=(0, 1), zone="mid", clue="bribe_ledger")
k.room("cove_hidey_hole", ["hidey_hole"], ["side"],
       "A hole behind a slab where a man and a cask can wait out a search.",
       size="small", wall=["barrel", "bedroll"], count=(0, 2), loot="cask", clue="slab_scrape")
k.room("cove_excise_cache", ["excise_cache"], ["reward"],
       "The best of the run, kept back from the buyers: silks, spirits, a strongbox.",
       size="small", wall=["strongbox", "cove_cask_stack"], count=(0, 3), zone="deep", loot="silks", clue="captains_mark")
k.room("cove_captains_cabin", ["captains_cabin"], ["key"],
       "The captain's cabin, built out of a ship's stern: a bunk, a sea chest, the key to the boom on a lanyard.",
       size="small", wall=["bunk", "chest", "map_table"], count=(0, 1), zone="mid", loot="key", clue="sea_chart")
k.room("cove_boom_chain_winch", ["boom_chain_winch"], ["lever"],
       "The winch of the boom chain that closes the sea tunnel to boats that have not paid.",
       size="small", wall=["winch", "chains"], count=(0, 1), clue="boom_chain")
k.room("cove_captains_landing", ["captains_landing"], ["boss"],
       "The captain's landing: the biggest cave, the ring's boat at its quay, and the captain with his best men round the cargo.",
       size="boss", wall=["cove_cask_stack", "crate_stack", "cove_mooring_post", "cove_mooring_post"],
       floor=[("cove_quay_edge", (0.5, 0.1))], count=(1, 1), zone="deep", required=True, loot="captains_chest", clue="ships_papers")
k.room("cove_false_wall_store", ["false_wall_store"], ["secret"],
       "A store behind a false wall of painted planks, for the cargo the ring keeps from its own buyers.",
       size="small", wall=["crate", "strongbox"], count=(0, 1), loot="hidden_cargo", clue="painted_planks")
k.room("cove_rope_stair", ["rope_stair", "sea_tunnel"], ["stair_up", "stair_down"],
       "A way between the cove's levels: a rope stair down a chimney in the rock, or a sea tunnel at low tide.",
       wall=["cove_mooring_post"], count=(0, 1), clue="tide_table")
k.room("cove_wreck_berth", ["wreck_berth"], ["set_piece"],
       "A sea cave with a wreck in it: a ship the wreckers' false light brought in, broken on the rocks and left to be stripped.",
       size="hall", wall=["cove_wreck_hull", "crate", "barrel"], count=(0, 1), zone="mid", clue="ships_bell")

k.near(["counting_room", "captains_cabin"], ["rum_cellar", "contraband_store"], ["boom_chain_winch", "tidal_quay"], ["excise_cache", "captains_landing"])
k.far(["captains_landing", "cliff_stair"], ["false_wall_store", "cliff_stair"])
k.reuse("sea_raiders", {"counting_room": "plunder_tally", "net_loft": "pirate_bunks"})
k.reuse("drowned", {"rum_cellar": "drowned_cellar", "tidal_quay": "drowned_quay"})
k.emit()
