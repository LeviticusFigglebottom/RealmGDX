"""Authoring source of data/themes/fantasy/dungeons/blueprints/oubliette.json (run: python3 -I -B this.py > out).

A gaol and oubliette was built by a lord to keep his enemies under his feet: cell blocks off a grid of passages, a
room for questions, a guard room with the keys, and at the bottom the oubliette, a shaft you were dropped into and
forgotten. The lord is gone; the gaolers stayed for whoever pays; the forgotten never left.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("oubliette", "a lord's gaol, to keep his enemies under his feet: cells off a grid of passages, and at the bottom the pit of forgetting",
         {"gaolers": ["weapon_rack", "barrel"], "forgotten": ["bone_pile", "gaol_scratched_tally"], "vermin": ["bone_pile", "sack_pile"],
          "bandits": ["crate", "bedroll"]},
         age_add="rubble", fragile=["candles", "torch_sconce"], burnable=["straw_pile", "bedroll"], soakable=["straw_pile"])
k.prop("gaol_cell_door", [1.4, 0.3, 2.4])
k.prop("gaol_scratched_tally", [1.6, 0.1, 1.2], blocks=False)
k.prop("gaol_shackle_wall", [3.0, 0.4, 2.0])
k.prop("gaol_rack", [1.2, 2.4, 1.0], cover="low")
k.prop("gaol_pit_grate", [3.0, 3.0, 0.0], blocks=False)

k.room("gaol_gatehouse_stair", ["gatehouse_stair"], ["entrance"],
       "The stair down from the gatehouse: a desk where prisoners were written in, the book still open.",
       wall=["desk", "gaol_shackle_wall", "torch_sconce"], count=(1, 1), zone="entry", required=True, clue="intake_book")
k.room("gaol_cell_crossing", ["cell_crossing"], ["junction"],
       "A crossing of cell passages, a drain in the middle, doors on every side.",
       wall=["gaol_cell_door", "gaol_cell_door"], floor=[("drain_grate", (0.5, 0.5))], count=(0, 6), clue="cell_numbers")
k.room("gaol_cell_block", ["cell_block"], ["room"],
       "A block of cells behind bars, straw on the floors, a bucket in each, scratches on every wall.",
       wall=["cell_bars", "cell_bars", "gaol_cell_door", "gaol_scratched_tally"], count=(1, 4), required=True, clue="scratched_names")
k.room("gaol_question_room", ["question_room"], ["room", "set_piece"],
       "The questioning room: a chair with straps, a rack, a brazier, a clerk's stool in the corner to write down the answers.",
       wall=["gaol_shackle_wall", "brazier", "chair"], floor=[("gaol_rack", (0.25, 0.3))], count=(0, 1), zone="mid", clue="clerks_record")
k.room("gaol_guard_room", ["guard_room"], ["room"],
       "The guard room: a table, dice, a rack of cudgels, a board of hooks for the keys of the blocks.",
       wall=["weapon_rack", "table", "bench", "barrel"], count=(0, 2), zone="entry", clue="key_hooks")
k.room("gaol_debtors_hall", ["debtors_hall"], ["room"],
       "The debtors' hall, where the poor were kept together until someone paid, their names chalked with their sums.",
       wall=["bench", "bench", "gaol_scratched_tally", "straw_pile"], count=(0, 1), clue="chalked_debts")
k.room("gaol_condemned_row", ["condemned_row"], ["room"],
       "The condemned row: single cells facing one way, toward the door they would be taken out by.",
       wall=["cell_bars", "gaol_cell_door", "gaol_cell_door"], count=(0, 1), zone="deep", clue="last_words")
k.room("gaol_solitary_cell", ["solitary_cell"], ["side"],
       "A cell too low to stand and too short to lie in.",
       size="small", wall=["gaol_shackle_wall", "gaol_scratched_tally"], count=(0, 3), loot="hidden_letter", clue="scratched_tally")
k.room("gaol_confiscated_goods", ["confiscated_goods"], ["reward"],
       "Everything taken off the prisoners, labelled and shelved, as if one day it would be given back.",
       size="small", wall=["shelf", "chest", "crate"], count=(0, 3), zone="deep", loot="confiscated", clue="labels")
k.room("gaol_turnkeys_room", ["turnkeys_room"], ["key"],
       "The turnkey's room: his cot, his ale, and the great ring of keys.",
       size="small", wall=["cot", "barrel", "table"], count=(0, 1), zone="mid", loot="key", clue="key_ring")
k.room("gaol_cell_lever_bank", ["cell_lever_bank"], ["lever"],
       "A bank of levers that throw the bolts of a whole block at once, each lever stamped with a number.",
       size="small", wall=["lever", "lever", "chains"], count=(0, 1), clue="numbered_levers")
k.room("gaol_the_oubliette", ["the_oubliette"], ["boss"],
       "The oubliette: a round vault with a grate in the floor over the pit, and what has climbed out of the pit standing round it.",
       size="boss", wall=["gaol_shackle_wall", "gaol_shackle_wall", "bone_pile", "chains"], floor=[("gaol_pit_grate", (0.5, 0.5))],
       count=(1, 1), zone="deep", required=True, loot="forgotten_ring", clue="names_in_the_wall")
k.room("gaol_escape_tunnel", ["escape_tunnel"], ["secret"],
       "A tunnel scraped out with a spoon over twenty years, behind a loose stone in a cell, nearly finished.",
       size="narrow", wall=["rubble", "bedroll"], count=(0, 1), loot="spoon_and_map", clue="loose_stone")
k.room("gaol_warders_stair", ["warders_stair", "lower_cells"], ["stair_up", "stair_down"],
       "A narrow stair between the gaol's levels, a gate at the top and another at the bottom.",
       wall=["cell_bars", "torch_sconce"], count=(0, 1), clue="gate_marks")
k.room("gaol_gallows_yard", ["gallows_yard"], ["set_piece"],
       "A yard under a shaft of grey light where the gallows stood, its beam still up.",
       size="hall", wall=["stocks", "gaol_shackle_wall", "timber_frame"], floor=[("trapdoor", (0.5, 0.4))], count=(0, 1), zone="mid",
       clue="hangmans_tally")

k.near(["guard_room", "gatehouse_stair"], ["turnkeys_room", "guard_room"], ["question_room", "cell_block"], ["confiscated_goods", "guard_room"])
k.far(["the_oubliette", "gatehouse_stair"], ["escape_tunnel", "guard_room"])
k.reuse("bandits", {"guard_room": "bandit_mess", "debtors_hall": "ransom_cells"})
k.reuse("vermin", {"debtors_hall": "rat_court_gaol"})
k.emit()
