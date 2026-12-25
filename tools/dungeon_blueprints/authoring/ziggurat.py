"""Authoring source of data/themes/fantasy/dungeons/blueprints/ziggurat.json (run: python3 -I -B this.py > out).

A stepped pyramid that a people of star-watchers raised to keep the count of days: terraces, one great stair, a shaft that
lets the sun down to the shrine once a year. The forest has it now. Dry inside, and cold. Its keepers never stopped counting.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("ziggurat", "keeping the count of days, and bringing the sun down one shaft on the last of them",
         {"day_keepers": ["ziggurat_offering_heap", "fire_bowl"], "beasts": ["bone_pile", "root_mass"], "grave_robbers": ["sack_pile", "crate"]},
         age_add="ziggurat_loose_roots", fragile=["ziggurat_offering_heap"], burnable=["cot", "sack_pile", "ziggurat_offering_heap"],
         soakable=["sack_pile"])
k.prop("ziggurat_stone_jaguar", [1.4, 2.2, 1.6], cover="high")
k.prop("ziggurat_serpent_rail", [3.0, 0.6, 1.0], cover="low")
k.prop("ziggurat_calendar_stone", [2.6, 0.5, 2.6], cover="high")
k.prop("ziggurat_offering_heap", [1.6, 1.0, 0.7], cover="low")
k.prop("ziggurat_sun_disc", [2.4, 2.4, 0.1], blocks=False, light=True)
k.prop("ziggurat_loose_roots", [1.4, 0.8, 1.2], cover="low")
k.prop("ziggurat_hung_roots", [2.4, 0.8, 3.0], blocks=False)

k.room("ziggurat_doorway", ["upper_doorway"], ["entrance"],
       "Inside the upper doorway the heat stops as if it had been cut. A cold breath comes up the stair, and the creepers at the sill all lean away from it.",
       wall=["ziggurat_stone_jaguar", "ziggurat_hung_roots"], lights=[("daylight_mouth", (0.5, 1.0), 3.5)], count=(1, 1), zone="entry",
       required=True, clue="leaning_creepers")
k.room("ziggurat_great_stair", ["great_stair"], ["hall", "junction"],
       "The great stair, between two stone serpents whose tails are at the bottom and whose heads you have not reached yet. The treads are too shallow for a foot: one had to climb it sideways, bowing.",
       size="hall", wall=["ziggurat_serpent_rail", "ziggurat_serpent_rail", "ziggurat_stone_jaguar"], lights=[("sconce", (0.1, 0.5), 2.0)],
       count=(0, 3), zone="mid", clue="sideways_treads")
k.room("ziggurat_calendar_hall", ["calendar_hall"], ["room", "junction"],
       "Ring within ring of small square faces, each a day, each with its tongue out. A peg stands in one of them. It is today's.",
       wall=["ziggurat_calendar_stone", "ziggurat_calendar_stone", "tally_board"], lights=[("sconce", (0.1, 0.5), 2.0)], count=(1, 2),
       required=True, clue="peg_in_today")
k.room("ziggurat_jaguar_hall", ["jaguar_hall"], ["room"],
       "Stone jaguars lie along both walls with their paws crossed, one for each night of a month. One place is empty, and worn as smooth as the rest.",
       wall=["ziggurat_stone_jaguar", "ziggurat_stone_jaguar", "ziggurat_stone_jaguar"], lights=[("sconce", (0.9, 0.5), 2.0)], count=(0, 2),
       clue="empty_plinth")
k.room("ziggurat_keepers_cells", ["day_keepers_cells"], ["room"],
       "Cells for the priests who kept the days, each with a cot, a slit toward one star, and a wall of scratches in fives. The last scratch is fresh.",
       wall=["cot", "cot", "jar_shelf", "scroll_rack"], lights=[("candles", (0.1, 0.5), 1.2)], count=(0, 2), clue="fresh_scratch")
k.room("ziggurat_offering_terrace", ["offering_terrace"], ["room"],
       "Maize cobs in rows, honey in stopped jars, small clay dogs. Nothing here has rotted; it is too dry for that, and too cold.",
       wall=["ziggurat_offering_heap", "ziggurat_offering_heap", "jar_shelf", "fire_bowl"], floor=[("offering_bowl", (0.5, 0.14))],
       lights=[("fire_bowl", (0.5, 0.1), 1.0)], count=(1, 2), required=True, clue="clay_dogs")
k.room("ziggurat_rooted_hall", ["rooted_hall"], ["room"],
       "A fig on the terrace above has put its roots through the vault and gone on down through the floor. They have taken the painted plaster with them, so that a row of kings now stands about in pieces, held up in the air.",
       wall=["root_mass", "ziggurat_hung_roots", "rubble"], count=(0, 2), clue="hanging_kings")
k.room("ziggurat_ball_court", ["ball_court"], ["room"],
       "A long court with sloping sides, and a stone ring high on each wall. The scores are cut in the kerb: the losers' names go on a little further than the winners' do.",
       size="hall", wall=["ziggurat_serpent_rail", "carved_relief", "carved_relief"], lights=[("sconce", (0.1, 0.5), 2.0)], count=(0, 1),
       zone="mid", clue="names_in_the_kerb")
k.room("ziggurat_incense_cell", ["incense_cell"], ["side"],
       "A cell black to the roof with incense. It still smells of it, sweet and a little like rain.",
       size="small", wall=["jar_shelf", "fire_bowl"], count=(0, 3), loot="copal", clue="soot_shadow")
k.room("ziggurat_jade_store", ["jade_store"], ["reward"],
       "What was given to the sun and never burnt: jade in the shape of ears of maize, laid in rows, and gaps in the rows where somebody could not help himself.",
       size="small", wall=["chest", "ziggurat_offering_heap", "plinth"], count=(0, 3), zone="deep", loot="jade_maize", clue="gaps_in_the_rows")
k.room("ziggurat_regalia_room", ["regalia_room"], ["key", "room"],
       "Cloaks of green feathers on their stands, and a jaguar's hide with the hands left on. The keeper's keys hang from its belt.",
       size="small", wall=["armour_stand", "bench"], count=(0, 1), zone="mid", loot="key", clue="hide_with_hands")
k.room("ziggurat_shutter_winch", ["shutter_winch"], ["lever"],
       "A stone on a rope as thick as an arm, and grooves in the wall where the rope has run a thousand times: from here they opened the shaft.",
       size="small", wall=["counterweight", "lever"], count=(0, 1), clue="rope_grooves")
k.room("ziggurat_sun_shrine", ["sun_shrine"], ["boss"],
       "The shrine at the heart of the mount, four-square, with a gold disc let into the floor under the shaft. Beside it someone has slept, on the bare stone, for a very long time.",
       size="boss", wall=["ziggurat_stone_jaguar", "ziggurat_calendar_stone", "ziggurat_offering_heap", "fire_bowl"],
       floor=[("ziggurat_sun_disc", (0.5, 0.5))], lights=[("daylight", (0.5, 0.5), 4.4)], count=(1, 1), zone="deep", required=True,
       loot="sun_mask", clue="worn_sleeping_place")
k.room("ziggurat_first_shrine", ["first_shrine"], ["secret"],
       "They built each mount over the last one. Behind this wall is the first of them all: a hut's worth of red clay steps, no higher than your chest, with a child's hand pressed into the top.",
       size="narrow", wall=["chest", "shrine_niche"], count=(0, 1), loot="red_clay_figure", clue="pressed_hand")
k.room("ziggurat_flights", ["terrace_flight", "under_stair"], ["stair_up", "stair_down"],
       "A flight between one mount and the older one inside it. The steps change halfway down: smaller, steeper, and painted red.",
       wall=["ziggurat_serpent_rail"], lights=[("sconce", (0.1, 0.5), 2.0)], count=(0, 1), clue="red_steps")
k.room("ziggurat_star_shaft", ["star_shaft"], ["set_piece"],
       "A shaft goes up through every terrace to a square of sky no bigger than your hand. Four stone jaguars sit round the place where the light will fall, and wait for it.",
       size="hall", wall=["ziggurat_stone_jaguar", "ziggurat_stone_jaguar", "ziggurat_calendar_stone"],
       floor=[("ziggurat_sun_disc", (0.5, 0.5))], lights=[("daylight", (0.5, 0.5), 4.4)], count=(0, 1), zone="mid", clue="square_of_sky")

k.near(["day_keepers_cells", "calendar_hall"], ["offering_terrace", "incense_cell"], ["shutter_winch", "star_shaft"], ["jade_store", "sun_shrine"])
k.far(["sun_shrine", "upper_doorway"], ["first_shrine", "upper_doorway"])
k.reuse("beasts", {"day_keepers_cells": "dry_den", "jaguar_hall": "scratching_place"})
k.reuse("grave_robbers", {"offering_terrace": "sorting_floor"})
k.emit()
