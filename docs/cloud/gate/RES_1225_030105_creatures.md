# Result 1225_030105_creatures (complete, by GT6)
- branch: claude/prod-creatures-bodies @ 3f5a0048; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 6 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 1

Taken by GT6 whole, 25 December 03:08 UTC.

**test_beast_places, 81 of 83.**
- **BP2 `bone_pit`, new:** 2 corners of its walls stand outside the ground its row in `bodies/cr.json` keeps free; 0 at the six other bodies. The suite was wholly green on e49b5754. `bone_pit.gd` is unchanged since, but its row in `data/surfacing/bodies/cr.json` is not: `relief` 31 to 47 and `height` 7 to 13, with `half` still [8, 9]. By reading, the new relief lets the walls reach past the old plot; a little more `half`, or the wall drawn in, would do.
- **BP10, the known one, and better:** 706 and 562 points in the right colour, 0 wrong on the left and 28 on the right (79 in the run before).

**test_beast_lairs, 17 of 21 (four red; wholly green on 99aa609e and 865b5600):**
- **BL4 at all three dens: the test's own slip, tried.** `gone` looks at `was[mini(i, ...)]` with the loop's counter, but `fighters` holds indices (test_beast_lairs.gd:133). Since the new plans (d32ce3043) birds stand among the first entries, and birds are left out of the flight on purpose (`BeastLife.run_off`: "a bird does not care"). With `was[mini(int(fighters[i]), ...)]` BL4 is green at the den, the lair and the pit (row "traced_right_index"): driven off, the beasts run and are gone.
- **BL7 `monster_lair`: open.** A week later 6 live there, the row wants exactly 7; the wolves' den and the bone pit have 7. No young in the snow, 4 in summer, as wanted. By reading: the new plan of that lair holds one grown beast fewer than the week asks for, so either the plan wants a seventh place or the row its own number for each kind.

**test_place_bodies lane=cr, 82 of 84:** PB13 alone (twenty seeds are twenty places): `wolf_den` 3 and `bone_pit` 4 of 190 pairs are one plan (most alike 0.94 and 0.92, on average 0.43 and 0.34). The five other kinds pass it.

**test_place_bodies_stand, the seven kinds with the country on (seed 11), 52 of 54.** Wolf den, monster lair, bone pit, termite cathedral, mammoth graveyard and dragon skeleton are wholly green: walked to by keys, every act done at its own thing, kept through a load, from the saddle too. No script error, nobody through the floor.
- **BS3 `fossil_bed`, two acts red:** he does not get to the thing. He stops 8.5 m short of "Pay your respects" and 10.5 m short of "Dig for grave goods", so E gives "Look over the fossil bed" instead; the third act, "Read the stones", he reaches (0.7 m) and it is done. The walker had tried straight, round it from the front, and by the body's own `way` points. The bed lies on ground that falls 4.1 m under it. What stops him I have not looked for: 6bb04a5d builds the fossils anew, and its own run (RES_1225_035040_creatures) is the one to go by.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_beast_places | 3f5a0048 | **FAIL** rc=1 | 74 | 2.9 | 0 |
| test_place_bodies -- lane=cr | 3f5a0048 | **FAIL** rc=1 | 120 | 3.0 | 0 |
| test_beast_lairs | 3f5a0048 | **FAIL** rc=1 | 44 | 3.1 | 0 |
| test_place_bodies_walk -- lane=cr [--fixed-fps 60] | 3f5a0048 | pass | 66 | 2.8 | 0 |
| test_place_bodies_stand (seven_kinds) | 3f5a0048 | **FAIL** rc=1 | 843 | 4.8 | 0 |
| test_beast_lairs (traced) | 3f5a0048 | **FAIL** rc=1 | 50 | 3.1 | 0 |
| test_beast_lairs (traced_right_index) | 3f5a0048 | **FAIL** rc=1 | 46 | 3.1 | 0 |

**test_beast_places** @ 3f5a0048 (rc=1, 74 s)
```
  [FAIL] BP2 bone_pit its walls stand where the site keeps free (planted: one moved out is seen) -- 2 corners out
  [FAIL] BP10 the ground's own colour where it is known, each side its own (planted: without it the form is another) -- [706, 562, 0, 28]
BEAST PLACES: FAIL (81 passed, 2 failed)
```

**test_place_bodies -- lane=cr** @ 3f5a0048 (rc=1, 120 s)
```
FAIL PB13 wolf_den: twenty seeds are twenty places  [3 of 190 pairs are one plan; most alike 0.94, on average 0.43; house alike 0.00, yard alike 0.40, 7 heights]
FAIL PB13 bone_pit: twenty seeds are twenty places  [4 of 190 pairs are one plan; most alike 0.92, on average 0.34; house alike 0.00, yard alike 0.32, 7 heights]
```

**test_beast_lairs** @ 3f5a0048 (rc=1, 44 s)
```
FAIL BL4 wolf_den roused all at once; driven off they run, and are gone
FAIL BL4 monster_lair roused all at once; driven off they run, and are gone
FAIL BL7 monster_lair a week later it is what it has become: more of them, no young in the snow (planted: summer has them)  [6 live, young [0, 4]]
FAIL BL4 bone_pit roused all at once; driven off they run, and are gone
BEAST LAIRS: FAIL (17 passed, 4 failed)
```

**test_place_bodies_stand (seven_kinds)** @ 3f5a0048 (rc=1, 843 s)
```
FAIL BS3 fossil_bed respects done at the thing, and seen  [8.5 m short, '[@interact] Look over the fossil bed' (his words: 'Pay your respects') | Tusks and ribs thaw out of the ground every summer. Ivory hunters come with saws. You learn of the weir of petals, about 200 m south-west of here. It is on your map now. / after dark: Tusks and ribs thaw out of the ground every summer. Ivory hunters come with saws. You learn of the weir of petals, about 200 m south-west of here. It is on your map now. | changed false]
FAIL BS3 fossil_bed rob done at the thing, and seen  [10.5 m short, '[@interact] Look over the fossil bed' (his words: 'Dig for grave goods') | Tusks and ribs thaw out of the ground every summer. Ivory hunters come with saws. You learn of the weir of petals, about 200 m south-west of here. It is on your map now. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 37, "dropped": 35, "make_ms_max": 2850.212, "set_ms_max": 87.335, "faces": 46350 }]
```

**test_beast_lairs (traced)** @ 3f5a0048 (rc=1, 50 s)
```
FAIL BL4 wolf_den roused all at once; driven off they run, and are gone
FAIL BL4 monster_lair roused all at once; driven off they run, and are gone
FAIL BL7 monster_lair a week later it is what it has become: more of them, no young in the snow (planted: summer has them)  [6 live, young [0, 4]]
FAIL BL4 bone_pit roused all at once; driven off they run, and are gone
BEAST LAIRS: FAIL (17 passed, 4 failed)
```

test_beast_lairs (traced) @ 3f5a0048, lines asked for:
```
GT6 wolf_den: roused true, still live false, all out of sight at the end false, no leap true; shown at the end ["? gone (-1.9, 0.0, -1.3)", "? gone (1.9, 0.7, -4.8)", "? gone (0.7, 0.0, 0.5)", "? gone (1.2, 0.0, 0.1)", "? gone (-0.5, 0.0, -2.3)", "? SEEN (6.0, 13.4, -4.1)", "? SEEN (-2.5, 15.4, -1.5)", "? SEEN (-3.7, 15.5, -9.5)", "? gone (-3.1, 0.0, 0.6)", "? gone (3.0, 0.0, -0.9)", "? gone (-2.6, 0.0, 2.0)"]; paths 3
GT6 monster_lair: roused true, still live false, all out of sight at the end false, no leap true; shown at the end ["? gone (-0.5, 0.0, -2.0)", "? gone (-1.6, 0.0, -0.5)", "? gone (-2.2, 0.0, -0.2)", "? gone (-2.7, 0.0, 0.2)", "? gone (-3.2, 0.0, -0.5)", "? SEEN (7.2, 14.3, -3.8)", "? SEEN (-2.6, 16.4, -0.4)", "? SEEN (-2.7, 16.8, -8.3)", "? gone (1.9, 0.0, -1.4)", "? gone (-3.4, 0.0, -1.8)", "? gone (1.2, 0.0, 2.2)", "? gone (-3.0, 0.0, 0.6)"]; paths 2
GT6 bone_pit: roused true, still live false, all out of sight at the end false, no leap true; shown at the end ["? SEEN (-5.9, 8.7, -7.1)", "? SEEN (-3.4, 2.1, -8.0)", "? SEEN (3.4, 2.0, -6.5)", "? SEEN (-3.4, 0.3, -5.0)", "? gone (-1.9, 0.0, -3.5)", "? gone (2.3, 0.0, -2.9)", "? gone (0.8, 0.0, -3.2)", "? SEEN (-3.4, 0.0, -2.0)", "? SEEN (3.4, 1.7, -3.5)", "? gone (2.6, 0.0, -0.9)", "? gone (-2.7, 0.0, -1.2)"]; paths 2
```

**test_beast_lairs (traced_right_index)** @ 3f5a0048 (rc=1, 46 s)
```
FAIL BL7 monster_lair a week later it is what it has become: more of them, no young in the snow (planted: summer has them)  [6 live, young [0, 4]]
BEAST LAIRS: FAIL (20 passed, 1 failed)
```

test_beast_lairs (traced_right_index) @ 3f5a0048, lines asked for:
```
GT6 wolf_den: roused true, still live false, all out of sight at the end true, no leap true; shown at the end ["? gone (-1.9, 0.0, -1.3)", "? gone (1.9, 0.7, -4.8)", "? gone (0.7, 0.0, 0.5)", "? gone (1.2, 0.0, 0.1)", "? gone (-0.5, 0.0, -2.3)", "? SEEN (6.0, 13.4, -4.1)", "? SEEN (-2.5, 15.4, -1.5)", "? SEEN (-3.7, 15.5, -9.5)", "? gone (-3.1, 0.0, 0.6)", "? gone (3.0, 0.0, -0.9)", "? gone (-2.6, 0.0, 2.0)"]; paths 3
PASS BL4 wolf_den roused all at once; driven off they run, and are gone
PASS BL7 wolf_den a week later it is what it has become: more of them, no young in the snow (planted: summer has them)  [7 live, young [0, 3]]
GT6 monster_lair: roused true, still live false, all out of sight at the end true, no leap true; shown at the end ["? gone (-0.5, 0.0, -2.0)", "? gone (-1.6, 0.0, -0.5)", "? gone (-2.2, 0.0, -0.2)", "? gone (-2.7, 0.0, 0.2)", "? gone (-3.2, 0.0, -0.5)", "? SEEN (7.2, 14.3, -3.8)", "? SEEN (-2.6, 16.4, -0.4)", "? SEEN (-2.7, 16.8, -8.3)", "? gone (1.9, 0.0, -1.4)", "? gone (-3.4, 0.0, -1.8)", "? gone (1.2, 0.0, 2.2)", "? gone (-3.0, 0.0, 0.6)"]; paths 2
PASS BL4 monster_lair roused all at once; driven off they run, and are gone
FAIL BL7 monster_lair a week later it is what it has become: more of them, no young in the snow (planted: summer has them)  [6 live, young [0, 4]]
GT6 bone_pit: roused true, still live false, all out of sight at the end true, no leap true; shown at the end ["? SEEN (-5.9, 8.7, -7.1)", "? SEEN (-3.4, 2.1, -8.0)", "? SEEN (3.4, 2.0, -6.5)", "? SEEN (-3.4, 0.3, -5.0)", "? gone (-1.9, 0.0, -3.5)", "? gone (2.3, 0.0, -2.9)", "? gone (0.8, 0.0, -3.2)", "? SEEN (-3.4, 0.0, -2.0)", "? SEEN (3.4, 1.7, -3.5)", "? gone (2.6, 0.0, -0.9)", "? gone (-2.7, 0.0, -1.2)"]; paths 2
PASS BL4 bone_pit roused all at once; driven off they run, and are gone
PASS BL7 bone_pit a week later it is what it has become: more of them, no young in the snow (planted: summer has them)  [7 live, young [0, 0]]
```
