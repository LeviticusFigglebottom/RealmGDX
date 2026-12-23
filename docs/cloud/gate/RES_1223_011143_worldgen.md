# Result 1223_011143_worldgen: the ways rule on one commit (01:56 UTC, by GT3; 21 runs done)
- branch: claude/prod-worldgen2 @ f0249184; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, 3 other jobs beside; SCRIPT ERROR 0
- These names do not exist on this branch: test_region_build, test_region_doors, test_region_people. test_world_hashes neither: the tool tools/perf/world_hashes.gd with only=country runs in its place.

**Final: sets 0, 1, 3, 4, 5 and 6 without a place, set 2 with one: a slope of 0.33 at a gate of the hearthfolk village hamlet_3, (522.0, -197.2). All suites and data_tools green.**

## test_ways_ridden
| set | verdict | seconds | lines with 9 leading blanks |
|---|---|---|---|
| 0 | PASS | 660 | 0 |
| 1 | PASS | 644 | 0 |
| 2 | **red** rc=1 | 530 | 1 |
| 3 | PASS | 443 | 0 |
| 4 | PASS | 432 | 0 |
| 5 | PASS | 498 | 0 |
| 6 | PASS | 347 | 0 |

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
         gate: a slope of 0.33 in a metre at (522.0, -197.2), hearthfolk village hamlet_3 [near: ]
FAIL gate: 1 places a cart would stop at
ok   bridge: 0 places a cart would stop at
ok   town: 0 places a cart would stop at
ok   road: 0 places a cart would stop at
       set 2: 1 places in all
SUMMARY 1 FAILED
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
| test_region_lay | PASS | 87 |
| test_region_sites | PASS | 201 |
| test_roadside | PASS | 133 |
| test_settlement_dress | PASS | 74 |
| test_settlement_looks | PASS | 60 |
| test_region_entrances | PASS | 496 |
| test_region_sweep | PASS | 397 |
| test_settlement_placement | PASS | 115 |
| test_town_variants | PASS | 14 |
| test_settlement_planner | PASS | 77 |
| test_settlement_services | PASS | 97 |
| world_hashes+country | PASS | 280 |
| test_biome_flora | PASS | 357 |
| data_tools | PASS | 635 |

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
HASH setpiece shipwreck broken_back
```
