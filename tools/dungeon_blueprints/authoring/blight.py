"""Authoring source of data/themes/fantasy/dungeons/blueprints/blight.json (run: python3 -I -B this.py > out).

Where a blight sits: a hollow under dead ground with the thing in it that the sickness grows from. Its roots have burst
through whatever was here (a cottage, a well, a ward somebody made). People came down to end it, and left what they brought.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("blight", "nobody's use",
         {"vermin": ["blight_husk", "bone_pile"], "restless_dead": ["blight_husk", "bone_pile"], "cult": ["idol", "blight_boil"]},
         age_add="blight_root_burst", fragile=["blight_ward_posts"], burnable=["cot", "sack_pile", "blight_husk"], soakable=["sack_pile"],
         wild_origin="Something was put into the ground here, or fell into it, and grew. The fields above died first, then the well, then the people who stayed")
k.prop("blight_root_burst", [1.8, 1.0, 1.4], cover="low")
k.prop("blight_boil", [1.2, 1.0, 1.4], cover="low", light=True)
k.prop("blight_husk", [1.4, 0.8, 1.0], cover="low")
k.prop("blight_ward_posts", [2.0, 0.4, 2.0], blocks=False)
k.prop("blight_dead_tree", [2.0, 2.0, 4.0], cover="high")
k.prop("blight_heart_knot", [4.0, 3.0, 5.0], cover="high", light=True)
k.prop("blight_house_corner", [3.0, 2.0, 2.6], cover="high")

k.room("blight_mouth", ["sunken_mouth"], ["entrance"],
       "The ground has fallen in and roots hold the edge of it. The air that comes up is warm and smells of apples gone over.",
       wall=["blight_root_burst", "blight_dead_tree"], lights=[("daylight_mouth", (0.5, 1.0), 3.5)], count=(1, 1), zone="entry", required=True,
       clue="warm_air")
k.room("blight_sick_garden", ["sick_garden"], ["room"],
       "A garden, of a sort: pale things in rows, as if whatever grows them remembers fields.",
       wall=["blight_root_burst", "blight_boil", "blight_husk"], lights=[("fungus", (0.1, 0.5), 0.8)], count=(1, 3), required=True, clue="rows")
k.room("blight_black_pool", ["black_pool"], ["room"],
       "Black water that does not wet the stone. Something at the bottom is still giving off light.",
       wall=["blight_boil"], floor=[("pool", (0.5, 0.4))], count=(0, 2), clue="dry_stone")
k.room("blight_burst_hall", ["burst_root_hall"], ["room", "hall", "junction"],
       "A root as thick as an ox has come through one wall and out by the other, and it is warm to the hand.",
       wall=["blight_root_burst", "blight_root_burst", "blight_boil"], count=(0, 3), clue="warm_root")
k.room("blight_husk_row", ["husk_row"], ["room"],
       "Husks by the wall, side by side, the shape of what was in them quite clear: a hound, a sheep, a boy.",
       wall=["blight_husk", "blight_husk", "bone_pile"], count=(0, 2), clue="open_husks")
k.room("blight_nook", ["boil_nook"], ["side"],
       "The root ends here, and swells. It has a pulse; you could count your own by it.",
       size="small", wall=["blight_boil", "blight_root_burst"], count=(0, 3), loot="blight_sap", clue="pulse")
k.room("blight_plague_cart", ["plague_cart"], ["reward"],
       "The cart the healers brought down in pieces and put together here: jars, clean linen, a chest with the parish's money in it.",
       size="small", wall=["cart", "chest", "sack_pile"], count=(0, 3), zone="deep", loot="parish_chest", clue="clean_linen")
k.room("blight_healers_post", ["healers_post"], ["key", "room"],
       "The healers' post: cots, a desk, a list of names with a stroke through each, and the key to what they had locked.",
       size="small", wall=["cot", "desk"], count=(0, 1), zone="mid", loot="key", clue="struck_names")
k.room("blight_root_knot", ["root_knot"], ["lever"],
       "A knot where the roots cross, an axe still standing in it. Cut through, it will draw back all along its length.",
       size="small", wall=["blight_root_burst", "lever"], count=(0, 1), clue="axe_in_root")
k.room("blight_heart_chamber", ["heart_chamber"], ["boss"],
       "The heart of it: a knot as big as a house, split, with its light in the splits. The roots draw tight when you come in.",
       size="boss", wall=["blight_heart_knot", "blight_root_burst", "blight_boil", "blight_husk"], lights=[("fungus", (0.5, 0.1), 2.4)],
       count=(1, 1), zone="deep", required=True, loot="heartwood", clue="roots_draw_tight")
k.room("blight_clean_spring", ["clean_spring"], ["secret"],
       "A spring in a ring of ward posts, clear, with cress in it. Whoever set the posts knew what they were about; nothing has crossed them.",
       size="narrow", wall=["blight_ward_posts", "chest"], count=(0, 1), loot="ward_token", clue="green_cress")
k.room("blight_root_stairs", ["root_way", "sunk_way"], ["stair_up", "stair_down"],
       "The roots go down here in loops, and make a stair that nobody meant.",
       wall=["blight_root_burst"], count=(0, 1), clue="root_loops")
k.room("blight_buried_house", ["buried_house"], ["set_piece"],
       "A cottage, whole, thirty feet under its own field: the table laid, the door shut, and roots in at every window.",
       size="hall", wall=["blight_house_corner", "table", "blight_root_burst"], count=(0, 1), zone="mid", clue="laid_table")

k.near(["healers_post", "plague_cart"], ["root_knot", "burst_root_hall"], ["boil_nook", "sick_garden"])
k.far(["heart_chamber", "sunken_mouth"], ["clean_spring", "sunken_mouth"])
k.reuse("cult", {"sick_garden": "tended_garden", "healers_post": "robing_room"})
k.reuse("vermin", {"healers_post": "nest_of_linen"})
k.emit()
