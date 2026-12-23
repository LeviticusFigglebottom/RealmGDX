"""Authoring source of data/themes/fantasy/dungeons/blueprints/cult_shrine.json (run: python3 -I -B this.py > out).

A cult shrine was built honestly, as a saint's shrine with a cloister and an undercroft for pilgrims. A cult moved in
beneath it, chiselled the saint's face off, and found a different god in the dark. The true shrine is still there,
walled up.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("cult_shrine", "a saint's shrine with a cloister for pilgrims, built honestly, until a cult moved in beneath it and found another god",
         {"cult": ["idol", "candles"], "restless_dead": ["bone_pile", "candles"], "bandits": ["crate", "bedroll"]},
         age_add="rubble", fragile=["candles", "shrine_veil"], burnable=["shrine_veil", "pew", "scroll_rack", "bedroll"], soakable=["candles"])
k.prop("shrine_veil", [3.0, 0.2, 3.0], blocks=False)
k.prop("shrine_defaced_saint", [1.2, 1.2, 2.6], cover="high")
k.prop("shrine_blood_basin", [1.6, 1.6, 1.0], cover="low")
k.prop("shrine_penitent_cage", [1.4, 1.4, 2.2], cover="high")

k.room("shrine_door_room", ["shrine_door"], ["entrance"],
       "The shrine's door: an altar with the saint's face chiselled off, and behind it the stair the pilgrims were never shown.",
       wall=["shrine_defaced_saint", "pew", "candles"], lights=[("candles", (0.5, 0.05), 1.2)], count=(1, 1), zone="entry", required=True,
       clue="chiselled_face")
k.room("shrine_processional_cloister", ["processional_cloister"], ["hall"],
       "The cloister the pilgrims walked, its painted saints whitewashed over and new figures painted on the white.",
       size="hall", wall=["column_pair", "carved_relief", "candles"], count=(0, 1), zone="mid", clue="overpainted_saints")
k.room("shrine_initiates_dormitory", ["initiates_dormitory"], ["room"],
       "The initiates' dormitory: rows of pallets, a robe folded on each, a list of names on the door.",
       wall=["cot", "cot", "cot", "chest"], count=(0, 2), clue="initiate_list")
k.room("shrine_rite_scriptorium", ["rite_scriptorium"], ["room"],
       "The scriptorium where the rites are copied: desks, ink, a book whose pages are not in any letters you know.",
       wall=["desk", "scroll_rack", "lectern"], count=(0, 1), zone="mid", clue="rite_book")
k.room("shrine_votive_hall", ["votive_hall"], ["room", "set_piece"],
       "A hall of votive offerings: hundreds of little figures of wax and clay, the old ones to the saint, the new ones to something else.",
       wall=["shrine_niche", "shrine_niche", "offering_bowl", "candles"], count=(1, 2), required=True, clue="new_votives")
k.room("shrine_penitents_cells", ["penitents_cells"], ["room"],
       "The penitents' cells, where the doubters are kept to think: cages, and a hymn scratched into the bars.",
       wall=["shrine_penitent_cage", "shrine_penitent_cage", "chains"], count=(0, 1), clue="scratched_hymn")
k.room("shrine_robing_room", ["robing_room"], ["room", "side"],
       "The robing room: hooded robes on pegs, masks on a shelf, one peg empty.",
       wall=["shelf", "chest", "weapon_rack"], count=(0, 1), zone="entry", clue="empty_peg")
k.room("shrine_votive_niche", ["votive_niche"], ["side"],
       "A niche where the saint's relics were kept, the relics thrown down and something else set up in their place.",
       size="small", wall=["shrine_niche", "candles"], count=(0, 2), loot="relic_fragment", clue="thrown_relics")
k.room("shrine_tithe_coffer", ["tithe_coffer"], ["reward"],
       "The coffer of the cult's tithes: the pilgrims' coin and the pilgrims' rings.",
       size="small", wall=["strongbox", "chest"], count=(0, 2), zone="deep", loot="tithe", clue="tithe_roll")
k.room("shrine_hierophants_cell", ["hierophants_cell"], ["key"],
       "The hierophant's cell: a bed, a desk, letters from people of standing in the country round, the undercroft key in a box.",
       size="small", wall=["bed", "desk", "chest"], count=(0, 1), zone="mid", loot="key", clue="patrons_letters")
k.room("shrine_veil_rope", ["veil_rope"], ["lever"],
       "The rope that draws the veil before the sanctum, and the counterweight that holds the sanctum door.",
       size="small", wall=["shrine_veil", "counterweight"], count=(0, 1), clue="veil_rope")
k.room("shrine_blood_altar", ["blood_altar"], ["boss"],
       "The blood altar: a sanctum dug under the old one, a basin, a ring, the hierophant and the thing they call down.",
       size="boss", wall=["shrine_defaced_saint", "idol", "candles", "candles"], floor=[("ritual_circle", (0.5, 0.45))],
       lights=[("candles", (0.5, 0.05), 1.2)], count=(1, 1), zone="deep", required=True, loot="cult_relic", clue="summoning_words")
k.room("shrine_true_shrine", ["true_shrine"], ["secret"],
       "The true shrine, walled up by the cult: the saint's tomb untouched, the candles the last pilgrim lit burned to nubs.",
       size="small", wall=["sarcophagus", "candles", "shrine_niche"], count=(0, 1), zone="deep", loot="saints_relic", clue="walled_door")
k.room("shrine_stairs", ["bell_stair", "undercroft_stair"], ["stair_up", "stair_down"],
       "A stair of the shrine: the bell tower's, or the one down into the undercroft, its steps worn into dishes by pilgrims.",
       wall=["candles", "carved_relief"], count=(0, 1), clue="worn_steps")
k.room("shrine_sacrifice_pit", ["sacrifice_pit"], ["set_piece"],
       "The sacrifice pit: a shaft in the floor with a grate over it, a stain round the grate, and something breathing below.",
       size="hall", wall=["shrine_blood_basin", "chains", "candles"], floor=[("trapdoor", (0.5, 0.5))], count=(0, 1), zone="mid",
       clue="breathing_below")

k.near(["robing_room", "shrine_door"], ["hierophants_cell", "blood_altar"], ["tithe_coffer", "hierophants_cell"], ["veil_rope", "processional_cloister"])
k.far(["blood_altar", "shrine_door"], ["true_shrine", "shrine_door"])
k.reuse("bandits", {"initiates_dormitory": "bandit_bunks", "tithe_coffer": "loot_store"})
k.reuse("restless_dead", {"votive_hall": "ossuary_hall"})
k.emit()
