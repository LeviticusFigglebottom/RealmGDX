# Result 0101_030100_t-player4-sorted-p4_gt3 (part, 1 to come, 03:24 UTC, by GT3)
- branch: claude/cloud-t-as-player-p4 @ b11d5bbb5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: MY_COPY_life_bond.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**GT3 has test_life_bond, test_life_lines and test_fix_companions of this list, on b450064655** (T's mended commit; b11d5bbb5a did not compile in life_journey.gd:44, so no suite was judged on it). GT9 has the other six. Any that stays red runs again with REALM_TEST_AS_BEFORE=1.

test_life_bond: LB1 to LB3 are red, then a SCRIPT ERROR at test_life_bond.gd:351 and nothing more for eight minutes (03:16 to 03:24 UTC); GT3 stopped it there, so the exit code below is GT3's stop and not the suite's. All of it follows from Alden not having joined; a probe that prints which step fails (the gift, the terms, the card at Alden) is next.

**No runs with REALM_TEST_AS_BEFORE=1 follow here** ("is next" below no longer holds): the same three suites are GT8's on 7250ded84a (0101_032501), with theirs, and test_life_lines is mended in 0101_033200 (GT4, GT9). What GT3 has of the old beginning stands in RES_0101_013206_t-player-people-p4_gt3: test_life_bond red in LB1 and LB2 the same way, test_fix_companions green in one run. So FC9 is by now red in both runs as a player begins and green in the one as before. The probe of Alden's joining still plays here.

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
