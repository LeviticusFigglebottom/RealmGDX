"""Authoring source of data/themes/fantasy/dungeons/blueprints/haunted_manor.json (run: python3 -I -B this.py > out).

A haunted manor was built by a family to live in, with a great hall, a gallery for its portraits, a nursery, rooms
for the servants below stairs. One night something went wrong in it, and the household has been living that night
ever since. The rooms are as they left them, only older.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("haunted_manor", "a family to live in, with a long gallery for its portraits, a nursery, and servants below stairs, until one night went wrong",
         {"haunting": ["manor_portrait", "candles"], "restless_dead": ["bone_pile", "candles"], "grave_robbers": ["loot_pile", "sack_pile"],
          "cult": ["candles", "idol"]},
         age_add="manor_dust_sheet", fragile=["candles", "manor_portrait"], burnable=["tapestry", "manor_portrait", "bookcase", "bed"],
         soakable=["tapestry"])
k.prop("manor_portrait", [1.4, 0.1, 1.8], blocks=False)
k.prop("manor_dust_sheet", [1.6, 1.0, 1.0], cover="low")
k.prop("manor_harpsichord", [1.0, 2.0, 1.0], cover="low")
k.prop("manor_cradle", [0.8, 1.2, 0.8], cover="low")
k.prop("manor_grand_bed", [2.0, 2.4, 2.2], cover="high")

k.room("manor_entrance_hall", ["entrance_hall"], ["entrance"],
       "The entrance hall: a stopped clock, hats on the pegs, a coat over a chair as if its owner stepped out a moment ago.",
       wall=["manor_portrait", "chair", "manor_dust_sheet"], lights=[("candles", (0.1, 0.1), 1.4)], count=(1, 1), zone="entry",
       required=True, clue="stopped_clock")
k.room("manor_long_gallery", ["long_gallery"], ["hall"],
       "The long gallery: portraits of the family the whole length of it, every one turned to face the wall but one.",
       size="hall", wall=["manor_portrait", "manor_portrait", "manor_portrait", "bench"], count=(0, 1), zone="mid", clue="turned_portraits")
k.room("manor_drawing_room", ["drawing_room"], ["room"],
       "A drawing room: chairs round a cold hearth, a card game laid out, one hand thrown down.",
       wall=["hearth", "chair", "chair", "manor_dust_sheet"], count=(0, 2), required=True, clue="card_hand")
k.room("manor_dining_hall", ["dining_hall"], ["room", "set_piece"],
       "The dining hall: a long table laid for a feast that rotted where it stood, one chair knocked back.",
       wall=["long_table", "chair", "chair", "candles"], count=(0, 1), zone="mid", clue="poisoned_cup")
k.room("manor_nursery", ["nursery"], ["room"],
       "The nursery: a cradle that rocks, a rocking horse, a song you almost hear.",
       wall=["manor_cradle", "bed", "chest"], count=(0, 1), clue="nursery_rhyme")
k.room("manor_servants_hall", ["servants_hall"], ["room"],
       "The servants' hall below stairs: a long table, a row of bells on the wall, one still swinging.",
       wall=["long_table", "bench", "manor_dust_sheet"], count=(0, 2), zone="entry", clue="bell_board")
k.room("manor_library", ["manor_library"], ["room"],
       "The library: shelves to the ceiling, a ladder on its rail, the old lord's chair with the book still open on it.",
       wall=["bookcase", "bookcase", "desk", "chair"], count=(0, 1), zone="mid", clue="open_book")
k.room("manor_wine_cellar", ["wine_cellar"], ["room", "side"],
       "The wine cellar: racks of dusty bottles, one rack swung out from the wall.",
       wall=["barrel_rack", "barrel_rack", "barrel"], count=(0, 2), clue="swung_rack")
k.room("manor_maids_room", ["maids_room"], ["side"],
       "A maid's room under the eaves: a narrow bed, a chest, a letter she never sent.",
       size="small", wall=["cot", "chest"], count=(0, 2), loot="maids_letter", clue="unsent_letter")
k.room("manor_family_strongroom", ["family_strongroom"], ["reward"],
       "The family strongroom: the plate, the deeds, the jewels the lady was buried without.",
       size="small", wall=["strongbox", "chest", "shelf"], count=(0, 2), zone="deep", loot="family_plate", clue="deed_box")
k.room("manor_stewards_office", ["stewards_office"], ["key"],
       "The steward's office: ledgers to the ceiling and the house's keys in a locked case, the case open.",
       size="small", wall=["desk", "shelf", "chair"], count=(0, 1), zone="entry", loot="key", clue="stewards_ledger")
k.room("manor_dumbwaiter", ["dumbwaiter"], ["lever"],
       "The dumbwaiter's shaft and its rope; haul it and something comes up from below that should not.",
       size="small", wall=["winch", "shelf"], count=(0, 1), clue="dumbwaiter_rope")
k.room("manor_master_bedchamber", ["master_bedchamber"], ["boss"],
       "The master bedchamber, where it happened: the great bed, the curtains drawn, and whoever did it, still there.",
       size="boss", wall=["manor_grand_bed", "manor_portrait", "chest", "candles"], count=(1, 1), zone="deep", required=True,
       loot="lords_signet", clue="the_crime")
k.room("manor_priest_hole", ["priest_hole"], ["secret"],
       "A priest hole behind the panelling: room for one man, a candle, and a confession written in a hurry.",
       size="narrow", wall=["candles", "chest"], count=(0, 1), loot="confession", clue="hollow_panel")
k.room("manor_stairs", ["grand_stair", "cellar_stair"], ["stair_up", "stair_down"],
       "A stair of the house: the grand one with its carpet runner, or the cellar stair worn by servants' feet.",
       wall=["manor_portrait", "banner"], count=(0, 1), clue="footsteps")
k.room("manor_ballroom", ["ballroom"], ["set_piece"],
       "The ballroom, where the dancers still turn on some nights, a harpsichord in the corner playing itself.",
       size="hall", wall=["manor_harpsichord", "chair", "chair", "manor_portrait"], count=(0, 1), zone="mid", clue="dance_card")

k.near(["dining_hall", "servants_hall"], ["stewards_office", "entrance_hall"], ["nursery", "master_bedchamber"], ["family_strongroom", "master_bedchamber"])
k.far(["master_bedchamber", "entrance_hall"], ["priest_hole", "servants_hall"])
k.reuse("grave_robbers", {"family_strongroom": "plunder_store", "dining_hall": "robbers_camp"})
k.reuse("cult", {"ballroom": "rite_hall", "manor_library": "forbidden_reading"})
k.emit()
