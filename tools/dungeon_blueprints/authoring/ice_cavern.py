"""Authoring source of data/themes/fantasy/dungeons/blueprints/ice_cavern.json (run: python3 -I -B this.py > out).

An ice cavern was formed by meltwater running under a glacier: blue halls that groan as the ice moves, a frozen lake
at the bottom, crevasses between. Whatever falls in is kept: an expedition's camp, a ship, older things.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("ice_cavern", "whatever falls in",
         {"frost_folk": ["ice_column", "ice_frozen_figure"], "beasts": ["bone_pile", "web_mass"], "restless_dead": ["ice_frozen_figure", "bone_pile"]},
         age_add="ice_rubble", fragile=["ice_icicle_curtain"], burnable=["bedroll", "sack_pile"], soakable=["sack_pile"],
         wild_origin="Meltwater under a glacier cut these blue halls in a thousand winters; they groan as the ice moves, and keep what falls in")
k.prop("ice_icicle_curtain", [3.0, 0.4, 2.6], blocks=False)
k.prop("ice_rubble", [2.0, 1.4, 1.0], cover="low")
k.prop("ice_frozen_figure", [1.0, 1.0, 2.0], cover="high")
k.prop("ice_frozen_lake", [6.0, 6.0, 0.0], blocks=False)
k.prop("ice_ship_hull", [5.0, 3.0, 3.0], cover="high", climb=True)

k.room("ice_glacier_snout", ["glacier_snout"], ["entrance"],
       "The snout of the glacier: a blue arch, meltwater running out under it, the cold like a hand on the face.",
       wall=["ice_column", "ice_rubble"], lights=[("daylight_mouth", (0.5, 1.0), 3.5)], count=(1, 1), zone="entry", required=True,
       clue="meltwater_tracks")
k.room("ice_frozen_lake", ["frozen_lake"], ["hall"],
       "The frozen lake: a floor of black ice you can see down into, something large and still a long way under.",
       size="hall", wall=["ice_column", "ice_column"], floor=[("ice_frozen_lake", (0.5, 0.5))], count=(0, 1), zone="mid",
       clue="shape_under_ice")
k.room("ice_blue_ice_hall", ["blue_ice_hall"], ["room"],
       "A hall of blue ice, light from nowhere, the walls clear enough to see stones frozen in them a man's length deep.",
       wall=["ice_column", "ice_column", "ice_icicle_curtain"], lights=[("crystal", (0.1, 0.5), 1.2)], count=(1, 3), required=True,
       clue="stones_in_ice")
k.room("ice_icicle_gallery", ["icicle_gallery"], ["room"],
       "A gallery hung with icicles as long as spears; a shout brings them down.",
       wall=["ice_icicle_curtain", "ice_icicle_curtain", "ice_rubble"], count=(0, 2), clue="broken_icicles")
k.room("ice_frozen_fall", ["frozen_fall"], ["room", "set_piece"],
       "A waterfall frozen in mid-fall, a ladder of ice up the side of it.",
       wall=["ice_column", "ice_column", "ice_column"], count=(0, 1), clue="frozen_spray")
k.room("ice_crevasse_cave", ["crevasse_cave"], ["room"],
       "A cave split by a crevasse, a snow bridge over it that has held so far.",
       wall=["ice_rubble", "ice_column"], floor=[("bridge_deck", (0.5, 0.5))], count=(0, 2), clue="snow_bridge")
k.room("ice_meltwater_pool", ["meltwater_pool"], ["room"],
       "A pool of meltwater so cold it smokes, clear to the bottom, coins on the bottom.",
       wall=["ice_column"], floor=[("pool", (0.5, 0.4))], count=(0, 1), clue="coins_in_pool")
k.room("ice_frost_pocket", ["frost_pocket"], ["side"],
       "A pocket in the ice where the frost grows in feathers on every surface.",
       size="small", wall=["ice_column", "ice_rubble"], count=(0, 2), loot="frost_flower", clue="frost_feathers")
k.room("ice_frozen_cache", ["frozen_cache"], ["reward"],
       "A cache frozen into the wall: a sledge, a chest, a bundle of furs, to be cut out with patience.",
       size="small", wall=["chest", "sack_pile", "ice_rubble"], count=(0, 3), zone="deep", loot="frozen_sledge", clue="sledge_runner")
k.room("ice_expedition_camp", ["expedition_camp"], ["key", "room"],
       "The expedition's last camp: a tent frozen stiff, a stove, a journal, the key to their sealed chest round the leader's neck.",
       size="small", wall=["bedroll", "table", "sack_pile"], count=(0, 1), zone="mid", loot="key", clue="expedition_journal")
k.room("ice_dam", ["ice_dam"], ["lever"],
       "A dam of ice holding back a pool; one wedge under it and a pick will let it go.",
       size="small", wall=["ice_column", "lever"], count=(0, 1), clue="wedge_crack")
k.room("ice_glacier_heart", ["glacier_heart"], ["boss"],
       "The heart of the glacier: a cathedral of blue ice round a pillar of old dark ice, and what sleeps against it.",
       size="boss", wall=["ice_column", "ice_column", "ice_frozen_figure", "ice_rubble"], lights=[("crystal", (0.5, 0.1), 2.0)],
       count=(1, 1), zone="deep", required=True, loot="ice_heart", clue="old_dark_ice")
k.room("ice_tomb", ["ice_tomb"], ["secret"],
       "A tomb in the ice: a warrior of some people nobody knows, frozen standing, sword in hand.",
       size="narrow", wall=["ice_frozen_figure", "chest"], count=(0, 1), loot="frozen_sword", clue="figure_in_ice")
k.room("ice_ramps", ["ice_ramp", "crevasse_drop"], ["stair_up", "stair_down"],
       "A ramp of ice between the cavern's levels, cut with steps by someone with an axe and patience.",
       wall=["ice_column"], count=(0, 1), clue="axe_steps")
k.room("ice_bound_ship", ["ice_bound_ship"], ["set_piece"],
       "A ship in the ice, masts and all, nowhere near the sea: the glacier carried it here from a coast it has long since left.",
       size="hall", wall=["ice_ship_hull", "ice_rubble", "barrel"], count=(0, 1), zone="mid", clue="ships_name")

k.near(["expedition_camp", "frozen_cache"], ["ice_dam", "meltwater_pool"], ["frost_pocket", "blue_ice_hall"])
k.far(["glacier_heart", "glacier_snout"], ["ice_tomb", "glacier_snout"])
k.reuse("beasts", {"blue_ice_hall": "frozen_den", "expedition_camp": "picked_camp"})
k.emit()
