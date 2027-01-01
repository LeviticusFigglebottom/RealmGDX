# Result 0101_030100_t-player4-sorted-p4_gt3 (part, 4 to come, 03:22 UTC, by GT3)
- branch: claude/cloud-t-as-player-p4 @ b11d5bbb5; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: MY_COPY_life_bond, test_fix_companions.before, test_life_bond, test_life_lines.before.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**GT3 has test_life_bond, test_life_lines and test_fix_companions of this list, on b450064655** (T's mended commit; b11d5bbb5a did not compile in life_journey.gd:44, so no suite was judged on it). GT9 has the other six. Any that stays red runs again with REALM_TEST_AS_BEFORE=1.

**test_fix_companions: red (exit 1, SCRIPT ERROR 0) as a player begins; the run with REALM_TEST_AS_BEFORE=1 is next.**

As a player begins:
```
FAIL FC9 after a deed, talk gives each companion's own words (two differ)  [{ "comp_hilda": "Hilda Brennick: \"Weak work. Not my kind of fight.\"" }]
```

**test_life_lines: red (exit 1, SCRIPT ERROR 0) as a player begins; the run with REALM_TEST_AS_BEFORE=1 is next.**

As a player begins:
```
FAIL LN7 F5, forgotten, F9: the sentences heard today are known again  [635, 637]
```

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_fix_companions | **red** | 238 | 4.9 | 1 |
| test_life_lines | **red** | 168 | 5.0 | 1 |

test_fix_companions:
```
FAIL FC9 after a deed, talk gives each companion's own words (two differ)  [{ "comp_hilda": "Hilda Brennick: \"Weak work. Not my kind of fight.\"" }]
```

test_life_lines:
```
FAIL LN7 F5, forgotten, F9: the sentences heard today are known again  [635, 637]
```
