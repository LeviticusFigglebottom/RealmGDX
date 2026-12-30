"""Authoring source of data/themes/fantasy/dungeons/blueprints/geode.json (run: python3 -I -B this.py > out).

A great geode: a hollow stone as big as a hill, dull outside and lit within, cracked open by the ground's own weight.
Prospectors came for the crystal and did not all leave; what walks here now is made of it.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("geode", "prospectors, to cut the crystal out of a hollow stone as big as a hill",
         {"constructs": ["geode_spray", "statue"], "beasts": ["bone_pile", "web_mass"], "grave_robbers": ["sack_pile", "crate"]},
         age_add="geode_shards", fragile=["geode_curtain"], burnable=["bedroll", "sack_pile", "timber_prop"], soakable=["sack_pile"],
         wild_origin="This is one hollow stone as big as a hill, shut for longer than there have been people, and then it cracked")
k.prop("geode_spray", [2.0, 1.2, 2.2], cover="high")
k.prop("geode_shards", [2.0, 1.2, 0.8], cover="low")
k.prop("geode_curtain", [3.0, 0.4, 2.6], blocks=False)
k.prop("geode_great_crystal", [3.0, 2.6, 5.0], cover="high", light=True)
k.prop("geode_cut_blocks", [2.0, 1.0, 1.0], cover="low")

k.room("geode_split_rind", ["split_rind"], ["entrance"],
       "The rind of the stone, split from top to bottom: grey rock to the hand, and far in along the crack a light that is not day.",
       wall=["rubble", "geode_shards"], lights=[("daylight_mouth", (0.5, 1.0), 3.5)], count=(1, 1), zone="entry", required=True,
       clue="chisel_marks")
k.room("geode_rift", ["geode_rift"], ["hall"],
       "The rift where the stone parted: two walls of crystal that would fit each other to the hair, and the dark between them.",
       size="hall", wall=["geode_spray", "geode_spray"], lights=[("crystal", (0.1, 0.5), 1.8)], count=(0, 1), zone="mid",
       clue="matching_faces")
k.room("geode_gallery", ["crystal_gallery"], ["room"],
       "A gallery floored with broken points, every wall a thousand small faces, and your own face in each of them.",
       wall=["geode_spray", "geode_shards", "geode_curtain"], lights=[("crystal", (0.1, 0.5), 1.4)], count=(1, 3), required=True,
       clue="faces_in_the_wall")
k.room("geode_singing_chamber", ["singing_chamber"], ["room", "junction"],
       "A round chamber that answers: say a word and the walls hold it, and give it back a little lower.",
       wall=["geode_spray", "geode_curtain"], lights=[("crystal", (0.5, 0.1), 1.6)], count=(0, 2), clue="held_note")
k.room("geode_drift", ["prospectors_drift"], ["room"],
       "Here men cut. Square blocks stand stacked by the wall and tallied in chalk; the last count breaks off.",
       wall=["geode_cut_blocks", "timber_prop", "crate", "tool_rack"], lights=[("lantern", (0.1, 0.5), 1.8)], count=(0, 2),
       clue="broken_tally")
k.room("geode_mirror_pool", ["mirror_pool"], ["room"],
       "Still water with crystal under it as over it. It is hard to say which way up the room is.",
       wall=["geode_spray"], floor=[("pool", (0.5, 0.4))], count=(0, 1), clue="light_under_water")
k.room("geode_pocket", ["druse_pocket"], ["side"],
       "A pocket no bigger than a room in an inn, lined with points as fine as frost.",
       size="small", wall=["geode_curtain", "geode_shards"], count=(0, 3), loot="crystal", clue="fine_points")
k.room("geode_vug", ["gem_vug"], ["reward"],
       "A hollow within the hollow, where the stone kept its best: a few great clear points, and a prospector's chest set down before them.",
       size="small", wall=["chest", "geode_spray", "geode_cut_blocks"], count=(0, 3), zone="deep", loot="clear_point", clue="set_down_chest")
k.room("geode_camp", ["prospectors_camp"], ["key", "room"],
       "The prospectors' camp: bedrolls for six, a pot, five cups set out. The foreman's keys hang on the prop.",
       size="small", wall=["bedroll", "table", "sack_pile"], count=(0, 1), zone="mid", loot="key", clue="five_cups")
k.room("geode_tuning_crystal", ["tuning_crystal"], ["lever"],
       "One long crystal in a cradle of iron, with a mallet beside it: struck, it hums, and somewhere stone moves.",
       size="small", wall=["geode_spray", "lever"], count=(0, 1), clue="mallet")
k.room("geode_heart", ["hollow_heart"], ["boss"],
       "The hollow at the heart of the stone. The light has no lamp; it stands in the walls, and when something moves in here every face moves.",
       size="boss", wall=["geode_spray", "geode_spray", "geode_great_crystal", "geode_shards"], lights=[("crystal", (0.5, 0.1), 2.4)],
       count=(1, 1), zone="deep", required=True, loot="heart_crystal", clue="moving_faces")
k.room("geode_black_vug", ["black_vug"], ["secret"],
       "A vug where the crystal grew black. It takes the light of your torch and does not give it back.",
       size="narrow", wall=["geode_spray", "chest"], count=(0, 1), loot="black_point", clue="drinking_dark")
k.room("geode_slopes", ["shard_slope", "deep_seam"], ["stair_up", "stair_down"],
       "A slope of fallen shards between one hollow and the next, with footholds knocked in it for men who carried loads.",
       wall=["geode_shards"], count=(0, 1), clue="footholds")
k.room("geode_standing_crystal", ["standing_crystal"], ["set_piece"],
       "One crystal, as tall as a tower's stair, grown from floor to roof; a man stands in it, whole, his lamp still in his hand.",
       size="hall", wall=["geode_great_crystal", "geode_spray", "geode_cut_blocks"], count=(0, 1), zone="mid", clue="man_in_crystal")

k.near(["prospectors_camp", "prospectors_drift"], ["tuning_crystal", "singing_chamber"], ["druse_pocket", "crystal_gallery"])
k.far(["hollow_heart", "split_rind"], ["black_vug", "split_rind"])
k.reuse("beasts", {"crystal_gallery": "web_gallery", "prospectors_camp": "picked_camp"})
k.reuse("grave_robbers", {"prospectors_drift": "robbers_store"})
k.emit()
