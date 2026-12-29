"""Authoring source of data/themes/fantasy/dungeons/blueprints/insect_hive.json (run: python3 -I -B this.py > out).

An insect hive was chewed, not built: workers carried the clay out grain by grain and built the galleries back with
it and with chewed wood, cell on cell, round a queen who has not moved in years. It hums.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("insect_hive", "a queen and her brood",
         {"swarm": ["hive_cell_wall", "hive_husk"], "beasts": ["web_mass", "egg_clutch"], "vermin": ["bone_pile", "sack_pile"]},
         age_add="rubble", fragile=["hive_wax_drip"], burnable=["hive_cell_wall", "hive_paper_curtain"], soakable=["hive_wax_drip"],
         wild_origin="This was chewed out of clay grain by grain and built back with wood-pulp, cell on cell, round a queen who has not moved in years")
k.prop("hive_cell_wall", [3.0, 0.5, 2.4])
k.prop("hive_paper_curtain", [3.0, 0.2, 2.6], blocks=False)
k.prop("hive_husk", [1.2, 1.0, 0.8], cover="low")
k.prop("hive_cocoon", [0.9, 0.9, 2.0], cover="low")
k.prop("hive_wax_drip", [1.0, 1.0, 0.1], blocks=False)
k.prop("hive_queen_mass", [5.0, 3.5, 2.2], cover="high")

k.room("hive_mouth_room", ["hive_mouth"], ["entrance"],
       "The hive's mouth: a gallery of pocked clay where the guards wait, antennae first.",
       wall=["hive_cell_wall", "hive_paper_curtain"], count=(1, 1), zone="entry", required=True, clue="pocked_clay")
k.room("hive_brood_cells", ["brood_cells"], ["room"],
       "Walls of six-sided cells, each with a grub in it the size of a lamb, fed and turned by workers that ignore you until you touch one.",
       wall=["hive_cell_wall", "hive_cell_wall", "hive_cell_wall"], count=(1, 3), required=True, clue="grub_count")
k.room("hive_fungus_garden", ["fungus_garden"], ["room"],
       "A garden of pale fungus on beds of chewed leaf, tended in the dark: what the hive eats.",
       wall=["fungus_cluster", "fungus_cluster", "hive_cell_wall"], lights=[("glow", (0.1, 0.1), 0.6)], count=(0, 2), clue="leaf_beds")
k.room("hive_waxen_gallery", ["waxen_gallery"], ["room"],
       "A gallery glazed with wax, slick underfoot, light from somewhere running along it like honey.",
       wall=["hive_paper_curtain", "hive_cell_wall"], floor=[("hive_wax_drip", (0.3, 0.4)), ("hive_wax_drip", (0.7, 0.6))], count=(0, 2),
       clue="wax_slick")
k.room("hive_nectar_store", ["nectar_store"], ["room", "side"],
       "Cells brimming with black honey, the store the hive would die for.",
       wall=["hive_cell_wall", "jar_shelf"], floor=[("hive_wax_drip", (0.5, 0.5))], count=(0, 2), clue="black_honey")
k.room("hive_husk_heap", ["husk_heap"], ["room"],
       "Where the hive throws its dead: husks in drifts, and among them the husks of other things.",
       wall=["hive_husk", "hive_husk", "bone_pile"], count=(0, 1), clue="foreign_husk")
k.room("hive_drone_cell", ["drone_cell"], ["side"],
       "A cell of sleeping drones hanging from the roof in a cluster that hums when you breathe.",
       size="small", wall=["hive_cocoon", "hive_cell_wall"], count=(0, 2), loot="royal_jelly", clue="hanging_cluster")
k.room("hive_cocooned_victims", ["cocooned_victims"], ["reward"],
       "Victims wrapped and stood against the walls to keep: a pedlar, a beekeeper, a sheep, their things still on them.",
       size="small", wall=["hive_cocoon", "hive_cocoon", "sack_pile"], count=(0, 3), zone="deep", loot="victims_purse", clue="veil_and_smoker")
k.room("hive_dead_beekeepers_post", ["dead_beekeepers_post"], ["key", "room"],
       "The post of a beekeeper who came to smoke the hive out: his pots, his veil, the key to the old plug on his belt.",
       size="store", wall=["table", "jar_shelf", "bedroll"], count=(0, 1), zone="mid", loot="key", clue="beekeepers_notes")
k.room("hive_wax_plug", ["wax_plug"], ["lever"],
       "A plug of hardened wax as big as a door, sealing a gallery; warmth, or a strong arm on the old bar, will shift it.",
       size="small", wall=["hive_cell_wall", "lever"], count=(0, 1), clue="bar_marks")
k.room("hive_queens_chamber", ["queens_chamber"], ["boss"],
       "The queen's chamber: a vault of paper and wax, the queen's bloated body filling the back of it, her soldiers round her.",
       size="boss", wall=["hive_queen_mass", "hive_cell_wall", "hive_cell_wall", "hive_husk"],
       floor=[("hive_wax_drip", (0.5, 0.5))], count=(1, 1), zone="deep", required=True, loot="queens_amber", clue="queens_scent")
k.room("hive_dry_old_comb", ["dry_old_comb"], ["secret"],
       "An old comb the hive walled off when it grew: dry, brittle, and full of amber that dripped and set long ago.",
       size="narrow", wall=["hive_cell_wall", "chest"], count=(0, 1), loot="amber", clue="dry_draught")
k.room("hive_vent_shafts", ["vent_shaft_up", "deep_cells"], ["stair_up", "stair_down"],
       "A shaft the workers keep open for air, its walls ribbed with footholds of hardened clay.",
       wall=["hive_cell_wall"], count=(0, 1), clue="air_hum")
k.room("hive_great_comb", ["great_comb"], ["set_piece"],
       "The great comb: a hall walled from floor to roof in cells, thousands of them, every one with something moving in it.",
       size="hall", wall=["hive_cell_wall", "hive_cell_wall", "hive_cell_wall", "hive_cell_wall"], count=(0, 1), zone="mid",
       clue="comb_pattern")

k.near(["brood_cells", "queens_chamber"], ["nectar_store", "fungus_garden"], ["drone_cell", "brood_cells"], ["dead_beekeepers_post", "wax_plug"])
k.far(["queens_chamber", "hive_mouth"], ["husk_heap", "queens_chamber"])
k.reuse("beasts", {"brood_cells": "web_nursery", "husk_heap": "larder"})
k.emit()
