"""Authoring source of data/themes/fantasy/dungeons/blueprints/beast_nest.json (run: python3 -I -B this.py > out).

A beast's nest was dug, not built: a pack scratched it out under a bank of roots and widened it every litter, drags
its kills in along the same trail, and marks its ground at the posts. Small and close, the smell first.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("beast_nest", "a pack's den",
         {"wild_pack": ["bone_pile", "nest_scrape"], "beasts": ["web_mass", "bone_pile"]},
         age_add="root_mass", fragile=["nest_scrape"], burnable=["nest_scrape", "bedroll"], soakable=["nest_scrape"],
         wild_origin="A pack dug this under a bank of roots and widened it litter by litter, its kills dragged in along one trail")
k.prop("nest_scrape", [3.0, 2.0, 0.3], blocks=False)
k.prop("nest_scent_post", [0.8, 0.8, 1.6], cover="low")
k.prop("nest_drag_marks", [1.0, 5.0, 0.0], blocks=False)
k.prop("nest_snare_line", [3.0, 0.2, 0.4], blocks=False)

k.room("nest_scratched_hole", ["scratched_hole"], ["entrance"],
       "A hole scratched under the roots, the earth packed hard by paws, hair caught on every root.",
       wall=["root_mass", "bone_pile"], floor=[("nest_drag_marks", (0.5, 0.5))], count=(1, 1), zone="entry", required=True, clue="paw_prints")
k.room("nest_sleeping_hollow", ["sleeping_hollow"], ["room"],
       "The hollow where the pack sleeps in a heap: scrapes in the earth, warm still.",
       wall=["root_mass", "bone_pile"], floor=[("nest_scrape", (0.3, 0.3)), ("nest_scrape", (0.7, 0.6))], count=(1, 3), required=True,
       clue="shed_hair")
k.room("nest_gnawing_hollow", ["gnawed_bone_cave"], ["room"],
       "Bones cracked for the marrow and dropped where they were finished, a collar among them.",
       wall=["bone_pile", "bone_pile", "bone_midden"], floor=[("bones_named", (0.4, 0.3))], count=(0, 2), clue="dog_collar")
k.room("nest_scent_post", ["scent_post"], ["room"],
       "A root post the pack marks: rubbed bare, reeking, gouged at the height of a big dog's shoulder.",
       wall=["nest_scent_post", "root_mass"], count=(0, 1), clue="gouge_height")
k.room("nest_drag_trail", ["drag_trail"], ["room"],
       "The trail the kills come in by, worn into a groove, wool and hide caught on the stones.",
       wall=["root_mass"], floor=[("nest_drag_marks", (0.5, 0.5))], count=(0, 2), clue="wool_tufts")
k.room("nest_puddle_cave", ["puddle_cave"], ["room"],
       "A low cave where seep water pools; the pack drinks here and the prints in the mud tell how many.",
       wall=["root_mass", "boulder"], floor=[("pool", (0.5, 0.4))], count=(0, 1), clue="prints_in_mud")
k.room("nest_cub_den", ["cub_den"], ["side"],
       "The cubs' den, too small for a grown beast, scattered with chewed boots.",
       size="small", wall=["bone_pile"], floor=[("nest_scrape", (0.5, 0.4))], count=(0, 2), loot="chewed_boots", clue="cub_prints")
k.room("nest_dead_travellers_kit", ["dead_travellers_kit"], ["reward"],
       "Where the pack dragged a traveller and left what it could not eat: a pack, a purse, a walking staff.",
       size="small", wall=["sack_pile", "bone_pile"], floor=[("bones_named", (0.5, 0.4))], count=(0, 2), zone="deep", loot="travellers_pack",
       clue="travel_pass")
k.room("nest_poachers_camp", ["poachers_camp"], ["key", "room"],
       "A poachers' camp dug in at the side, snares laid out to dry, their key and their luck both run out.",
       size="small", wall=["bedroll", "campfire", "nest_snare_line"], count=(0, 1), zone="mid", loot="key", clue="poachers_tally")
k.room("nest_root_choke", ["root_choke"], ["lever"],
       "A choke of roots over a crawl; one great root wedged with a stone holds the rest up.",
       size="small", wall=["root_mass"], count=(0, 1), clue="wedge_stone")
k.room("nest_alpha_den", ["alpha_den"], ["boss"],
       "The alpha's den: the biggest hollow, the best bones, and the beast that leads the pack, waiting.",
       size="boss", wall=["bone_midden", "root_mass", "bone_pile"], floor=[("nest_scrape", (0.5, 0.2))],
       count=(1, 1), zone="deep", required=True, loot="trophy", clue="old_spear_wound")
k.room("nest_old_sett", ["old_sett"], ["secret"],
       "An older sett the pack broke into and never used: dry, cramped, and a badger's hoard of shiny things.",
       size="store", wall=["root_mass", "chest"], count=(0, 1), loot="shiny_hoard", clue="badger_runs")
k.room("nest_bank_climb", ["bank_climb", "root_drop"], ["stair_up", "stair_down"],
       "A climb through roots and packed earth between the nest's levels, claw-holds worn into the bank.",
       wall=["root_mass"], count=(0, 1), clue="claw_holds")
k.room("nest_killing_ring", ["killing_ring"], ["set_piece"],
       "A ring of trampled earth where the pack teaches its young to kill, the bones of the lessons round its rim.",
       size="hall", wall=["bone_pile", "bone_pile", "bone_midden"], floor=[("nest_scrape", (0.5, 0.5))], count=(0, 1), zone="mid",
       clue="training_bones")

k.near(["cub_den", "sleeping_hollow"], ["gnawed_bone_cave", "drag_trail"], ["poachers_camp", "root_choke"])
k.far(["alpha_den", "scratched_hole"], ["poachers_camp", "alpha_den"])
k.reuse("beasts", {"sleeping_hollow": "web_cave", "cub_den": "web_nest"})
k.emit()
