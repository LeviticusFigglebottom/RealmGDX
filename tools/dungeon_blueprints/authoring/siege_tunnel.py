"""Authoring source of data/themes/fantasy/dungeons/blueprints/siege_tunnel.json (run: python3 -I -B this.py > out).

A siege tunnel was dug by an army's sappers under a wall they could not climb: twin galleries propped with timber,
a powder store, listening posts, the chamber under the wall packed for the firing. The defenders dug countermines to
meet them, and both sides fought and died in the dark. The props are still holding, mostly.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("siege_tunnel", "an army's sappers, digging under a wall they could not climb, and the defenders' countermines coming to meet them",
         {"siege_dead": ["sap_fallen_sapper", "weapon_rack"], "goblins": ["sack_pile", "campfire"], "bandits": ["crate", "bedroll"]},
         age_add="rubble", fragile=["torch_sconce"], burnable=["sap_gabion", "timber_frame", "crate", "bedroll"], soakable=["sap_powder_keg"])
k.prop("sap_gabion", [1.2, 1.2, 1.6], cover="high")
k.prop("sap_powder_keg", [0.8, 0.8, 1.0], cover="low")
k.prop("sap_listening_drum", [0.8, 0.8, 0.6], cover="low")
k.prop("sap_fallen_sapper", [1.0, 2.0, 0.5], blocks=False)
k.prop("sap_prop_bank", [3.0, 0.5, 3.0])

k.room("sap_head_room", ["sap_head"], ["entrance"],
       "The sap head: the trench comes in under a roof of timber and turf, gabions on both sides, the old wall overhead.",
       wall=["sap_gabion", "sap_prop_bank", "tool_rack"], count=(1, 1), zone="entry", required=True, clue="trench_marks")
k.room("sap_gallery_crossing", ["gallery_crossing"], ["junction"],
       "A crossing of galleries, the timber props thicker here, a chalk arrow on one pointing the way to the wall.",
       wall=["sap_prop_bank", "timber_prop"], count=(0, 6), clue="chalk_arrow")
k.room("sap_mine_gallery", ["mine_gallery"], ["room"],
       "A gallery propped every pace with timber, the spoil carried back and banked along the walls.",
       wall=["sap_prop_bank", "sap_prop_bank", "spoil_heap"], count=(1, 4), required=True, clue="prop_dates")
k.room("sap_powder_store", ["siege_powder_store"], ["room", "side"],
       "The powder store: kegs on a dry floor of planks, a sign against fire in three languages.",
       wall=["sap_powder_keg", "sap_powder_keg", "sap_powder_keg", "crate"], count=(0, 1), zone="mid", clue="no_fire_sign")
k.room("sap_sappers_billet", ["sappers_billet"], ["room"],
       "Where the sappers slept in shifts: bunks of planks, a cold brazier, dice.",
       wall=["bunk", "bunk", "brazier", "table"], count=(0, 2), clue="pay_tally")
k.room("sap_listening_post", ["listening_post"], ["room"],
       "A listening post: a drum with peas on its skin to catch the enemy's picks, and a sapper still bent over it.",
       wall=["sap_listening_drum", "sap_fallen_sapper", "bench"], count=(0, 2), clue="pea_drum")
k.room("sap_countermine_breach", ["countermine_breach"], ["room", "set_piece"],
       "Where the countermine broke through: two tunnels meeting in a burst of rock, and the bones of both sides in the gap.",
       wall=["rubble_heap", "sap_fallen_sapper", "weapon_rack"], count=(0, 2), zone="mid", clue="two_uniforms")
k.room("sap_spoil_pocket", ["spoil_pocket"], ["side"],
       "A pocket where the spoil was dumped when the galleries ran long.",
       size="small", wall=["spoil_heap", "rubble"], count=(0, 2), loot="lost_tool", clue="dumped_spoil")
k.room("sap_paymasters_chest", ["paymasters_chest"], ["reward"],
       "The paymaster's corner, where the sappers were paid by lamplight; his chest is still here.",
       size="small", wall=["strongbox", "desk"], count=(0, 2), zone="deep", loot="pay_chest", clue="pay_roll")
k.room("sap_engineers_post", ["engineers_post"], ["key"],
       "The engineer's post: plans of the wall pinned to a board, a level, the key to the powder store on a nail.",
       size="small", wall=["map_table", "tool_rack", "chair"], count=(0, 1), zone="mid", loot="key", clue="wall_plans")
k.room("sap_prop_release", ["prop_release"], ["lever"],
       "The prop release: the main props tied to one rope, to bring the gallery down behind a retreat.",
       size="small", wall=["sap_prop_bank", "chains", "lever"], count=(0, 1), clue="rope_to_props")
k.room("sap_chamber_under_the_wall", ["chamber_under_the_wall"], ["boss"],
       "The chamber under the wall: packed with powder that never fired, the fuse cut, and the dead of both sides guarding it.",
       size="boss", wall=["sap_powder_keg", "sap_powder_keg", "sap_prop_bank", "sap_prop_bank", "banner"],
       count=(1, 1), zone="deep", required=True, loot="generals_seal", clue="cut_fuse")
k.room("sap_sally_tunnel", ["sally_tunnel"], ["secret"],
       "The defenders' sally tunnel, cut long before the siege, its door hidden in the gallery wall.",
       size="narrow", wall=["chest", "timber_prop"], count=(0, 1), loot="defenders_cache", clue="hollow_knock")
k.room("sap_ramps", ["sap_ramp", "deep_countermine"], ["stair_up", "stair_down"],
       "A ramp between the levels of the works, planked, with a rope to haul the spoil.",
       wall=["sap_prop_bank", "winch"], count=(0, 1), clue="haul_rope")
k.room("sap_camouflet", ["camouflet"], ["set_piece"],
       "A camouflet: a chamber blown out under the enemy's gallery to bury them, its roof cracked, its floor a slope of rubble.",
       size="hall", wall=["rubble_heap", "rubble_heap", "sap_fallen_sapper"], count=(0, 1), zone="mid", clue="blast_scorch")

k.near(["engineers_post", "siege_powder_store"], ["paymasters_chest", "sappers_billet"], ["listening_post", "mine_gallery"], ["prop_release", "gallery_crossing"])
k.far(["chamber_under_the_wall", "sap_head"], ["sally_tunnel", "sap_head"])
k.reuse("goblins", {"sappers_billet": "goblin_den", "siege_powder_store": "loot_sorting"})
k.reuse("bandits", {"sappers_billet": "bandit_bunks"})
k.emit()
