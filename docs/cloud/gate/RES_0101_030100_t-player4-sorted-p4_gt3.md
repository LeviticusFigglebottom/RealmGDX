# Result 0101_030100_t-player4-sorted-p4_gt3 (FINAL, 03:27 UTC, by GT3)
- branch: claude/cloud-t-as-player-p4 @ b11d5bbb5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**GT3 has test_life_bond, test_life_lines and test_fix_companions of this list, on b450064655** (T's mended commit; b11d5bbb5a did not compile in life_journey.gd:44, so no suite was judged on it). GT9 has the other six. Any that stays red runs again with REALM_TEST_AS_BEFORE=1.

test_life_bond: LB1 to LB3 are red, then a SCRIPT ERROR at test_life_bond.gd:351 and nothing more for eight minutes (03:16 to 03:24 UTC); GT3 stopped it there, so the exit code below is GT3's stop and not the suite's. All of it follows from Alden not having joined; a probe that prints which step fails (the gift, the terms, the card at Alden) is next.

**No runs with REALM_TEST_AS_BEFORE=1 follow here** ("is next" below no longer holds): the same three suites are GT8's on 7250ded84a (0101_032501), with theirs, and test_life_lines is mended in 0101_033200 (GT4, GT9). What GT3 has of the old beginning stands in RES_0101_013206_t-player-people-p4_gt3: test_life_bond red in LB1 and LB2 the same way, test_fix_companions green in one run. So FC9 is by now red in both runs as a player begins and green in the one as before. The probe of Alden's joining was taken out: T's 0101_033400 prints the same and GT8 plays it.

**T's question in 0101_033400, the lines of test_fix_companions whole.** On b45006465 (this run), where "E would use" does not come at all:
```
  (comp_bram said nothing: button {  }, spoken [])
  (comp_maren said nothing: button {  }, spoken [])
  (comp_vespera said nothing: button {  }, spoken [])
```
On the first round's commit (0101_013206), as a player begins:
```
  (E would use nothing near comp_bram)
  (met {  }; he (23.5, 2.9, -14.0), comp_bram nobody; E could take: rehost:smithy 30.0/2.6, rehost:campfire 130.5/2.6, rehost:quarry 134.5/2.6, rehost:prop:sparring_ring 46.0/2.6, rehost:prop:guild_strongbox 11.0/2.6, rehost:prop:war_council_table 55.9/2.6, rehost:prop:hunters_trailhead 101.3/2.6, rehost:prop:herbalist_glade 138.0/2.6, rehost:prop:hunters_blind 195.5/2.6, rehost:prop:road_patrol 34.8/2.6, rehost:prop:wandering_minstrel 63.6/2.6, rehost:waystone:grand_guild_post 23.3/2.6, rehost:waystone:civic_cathedral_board 137.8/2.6, rehost:waystone:admiralty_wayfarer_post 78.9/2.6, rehost:waystone:assize_exchequer_pillar 18.9/2.6, rehost:waystone:apothecary_physick_post 81.1/2.6, rehost:craft:forge 27.6/2.6, rehost:prop:flagon_kitchen 38.9/2.6, rehost:prop:wise_bench 54.0/2.6, rehost:prop:weavers_loom 36.6/2.6, rehost:prop:potters_yard 53.2/2.6, comp:card:comp_maren 2.9/2.4, comp:card:comp_bram 4.4/2.4, faction_hall 19.4/2.6, horses:own_caravaner 4.6/1.9, home:cottage_e 7.1/2.4, rumours:sign:0 6.2/3.0, deeds:board 19.1/3.0, deeds:granary 5.8/6.5)
  (E would use town:valley:smith near comp_hilda)
  (met {  }; he (16.9, 3.2, 8.900001), comp_hilda nobody; E could take: rehost:smithy 8.8/2.6, rehost:campfire 118.0/2.6, rehost:quarry 156.9/2.6, rehost:prop:sparring_ring 36.9/2.6, rehost:prop:guild_strongbox 34.4/2.6, rehost:prop:war_council_table 58.3/2.6, rehost:prop:hunters_trailhead 80.0/2.6, rehost:prop:herbalist_glade 119.3/2.6, rehost:prop:hunters_blind 188.9/2.6, rehost:prop:road_patrol 45.2/2.6, rehost:prop:wandering_minstrel 56.6/2.6, rehost:waystone:grand_guild_post 6.1/2.6, rehost:waystone:civic_cathedral_board 127.3/2.6, rehost:waystone:admiralty_wayfarer_post 68.5/2.6, rehost:waystone:assize_exchequer_pillar 24.2/2.6, rehost:waystone:apothecary_physick_post 83.2/2.6, rehost:craft:forge 7.9/2.6, rehost:prop:flagon_kitchen 44.1/2.6, rehost:prop:wise_bench 39.4/2.6, rehost:prop:weavers_loom 51.0/2.6, rehost:prop:potters_yard 31.8/2.6, comp:card:comp_maren 2.9/2.4, comp:card:comp_bram 4.4/2.4, faction_hall 37.7/2.6, town:valley:smith 2.2/3.2, deeds:board 33.0/3.0, deeds:granary 29.5/6.5)
  (comp_maren said nothing: button {  }, spoken [])
  (comp_vespera said nothing: button {  }, spoken [])
```

**test_fix_companions: red (exit 1, SCRIPT ERROR 0) as a player begins; the run with REALM_TEST_AS_BEFORE=1 is next.**

As a player begins:
```
FAIL FC9 after a deed, talk gives each companion's own words (two differ)  [{ "comp_hilda": "Hilda Brennick: \"Weak work. Not my kind of fight.\"" }]
```

**test_life_bond: red (exit -15, SCRIPT ERROR 1) as a player begins; the run with REALM_TEST_AS_BEFORE=1 is next.**

As a player begins:
```
FAIL LB1 a gift earns Alden, a second that day pleases him, a third adds nothing and the player is told  [approval -999 -> -999 -> -999 | ]
FAIL LB2 a gift the next day makes him loyal; his card says the bond is felt and what it gives  [approval -999 | {  }]
FAIL LB3 quick load keeps the bond, the day's kindness and the true words  [{  } | ]
SCRIPT ERROR: Invalid access of index '0' on a base object of type: 'Array'.   at: _run (res://tests/life/test_life_bond.gd:351)
```

**test_life_lines: red (exit 1, SCRIPT ERROR 0) as a player begins; the run with REALM_TEST_AS_BEFORE=1 is next.**

As a player begins:
```
FAIL LN7 F5, forgotten, F9: the sentences heard today are known again  [635, 637]
```

0 pass, 3 not; SCRIPT ERROR lines 1; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_fix_companions | **red** | 238 | 4.9 | 1 |
| test_life_bond | **red** | 739 | 5.1 | 1 |
| test_life_lines | **red** | 168 | 5.0 | 1 |

test_fix_companions:
```
FAIL FC9 after a deed, talk gives each companion's own words (two differ)  [{ "comp_hilda": "Hilda Brennick: \"Weak work. Not my kind of fight.\"" }]
```

test_life_bond:
```
FAIL LB1 a gift earns Alden, a second that day pleases him, a third adds nothing and the player is told  [approval -999 -> -999 -> -999 | ]
FAIL LB2 a gift the next day makes him loyal; his card says the bond is felt and what it gives  [approval -999 | {  }]
FAIL LB3 quick load keeps the bond, the day's kindness and the true words  [{  } | ]
SCRIPT ERROR: Invalid access of index '0' on a base object of type: 'Array'.
```

test_life_lines:
```
FAIL LN7 F5, forgotten, F9: the sentences heard today are known again  [635, 637]
```
