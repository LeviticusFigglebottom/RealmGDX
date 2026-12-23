"""Authoring source of data/themes/fantasy/dungeons/blueprints/vault_library.json (run: python3 -I -B this.py > out).

A vault library was built by a learned order to keep its books under the ground, away from fire and kings: stacks on
a grid of aisles, reading rooms, a bindery, a map room, the forbidden stacks at the bottom behind wards. The order
sealed it from the inside when it fell. The wards still keep it; they do not tell readers from thieves.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("vault_library", "a learned order's books, kept under the ground away from fire and kings, the dangerous ones at the bottom behind wards",
         {"wardens": ["glyph_ward", "lib_chained_book"], "constructs": ["construct_frame", "crystal_cluster"], "cult": ["candles", "idol"],
          "grave_robbers": ["sack_pile", "loot_pile"]},
         age_add="lib_fallen_stack", fragile=["candles", "lib_reading_lamp"], burnable=["bookcase", "scroll_rack", "lib_chained_book", "lectern"],
         soakable=["scroll_rack"])
k.prop("lib_chained_book", [1.0, 0.6, 1.3], cover="low")
k.prop("lib_fallen_stack", [2.0, 1.2, 0.8], cover="low")
k.prop("lib_reading_lamp", [0.4, 0.4, 1.4], light=True)
k.prop("lib_globe", [1.0, 1.0, 1.5], cover="low")
k.prop("lib_book_press", [1.4, 1.0, 1.8], cover="high")

k.room("lib_readers_gate", ["readers_gate"], ["entrance"],
       "The readers' gate: a porter's desk, a bell, the rules of the library carved over the door, the first of them about fire.",
       wall=["desk", "bookcase", "lib_reading_lamp"], lights=[("lamp", (0.1, 0.1), 1.4)], count=(1, 1), zone="entry", required=True,
       clue="library_rules")
k.room("lib_stack_crossing", ["stack_crossing"], ["junction"],
       "A crossing of the stacks, a catalogue post at its middle, aisles of shelves running off into the dark.",
       wall=["bookcase", "bookcase"], count=(0, 6), clue="aisle_letters")
k.room("lib_reading_room", ["reading_room"], ["room"],
       "A reading room: long tables, lamps with green shades, a book left open at the page someone was reading when they sealed the door.",
       wall=["bookcase", "bookcase", "lib_reading_lamp", "chair"], lights=[("lamp", (0.1, 0.5), 1.2)], count=(1, 3), required=True,
       clue="open_page")
k.room("lib_map_room", ["map_room"], ["room"],
       "The map room: a globe, chests of charts, the country drawn as it was before the roads.",
       wall=["lib_globe", "map_table", "shelf"], count=(0, 1), zone="mid", clue="old_map")
k.room("lib_bindery", ["bindery"], ["room", "side"],
       "The bindery: presses, glue pots gone hard, leather, thread, a book half sewn.",
       wall=["lib_book_press", "workbench", "shelf"], count=(0, 1), clue="half_sewn_book")
k.room("lib_chained_library", ["chained_library"], ["room", "set_piece"],
       "The chained library: the precious books chained to their lecterns, so readers could read and not take.",
       wall=["lib_chained_book", "lib_chained_book", "lib_chained_book", "lectern"], count=(0, 2), zone="mid", clue="chain_keys")
k.room("lib_catalogue_hall", ["catalogue_hall"], ["room"],
       "The catalogue hall: drawers to the ceiling, every book the order owned written on a card, some cards struck through.",
       wall=["shelf", "shelf", "desk"], count=(0, 1), zone="entry", clue="struck_cards")
k.room("lib_carrel", ["carrel"], ["side"],
       "A carrel for one reader: a desk, a lamp, a scholar's notes on what is kept below.",
       size="small", wall=["desk", "chair", "lib_reading_lamp"], count=(0, 3), loot="scholars_notes", clue="scholars_notes")
k.room("lib_rare_book_press", ["rare_book_press"], ["reward"],
       "The rare-book press: the order's treasures in a locked press, each in its own box.",
       size="small", wall=["lib_book_press", "chest"], count=(0, 2), zone="deep", loot="rare_book", clue="press_list")
k.room("lib_archivists_office", ["archivists_office"], ["key"],
       "The archivist's office: a desk heaped with requests nobody answered, the key to the lower stacks in a drawer.",
       size="small", wall=["desk", "shelf", "chair"], count=(0, 1), zone="mid", loot="key", clue="request_slips")
k.room("lib_index_wheel", ["index_wheel"], ["lever"],
       "The index wheel: turn it to a book's mark and the stack that holds it rolls aside.",
       size="small", wall=["valve_wheel", "bookcase"], count=(0, 1), clue="index_marks")
k.room("lib_forbidden_stacks", ["forbidden_stacks"], ["boss"],
       "The forbidden stacks: behind the last ward, the books the order was afraid of, and the warden that was made to keep them.",
       size="boss", wall=["bookcase", "bookcase", "glyph_ward", "lib_chained_book", "lib_chained_book"],
       lights=[("crystal", (0.5, 0.05), 1.6)], count=(1, 1), zone="deep", required=True, loot="forbidden_book", clue="ward_glyphs")
k.room("lib_censored_shelf", ["censored_shelf"], ["secret"],
       "A shelf behind a shelf: the books a later archivist could not bear to burn.",
       size="narrow", wall=["bookcase", "chest"], count=(0, 1), loot="censored_book", clue="mismatched_shelf")
k.room("lib_stairs", ["librarians_stair", "lower_stacks"], ["stair_up", "stair_down"],
       "A stair between the levels of the stacks, a book lift beside it on its rope.",
       wall=["bookcase", "winch"], count=(0, 1), clue="book_lift")
k.room("lib_reading_dome", ["reading_dome"], ["set_piece"],
       "The reading dome: a round hall under a painted sky of stars, desks in rings round an orrery that still turns.",
       size="hall", wall=["bookcase", "bookcase", "lib_reading_lamp"], floor=[("ritual_circle", (0.5, 0.5))], count=(0, 1), zone="mid",
       clue="painted_stars")

k.near(["archivists_office", "catalogue_hall"], ["carrel", "reading_room"], ["rare_book_press", "forbidden_stacks"], ["index_wheel", "stack_crossing"])
k.far(["forbidden_stacks", "readers_gate"], ["censored_shelf", "readers_gate"])
k.reuse("cult", {"reading_dome": "rite_hall", "chained_library": "forbidden_reading"})
k.reuse("grave_robbers", {"rare_book_press": "plunder_store"})
k.emit()
