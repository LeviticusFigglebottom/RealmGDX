# Result 1223_020935_worldgen: the ways rule on one commit (05:53 UTC, by GT3; 24 runs of 24 done, FINAL, all green)
- branch: claude/prod-worldgen2 @ 05c7bd30; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside; SCRIPT ERROR 0

**Set 2 is green (it was red on f0249184 at a village gate), so the others follow.**

## test_ways_ridden
| set | verdict | seconds | lines with 9 leading blanks |
|---|---|---|---|
| 0 | PASS | 470 | 0 |
| 1 | PASS | 342 | 0 |
| 2 | PASS | 298 | 0 |
| 3 | PASS | 334 | 0 |
| 4 | PASS | 349 | 0 |
| 5 | PASS | 317 | 0 |
| 6 | PASS | 230 | 0 |

set=0:
```
ok   a gate stood clear for the planted beams (8 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 0: 0 places in all
SUMMARY PASS
```

set=1:
```
ok   a gate stood clear for the planted beams (9 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 1: 0 places in all
SUMMARY PASS
```

set=2:
```
ok   a gate stood clear for the planted beams (11 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 2: 0 places in all
SUMMARY PASS
```

set=3:
```
ok   a gate stood clear for the planted beams (7 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 3: 0 places in all
SUMMARY PASS
```

set=4:
```
ok   a gate stood clear for the planted beams (7 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 4: 0 places in all
SUMMARY PASS
```

set=5:
```
ok   a gate stood clear for the planted beams (5 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 5: 0 places in all
SUMMARY PASS
```

set=6:
```
ok   a gate stood clear for the planted beams (0 gates gone through)
ok   gate: 0 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 6: 0 places in all
SUMMARY PASS
```

## The suites
| suite | verdict | seconds |
|---|---|---|
| test_region_lay | PASS | 63 |
| test_roadside | PASS | 97 |
| test_region_sites | PASS | 165 |
| test_region_entrances | PASS | 345 |
| test_settlement_people | PASS | 38 |
| test_settlement_dress | PASS | 56 |
| test_settlement_build | PASS | 173 |
| test_settlement_looks | PASS | 38 |
| test_region_sweep | PASS | 335 |
| test_settlement_planner | PASS | 56 |
| test_town_variants | PASS | 12 |
| test_settlement_placement | PASS | 85 |
| test_settlement_services | PASS | 83 |
| test_settlement_doors | PASS | 363 |
| world_hashes+country | PASS | 188 |
| test_biome_flora | PASS | 257 |
| data_tools | PASS | 464 |

world_hashes only=country:
```

HASH people day 0 6828d822553a
HASH people day 1 4782e160e924
HASH people day 2 a86a78a9a3ad
HASH people day 3 1a7b4656a8eb
HASH people day 4 13b8fd7a351d
HASH people day 5 db58e86554b2
HASH people day 6 2d9725d2283f
HASH setpiece watchtower round_keep e7cdf5be6e7abd2b d6473d67c6b6e547
HASH setpiece watchtower square_yard d5d3f532d9b86f82 43be3f1e2fb0bff3
HASH setpiece watchtower motte_timber 42dbdbc282589a6f 7ded25fb457fe88e
HASH setpiece watchtower signal_spire ee92bca4de63b1d7 fa0379b2b2ea80c9
HASH setpiece roadside_shrine canopy d701d95b3aab2db1 e0ba2d38be6c7bc5
HASH setpiece roadside_shrine niche_wall b491275885b05ca3 af00bb310203321c
HASH setpiece roadside_shrine cairn_post e612a7b3c25cff8e 2bc31005bbd3d773
HASH setpiece roadside_shrine spring_basin e5224e8b1b5bc76a 3d63b1d63b1a6e8e
HASH setpiece standing_stones ring 64cc84c8e8bc704f e2543f30cd554f82
HASH setpiece standing_stones avenue 3f9353d3ea65eb0a 61f2a1e99ab8195c
HASH setpiece standing_stones dolmen_mound b9793bc2ead4f030 4f7a5510e0b0cf8e
HASH setpiece standing_stones henge 9ec5bb3e41e7c443 4496f970fa8638fb
HASH setpiece battlefield grave_rows 8df937a26aafa58c 83b92ce6b847ec17
HASH setpiece battlefield mass_barrow df4898b0989b5b52 bf065e691c9bb697
HASH setpiece battlefield scattered_fallen 1fd1afdef1d0c7f4 7a4a07d07fa73ac9
HASH setpiece battlefield siege_line 87355a3c25946079 127a2fffb8988472
HASH setpiece outlying_farm longhouse_yard 567a8375af159217 c9bdfc51f6f14ea4
HASH setpiece outlying_farm courtyard 8b569c7c012d2eb7 6bb34c31796abd80
HASH setpiece outlying_farm croft_fields e1dee6207fa59dab 7810e1b295c58728
HASH setpiece woodcutter_camp logging 8a8cf48e757a8964 8c0d3132f9f9bd53
HASH setpiece woodcutter_camp charcoal b3b06a2c61044e12 5973608d75a38481
HASH setpiece woodcutter_camp sawpit e283a357a4fd30b1 8769f9500bcc26ae
HASH setpiece hunting_lodge lodge_kennel c1c1808e8db62db6 7c7af1f0f40af3dc
HASH setpiece hunting_lodge longlodge 3e7b4822fdb66223 8a9a24692e6d2803
HASH setpiece hunting_lodge high_seat 458e780b5d554591 f296ee7a8a864f03
HASH setpiece bandit_camp palisade_camp 2220311e7906b0bd 332ac85b0361e27d
HASH setpiece bandit_camp ruin_squat 81a29cf4e75489d1 f6e0cc11bb95fba4
HASH setpiece bandit_camp rock_hollow 529e3085ceb65f20 d0151986b53ba673
HASH setpiece mine_entrance adit_portal d86308e3d245b835 332da02e9d4ca440
HASH setpiece mine_entrance headframe e13bef7059419fa3 9936c618b84d94d8
HASH setpiece mine_entrance cut_face c580c6b1b20a2b57 a876d31b47491a08
HASH setpiece hermit_hut turf_hut 3c1af5185859eea6 fc5797c007a216f5
HASH setpiece hermit_hut rock_shelter c5942fde07cd20df f57ae8466adcec50
HASH setpiece hermit_hut stilt_hut 53e918508ee9fa2f d84f3fec6c38a878
HASH setpiece wizards_ruin spire 3d66f6b2210e88f0 c74cf0c3ed4e5196
HASH setpiece wizards_ruin observatory 89322f8b926f46e5 d97690f890827511
HASH setpiece wizards_ruin sunken_study 5dc2d7cba0972490 ce162b17de0e0b2d
HASH setpiece shipwreck heeled_hull 501b70da5ec0bd9b 9a82f68658c50acb
HASH setpiece shipwreck broken_back a18e4ce675162db4 5789f3d6bd962a99
HASH setpiece shipwreck beached_boat 40bc08d9f5abe48a e463f51b7eb4ee1b
HASH setpiece monster_nest twig_nest 7c8c3b1b3409cdcd 2bdace6aa2db77f0
HASH setpiece monster_nest burrow c9a85ae42dc497be 3fc7d30bb5a5b580
HASH setpiece monster_nest spire_hive 0a337855895f4136 be6c8be22d70350b
HASH setpiece old_bridge stone_arches caa24b26f0032fe4 15ed69caeef9ae26
HASH setpiece old_bridge timber_trestle 4c80a4f3b299ebbd 725d523b6fc4553d
HASH setpiece old_bridge clapper 9d5e491c4e4a049d c2a4dae07baa3590
HASH setpiece border_post toll_gate d91a83cae98dcea3 b949bb36fed33020
HASH setpiece border_post gate_towers 77b880ad6bd5f564 c6a1d6b852aa1df9
HASH setpiece border_post blockhouse c11205aeddb3fb38 2b9f221e04036e13
HASH setpiece waystation inn_ruin 424bcb677da581e0 4a79caa155623542
HASH setpiece waystation coaching_yard 74cc527d8d07175a 0a04a1b51c4d561e
HASH setpiece waystation posthouse 9e912912548f3581 e7def7f4861a9e79
HASH setpiece mass_grave lime_pit 45ae44e78476840e 2b745af915fad28a
HASH setpiece mass_grave burial_trench c3b01c1fa0134e45 21fe356d2b73f2d2
HASH setpiece mass_grave barrow_field f65129109cfbe239 ae3c55d0f727fae7
HASH setpiece pilgrim_cairn great_cairn 448c39d33abc09ac 4c6e0c9209c7e735
HASH setpiece pilgrim_cairn waymark_stele a0ca1bc9290c781d 73328a3ea87053ec
HASH setpiece pilgrim_cairn cairn_ring c1c3c9ab3dbd2eb1 3e7beba4d4d2de15
HASH biome plant acacia 00f2bd8936e4 f1d3ff844329
HASH biome plant agave ab5939e6cf00 f1d3ff844329
HASH biome plant agave_bloom 0649b4db33cf f1d3ff844329
HASH biome plant amber_maple 4d80b7f3bbdd f1d3ff844329
HASH biome plant apple_wild bd14a2382b91 f1d3ff844329
HASH biome plant ash_shrub 36a761b01329 f1d3ff844329
HASH biome plant ash_tree ae7ad4bfb070 f1d3ff844329
HASH biome plant ash_young 100ce23c0cb4 f1d3ff844329
HASH biome plant aspen a4c1041af916 f1d3ff844329
HASH biome plant basalt_columns 7cf1aaab35e3 f1d3ff844329
HASH biome plant bay_shrub 4044de02f509 f1d3ff844329
HASH biome plant beech d485c274d484 f1d3ff844329
HASH biome plant beech_old c5f0d08e103b f1d3ff844329
HASH biome plant beech_young 19cc31a01c1d f1d3ff844329
HASH biome plant birch_gold 0db458dc3755 f1d3ff844329
HASH biome plant birch_white 101e784fefb7 f1d3ff844329
HASH biome plant birch_young 7cbbeb2aab1d f1d3ff844329
HASH biome plant blossom 7da7cdfbf8fe f1d3ff844329
HASH biome plant bog_alder ddd9a43a60e9 f1d3ff844329
HASH biome plant bracken 5686c187f7f5 f1d3ff844329
HASH biome plant briar 83d2d1fa0b34 f1d3ff844329
HASH biome plant broadleaf e992590b210d f1d3ff844329
HASH biome plant cap_cluster 379ad334b70d f1d3ff844329
HASH biome plant chalk_stack af7e54bc0790 f1d3ff844329
HASH biome plant charred_snag 86f9b416cf58 40707783fcbf
HASH biome plant copper_beech b17b49b093f8 f1d3ff844329
HASH biome plant creosote_bush b994a200afc4 f1d3ff844329
HASH biome plant crystal_bush ed193b82426e f1d3ff844329
HASH biome plant crystal_rocks dde0ec1f97ec f1d3ff844329
HASH biome plant crystal_spire 0270e7dbb54d f1d3ff844329
HASH biome plant cypress 6ebf00c5eca5 f1d3ff844329
HASH biome plant elm 97a09895adc0 f1d3ff844329
HASH biome plant giant_cap 9262ab18dd9e f1d3ff844329
HASH biome plant giant_cap_teal 315c8c0caabb f1d3ff844329
HASH biome plant gorse 45853f0fe66b f1d3ff844329
HASH biome plant granite_tor 76126c12e7b2 f1d3ff844329
HASH biome plant grave_stones 93682f7e2ef2 f1d3ff844329
HASH biome plant hawthorn fad76b831edb f1d3ff844329
HASH biome plant hazel 2ffb33df1d14 f1d3ff844329
HASH biome plant heather 75514f2fec63 f1d3ff844329
HASH biome plant holly bf911a5324ae f1d3ff844329
HASH biome plant hoodoo 7c66ab0188c1 f1d3ff844329
HASH biome plant jungle_giant 90e368d60fff f1d3ff844329
HASH biome plant juniper_low 945bdce79d27 f1d3ff844329
HASH biome plant juniper_snag 327bf76028e4 f1d3ff844329
HASH biome plant krummholz 054c5d93c159 f1d3ff844329
HASH biome plant larch 0dba37fb62ab f1d3ff844329
HASH biome plant laurel b77f143d8d0b f1d3ff844329
HASH biome plant lime_tree 50e0cce2a151 f1d3ff844329
HASH biome plant maple 582b53cd79b9 f1d3ff844329
HASH biome plant maquis cc633a3e651d f1d3ff844329
HASH biome plant marram 370b32422f6f f1d3ff844329
HASH biome plant mossy_stones f57ca6e41307 f1d3ff844329
HASH biome plant oak_dead 791f1bafa32b f1d3ff844329
HASH biome plant oak_old a8afb3930790 f1d3ff844329
HASH biome plant oak_young 6116a081aa68 f1d3ff844329
HASH biome plant obsidian_shard d14fbb59f2ac f1d3ff844329
HASH biome plant ocotillo 49afba9314cd f1d3ff844329
HASH biome plant olive 676b9b03be6e f1d3ff844329
HASH biome plant palm b6e5f3311ce2 f1d3ff844329
HASH biome plant pine_dead 11c05ca4a8c0 f1d3ff844329
HASH biome plant pine_old d06d17233208 f1d3ff844329
HASH biome plant pine_young 63f8a36851a3 f1d3ff844329
HASH biome plant poplar e486c182dc08 f1d3ff844329
HASH biome plant prickly_pear ff13cf887a21 f1d3ff844329
HASH biome plant red_boulders 41ae374ac3ea f1d3ff844329
HASH biome plant reed_clump 39c26343dcfa f1d3ff844329
HASH biome plant rowan 8cd81e2b73b8 f1d3ff844329
HASH biome plant saguaro 75f3020f5637 f1d3ff844329
HASH biome plant salt_pine f066e3414182 f1d3ff844329
HASH biome plant sandstone_rocks c91a426a508c f1d3ff844329
HASH biome plant scots_pine e374823ffa35 f1d3ff844329
HASH biome plant snow_rocks 11279cded867 f1d3ff844329
HASH biome plant spruce_snow cb6ffc7a5e37 f1d3ff844329
HASH biome plant spruce_young c4c99c578015 f1d3ff844329
HASH biome plant steppe_grass e9aefb4124b6 f1d3ff844329
HASH biome plant thornbush 0212829d6e61 f1d3ff844329
HASH biome plant tree_fern 6cc192510370 f1d3ff844329
HASH biome plant willow 1b38d721095e f1d3ff844329
HASH biome plant witch_bramble 6dfafd3c3aca f1d3ff844329
HASH biome plant witch_tree 3f599591b7c7 b0064d98b528
HASH biome plant yew fc2e52c25639 f1d3ff844329
region settlement hamlet_1 "" at (60, -700): fish, green round well_square, 13 buildings, hearthfolk, mixed_forest
region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 6 buildings, hedgefolk, deepwood
region settlement hamlet_3 "" at (-180, 560): grain, cross round green, 12 buildings, imperial, temperate_meadow
HASH block (1, 0) (0, 0) uploads 7c2bef81d94a kids 79cfd0aa76f7 boxes 75d72241ef22 heights 1cf9a9e13741 roadside none relief 365a67edaaef
HASH block (1, 0) (1, 0) uploads b7954375fd23 kids 992e20da90ac boxes 75703be8b03d heights 3947af2c6901 roadside none relief 4338c2eca0be
HASH block (1, 0) (2, 0) uploads 00373124e4c2 kids 9a3942646ba0 boxes 8dd56e147501 heights a80a3cb1751b roadside none relief 4338c2eca0be
HASH block (1, 0) (3, 0) uploads c1ba8defcb32 kids 6b49855e0ec1 boxes 9fb1ba5ea229 heights 845bf7b79fef roadside none relief 4338c2eca0be
HASH block (1, 0) (0, 1) uploads d699277f8024 kids fbb4c7b8c34c boxes 87d8cbe22918 heights 77e5b276cf3a roadside 583afc7a37bc relief 5733d2c68123
HASH block (1, 0) (1, 1) uploads fd878cef46b6 kids 0d732697ba3b boxes d26072bc588d heights e34ae4b13e9c roadside none relief 4338c2eca0be
HASH block (1, 0) (2, 1) uploads 70fb99dcb35d kids 27fb5aa5c0f2 boxes c9048674db4f heights 7ad44bfdbdef roadside none relief 4338c2eca0be
HASH block (1, 0) (3, 1) uploads a199a2868909 kids e9a723550125 boxes cf4aafa74cff heights 07507da1bedc roadside none relief 4338c2eca0be
HASH block (1, 0) (0, 2) uploads 046c570b716e kids 79cfd0aa76f7 boxes 06d450162878 heights 1ddce1b6b4a1 roadside none relief c8657e1f6266
HASH block (1, 0) (1, 2) uploads 710cc94febc4 kids 7d679b59038e boxes e0f3acc5f799 heights e5ade55a99a4 roadside 78471e2489b0 relief 4338c2eca0be
HASH block (1, 0) (2, 2) uploads b0018da3e185 kids 733197b402df boxes ffe9062aff1d heights ff85b4b3be5f roadside none relief d8870a8aabfd
HASH block (1, 0) (3, 2) uploads 1d122b1c62ca kids b03810edd42a boxes affa0b3e9f03 heights 035b4609a599 roadside d6746fbf7d60 relief 4338c2eca0be
HASH block (1, 0) (0, 3) uploads a9f02ba04e6b kids ea89f80586a7 boxes 95fb3539bb70 heights 10b9e994273c roadside none relief e88b72f4c52b
HASH block (1, 0) (1, 3) uploads 2a6e04b2dd51 kids 79cfd0aa76f7 boxes fefa562b7999 heights d75d6bbd6cd0 roadside none relief fa3935fc87fd
HASH block (1, 0) (2, 3) uploads 93ae54364e01 kids 47dc9968a965 boxes aa941e9709ff heights 5fb7b784afad roadside 45f611928d9f relief bcc30252a593
HASH block (1, 0) (3, 3) uploads fed8c73b1710 kids be84acd27b57 boxes 52f8f3fcbe25 heights 51ba86459292 roadside none relief 4338c2eca0be
HASH quad (1, 0) (256.0, -256.0) ba2de691c923
HASH quad (1, 0) (512.0, -256.0) 52692b2512ea
HASH quad (1, 0) (256.0, 0.0) a83dd5a17bab
HASH quad (1, 0) (512.0, 0.0) 3b9c0107af14
HASH far ground (1, 0) a4513ac52cc8
HASH animals (1, 0) 0aaf7dd6cb7e
HASH block (-1, 1) (0, 0) uploads 21ca4d58eefc kids 79cfd0aa76f7 boxes b0059c961c84 heights d29639467704 roadside none relief 4338c2eca0be
HASH block (-1, 1) (1, 0) uploads 97f2125865e6 kids b255c3dee78c boxes c38a63143df4 heights 7c0691717856 roadside none relief 4338c2eca0be
HASH block (-1, 1) (2, 0) uploads 2d54b796a518 kids a6fb983a643f boxes 303c918837ec heights 5658b368a09e roadside none relief 4338c2eca0be
HASH block (-1, 1) (3, 0) uploads cded1fce36ef kids 79cfd0aa76f7 boxes a923692799b8 heights 4675c3ffa9bc roadside none relief 55b92e4296cc
HASH block (-1, 1) (0, 1) uploads 121eedf0a38b kids 83e9df1bf753 boxes a896a6b5d3f4 heights dd584372a75a roadside none relief 4338c2eca0be
HASH block (-1, 1) (1, 1) uploads 2631da4fc9ea kids 75f9f28bf549 boxes 19523e1d74ad heights 5407d83843ae roadside none relief 4338c2eca0be
HASH block (-1, 1) (2, 1) uploads e87767d5f733 kids 79cfd0aa76f7 boxes 33cdb74fe48b heights fa75447ab51e roadside none relief 4338c2eca0be
HASH block (-1, 1) (3, 1) uploads b10f6fc39a21 kids 23785a9370c2 boxes 28d1f7cf1d2d heights c11e5155c0c6 roadside none relief 4338c2eca0be
HASH block (-1, 1) (0, 2) uploads e2b48b442c5e kids bbfaf9f78671 boxes 90c16e885bcd heights 3defbf05e101 roadside none relief 4338c2eca0be
HASH block (-1, 1) (1, 2) uploads 38195929e847 kids 82b5c28af1c8 boxes 759b71ee0b39 heights c9411fa10e3e roadside none relief 4338c2eca0be
HASH block (-1, 1) (2, 2) uploads b971e62f71ae kids b7f2a4e0bfa4 boxes b44a8fd931d0 heights 017f0a79079f roadside none relief 4338c2eca0be
HASH block (-1, 1) (3, 2) uploads 81f0f3b48231 kids c388dbb358c5 boxes b8a34f53f48e heights 8b44f573af5d roadside none relief 4338c2eca0be
HASH block (-1, 1) (0, 3) uploads 2d4281d65f80 kids c53aabe1302c boxes bc5c5d320b4b heights fdb5e95d67c9 roadside none relief 4338c2eca0be
HASH block (-1, 1) (1, 3) uploads 4783d34ef1bb kids 1d31c66cecdc boxes 1badd7d521d6 heights de302b3fb0a5 roadside none relief 4338c2eca0be
HASH block (-1, 1) (2, 3) uploads fd40adaee263 kids f89557a4697a boxes 675eaaa723d2 heights 7b282c4069bb roadside none relief 4338c2eca0be
HASH block (-1, 1) (3, 3) uploads 5a96f63f4ffb kids bd2119492c29 boxes 635db6bcec76 heights 6e0211967866 roadside none relief 4338c2eca0be
HASH quad (-1, 1) (-768.0, 256.0) 15a1507bfef1
HASH quad (-1, 1) (-512.0, 256.0) 0fdfca113ee1
HASH quad (-1, 1) (-768.0, 512.0) f4832d023aff
HASH quad (-1, 1) (-512.0, 512.0) 3ede925997e6
HASH far ground (-1, 1) 7d6c48d33326
HASH animals (-1, 1) fb89900c7332
HASH block (0, -1) (0, 0) uploads bfb961f2573e kids d20d5fa785d4 boxes 8b985c7ae57b heights b3ba15dc6ff0 roadside none relief a8eeea0e809b
HASH block (0, -1) (1, 0) uploads 6c46940aab55 kids 50230b59eaac boxes 324e4fc96c66 heights c66821b5371d roadside none relief 4338c2eca0be
HASH block (0, -1) (2, 0) uploads 5bc40bcce9f2 kids 79cfd0aa76f7 boxes 65f5a2e8c95f heights 7d6676223039 roadside none relief 4338c2eca0be
HASH block (0, -1) (3, 0) uploads 20801183c187 kids bd2119492c29 boxes c8357abc7623 heights 758dbfe33ac4 roadside none relief 4338c2eca0be
HASH block (0, -1) (0, 1) uploads a55af13f0a8d kids 47e002c967c6 boxes 1df3afcfddb2 heights f0feee8d040a roadside none relief 4338c2eca0be
HASH block (0, -1) (1, 1) uploads 7b6a1e676a6f kids 11433ab4586a boxes 153f59e455c3 heights d862ddf2a682 roadside none relief 4338c2eca0be
HASH block (0, -1) (2, 1) uploads 39b07b4f2303 kids 4a064d5aef20 boxes 66dce28b5eb4 heights 83ef72e4836a roadside none relief 4338c2eca0be
HASH block (0, -1) (3, 1) uploads e8486d0f225b kids f492bfb79fe0 boxes 26aa0a3024a1 heights a0eccd02dddd roadside none relief 4338c2eca0be
HASH block (0, -1) (0, 2) uploads 160786d02f02 kids 37ddc6a0efe4 boxes a657f23d1058 heights 096ceb524315 roadside none relief 4338c2eca0be
HASH block (0, -1) (1, 2) uploads 4f22f555688c kids 44259044f577 boxes 8d768586c3f7 heights 04ba92d1a80a roadside none relief 4338c2eca0be
HASH block (0, -1) (2, 2) uploads 6af0d6dd3999 kids 21f6e49d3ade boxes c2bbb6e1f022 heights 20fcfbe5779a roadside none relief 4338c2eca0be
HASH block (0, -1) (3, 2) uploads 8857bc8fb95f kids 690b4fc71cca boxes 31c7057b1043 heights 0fa8d7953399 roadside none relief 4338c2eca0be
HASH block (0, -1) (0, 3) uploads e0376b21c34e kids 15cca7ca0554 boxes 28924ec17d7d heights 3657ceaa5aa0 roadside none relief ba6f5399d55b
HASH block (0, -1) (1, 3) uploads 944d742583df kids 89330131ba44 boxes 7ec537c97e33 heights 431e6007f842 roadside none relief ae1c8c98fbd1
HASH block (0, -1) (2, 3) uploads b6c0e64ceb90 kids 79cfd0aa76f7 boxes c54e2cec2919 heights cd2b684469fb roadside none relief 4338c2eca0be
HASH block (0, -1) (3, 3) uploads 41c6446c2615 kids 04f135b72485 boxes 2e32d4c26bce heights 2d127505ab14 roadside none relief 9ba44030673f
HASH quad (0, -1) (-256.0, -768.0) 691c42e4817c
HASH quad (0, -1) (0.0, -768.0) 7e901d5ad994
HASH quad (0, -1) (-256.0, -512.0) 58f409b1092f
HASH quad (0, -1) (0.0, -512.0) df1aaa4da4b8
HASH far ground (0, -1) 51ca4ac9b32d
HASH animals (0, -1) c295a63caf79
COUNTRY done
```
