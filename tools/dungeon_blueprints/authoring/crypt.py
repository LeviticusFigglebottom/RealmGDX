"""Authoring source of data/themes/fantasy/dungeons/blueprints/crypt.json (run: python3 -I -B this.py > out).

A crypt and mausoleum was built by a great house to keep its dead together: a small temple over the stair, a
processional way down, a vault for each branch of the family, a chapel to mourn in, the founder at the far end with
his sword on his breast. Grave robbers came for the grave goods; the house's dead did not like it.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _db_kit import Kind  # noqa: E402

k = Kind("crypt", "a great house's own dead, kept together under one roof generation after generation, the founder last and greatest",
         {"house_dead": ["crypt_mourning_statue"], "restless_dead": ["bone_pile"], "grave_robbers": ["loot_pile", "sack_pile"],
          "cult": ["candles"]},
         age_add="rubble", fragile=["candles", "tapestry"], burnable=["tapestry", "banner", "pew"], soakable=["candles"])
k.prop("crypt_effigy_tomb", [1.2, 2.4, 1.1], cover="low", climb=True)
k.prop("crypt_loculi_wall", [3.0, 0.5, 2.6])
k.prop("crypt_bronze_gate", [3.0, 0.3, 3.0])
k.prop("crypt_mourning_statue", [1.0, 1.0, 2.4], cover="high")
k.prop("crypt_funeral_urn", [0.6, 0.6, 1.0], cover="low")

k.room("crypt_mausoleum_door", ["mausoleum_door"], ["entrance"],
       "The temple over the stair: bronze doors, the house's arms in the floor, mourners carved in the walls, the cold coming up the steps.",
       wall=["crypt_loculi_wall", "carved_relief", "crypt_funeral_urn", "crypt_funeral_urn"],
       lights=[("candles", (0.1, 0.1), 0.6)], count=(1, 1), zone="entry", required=True, clue="arms_in_floor")
k.room("crypt_processional_way", ["processional_way"], ["hall"],
       "The processional way: a long hall the coffins were carried down, statues of the house on plinths to either hand.",
       size="hall", wall=["crypt_mourning_statue", "crypt_mourning_statue", "crypt_funeral_urn", "banner"],
       lights=[("candles", (0.05, 0.5), 1.0)], zone="entry", clue="statue_names")
k.room("crypt_house_vault", ["house_vault"], ["room"],
       "A branch of the family in its vault: effigies on their tombs, each with its hands folded and its name worn smooth.",
       wall=["crypt_loculi_wall", "crypt_loculi_wall", "crypt_funeral_urn"], floor=[("bones_named", (0.2, 0.2))],
       centre=(), lights=[("candles", (0.5, 0.05), 1.0)], count=(1, 4), required=True, clue="family_tree",
       variant=("opened", {"add": ["loot_pile", "rubble"]}))
k.room("crypt_loculi_gallery", ["loculi_gallery"], ["room"],
       "A gallery walled with loculi, shelf on shelf of the lesser dead behind carved slabs, some of the slabs broken from inside.",
       wall=["crypt_loculi_wall", "crypt_loculi_wall", "crypt_loculi_wall", "bone_pile"], count=(0, 3), clue="broken_slab")
k.room("crypt_mourning_chapel", ["mourning_chapel"], ["room", "set_piece"],
       "The chapel where the house came to mourn: pews before a small altar, a window of coloured glass painted on the wall where no light comes.",
       wall=["pew", "pew", "altar", "candles"], floor=[("ritual_circle", (0.5, 0.5))],
       lights=[("candles", (0.5, 0.05), 1.2)], count=(0, 1), zone="mid", clue="prayer_book")
k.room("crypt_embalmers_room", ["embalmers_room"], ["room", "side"],
       "Where the dead were washed and wrapped: stone slabs, jars of salt and spice, the smell still in the walls.",
       wall=["embalming_slab", "jar_shelf", "basin"], count=(0, 1), zone="entry", clue="embalmers_ledger")
k.room("crypt_effigy_hall", ["effigy_hall"], ["room"],
       "A hall of effigies: the great of the house carved life-size on their tombs, in their armour, with their dogs at their feet.",
       wall=["crypt_effigy_tomb", "crypt_effigy_tomb", "crypt_mourning_statue"], count=(0, 2), zone="mid", clue="effigy_heraldry")
k.room("crypt_child_vault", ["child_vault"], ["side"],
       "A small vault for the children of the house, lined with little tombs and toys left by mothers.",
       size="small", wall=["crypt_funeral_urn", "shrine_niche", "candles", "chest"], count=(0, 2), loot="toy", clue="lullaby")
k.room("crypt_grave_goods_vault", ["grave_goods_vault"], ["reward"],
       "The grave goods of the house, packed to the roof: chests, weapons, plate, the things they could not take and would not leave.",
       size="small", wall=["chest", "weapon_rack", "strongbox"], count=(0, 3), zone="deep", loot="grave_goods",
       clue="inventory")
k.room("crypt_sextons_lodge", ["sextons_lodge"], ["key"],
       "The sexton's lodge: a cot, a lamp, a board of keys with one hook empty and one key still on it.",
       size="small", wall=["cot", "tool_rack", "table", "chair"], count=(0, 1), zone="entry", loot="key", clue="key_board")
k.room("crypt_bronze_gate_winch", ["bronze_gate_winch"], ["lever"],
       "The winch room of the bronze gates: a drum and chain behind a grille, the gates far off down the dark answering it.",
       size="small", wall=["winch", "chains", "crypt_bronze_gate"], count=(0, 1), clue="winch_mark")
k.room("crypt_founders_tomb", ["founders_tomb"], ["boss"],
       "The founder's tomb: a domed hall, his effigy in gilt on a high tomb in the middle of the floor, the house's banners rotting round him.",
       size="boss", wall=["crypt_mourning_statue", "crypt_mourning_statue", "banner", "banner", "crypt_funeral_urn"],
       floor=[("dais", (0.5, 0.15))], lights=[("candles", (0.5, 0.05), 1.4)], count=(1, 1), zone="deep", required=True,
       loot="founders_sword", clue="founders_epitaph")
k.room("crypt_sealed_heir_vault", ["sealed_heir_vault"], ["secret"],
       "A vault bricked up and left off the family tree: an heir someone wanted forgotten, and what was buried with her.",
       size="small", wall=["crypt_effigy_tomb", "chest", "candles"], count=(0, 1), zone="deep", loot="heir_ring", clue="bricked_name")
k.room("crypt_vault_stair", ["upper_vault_stair", "lower_vault_stair"], ["stair_up", "stair_down"],
       "A stair between the vault levels, its walls lined with the oldest loculi of all.",
       wall=["crypt_loculi_wall", "crypt_funeral_urn"], count=(0, 1), clue="stair_inscription")
k.room("crypt_ancestor_court", ["ancestor_court"], ["set_piece"],
       "A sunken court of ancestors: a ring of statues of the house round a dry fountain, all of them looking at the door you came in by.",
       size="hall", wall=["crypt_mourning_statue", "crypt_mourning_statue", "crypt_mourning_statue", "crypt_mourning_statue"],
       floor=[("pool", (0.5, 0.5))], count=(0, 1), zone="mid", clue="statue_gaze")

k.near(["embalmers_room", "mausoleum_door"], ["grave_goods_vault", "founders_tomb"], ["child_vault", "house_vault"],
       ["sextons_lodge", "mausoleum_door"], ["mourning_chapel", "processional_way"])
k.far(["founders_tomb", "mausoleum_door"], ["sealed_heir_vault", "mausoleum_door"])
k.reuse("grave_robbers", {"grave_goods_vault": "plunder_store", "mourning_chapel": "robbers_camp"})
k.reuse("cult", {"mourning_chapel": "rite_hall", "embalmers_room": "rite_preparation"})
k.emit()
