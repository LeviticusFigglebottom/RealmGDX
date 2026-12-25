# Result 1225_035040_creatures (complete, by GT6)
- branch: claude/prod-creatures-bodies @ 6bb04a5d; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 6 red, 0 to come**; SCRIPT ERROR lines: 680; leak or orphan lines: 1

Taken by GT6, 25 December 03:51 UTC.

**None of these rows is a verdict on the beasts: 6bb04a5d does not compile.** `game/world/wild/beasts/beast_fossils.gd:222`: `var t := lerpf(0.62, 0.98, float(k) / 3.0)` stands inside the loop that already has `var t` at line 210 ("There is already a variable named "t" declared in this scope"). With it `BeastFossils`, and `BeastPlaces` which extends it, do not load. Another name at 222 is the cure. The green of `test_place_bodies_walk` counts for nothing here either: it ran without the beasts' bodies.

I run the five once more with only that name changed in my own checkout (rows "t_renamed"), so that the lane sees what else there is; the pushed cure gets its own run.

The first `test_place_bodies_stand` row (rc -15) I stopped myself: it had nothing to say on a tree that does not compile.

**With the name changed (rows t_renamed):**
- `test_beast_places` 83 of 83: BP2 `bone_pit` and BP10 of the last sha are both mended. `test_place_bodies_walk` 43 of 43.
- `test_place_bodies` 83 of 84: `wolf_den` is mended; PB13 `bone_pit` is left (4 of 190 pairs are one plan, most alike 0.91).
- **`test_beast_lairs` says PASS (12 of 12), and that is no green:** it had 21 checks on 3f5a0048. At all three dens it breaks off at line 133, "Out of bounds get index '11'", so BL4 and all after it (BL7 too) never ran, and the suite does not notice. My own `mini(...)` of the last answer hid the reason: `fighters` comes from the first form, but `form` is read anew after the losses and has fewer beasts. `for i in BeastLairs.fighters(form): gone = gone and not bool(was[i]["shown"])` asks the new form; the row "t_renamed_BL4_new_form" tries it.

The lane's answer f36351e5 (04:11 UTC) mends the name, the pits and the lairs' test; my trial of BL4 is dropped for it.
- **`test_place_bodies_stand`, seven kinds, country on: the same two reds as on 3f5a0048, so the new body does not mend them.** `fossil_bed`: he stops 8.2 m short of "Pay your respects" and 10.2 m short of "Dig for grave goods" (8.5 and 10.5 before); "Read the stones" he reaches. The two things lie before the face of the cut (beast_fossils.gd:130-131, `face + 2.6` and `face + 3.0`), the one he reaches lies at the tent. So he does not get from the tent's side to the face; the body gives him no `way` there that helps. Whether a step of the cut or the lie of the land (4 m of fall under the bed) stops him I have not measured. GT3 has this suite on f36351e5.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_beast_places | 6bb04a5d | **FAIL** rc=1 | 2 | 0.0 | 17 |
| test_place_bodies -- lane=cr | 6bb04a5d | **FAIL** rc=1 | 95 | 3.0 | 613 |
| test_beast_lairs | 6bb04a5d | **FAIL** rc=1 | 2 | 0.0 | 1 |
| test_place_bodies_walk -- lane=cr [--fixed-fps 60] | 6bb04a5d | pass | 73 | 2.8 | 46 |
| test_place_bodies_stand (seven_kinds) | 6bb04a5d | **FAIL** rc=-15 | 52 | 2.8 | 0 |
| test_beast_places (t_renamed) | 6bb04a5d | pass | 90 | 2.9 | 0 |
| test_place_bodies -- lane=cr (t_renamed) | 6bb04a5d | **FAIL** rc=1 | 163 | 3.0 | 0 |
| test_beast_lairs (t_renamed) | 6bb04a5d | pass | 58 | 3.1 | 3 |
| test_place_bodies_walk -- lane=cr (t_renamed) [--fixed-fps 60] | 6bb04a5d | pass | 84 | 2.8 | 0 |
| test_place_bodies_stand (t_renamed) | 6bb04a5d | **FAIL** rc=1 | 866 | 4.8 | 0 |

**test_beast_places** @ 6bb04a5d (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "made" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "again" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "gone" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Cannot infer the type of "full" variable because the value doesn't have a set type.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
```

**test_place_bodies -- lane=cr** @ 6bb04a5d (rc=1, 95 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Invalid call. Nonexistent function 'draw' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'skin' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'parts' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'draw' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'skin' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'parts' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'draw' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'skin' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'parts' in base 'GDScript'.
FAIL PB2 dragon_skeleton: grows within its bounds  [seed 0: near 0, far 0, walls 0, 373 ms, seed 1: near 0, far 0, walls 0, 349 ms, seed 2: near 0, far 0, walls 0, 361 ms]
SCRIPT ERROR: Invalid call. Nonexistent function 'draw' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'skin' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'parts' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'draw' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'skin' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'parts' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'draw' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'skin' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'parts' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'draw' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'skin' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'parts' in base 'GDScript'.
FAIL PB3 dragon_skeleton: its seed makes it  [worker the same: true, 1 of 3 differ]
SCRIPT ERROR: Invalid call. Nonexistent function 'draw' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'skin' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'parts' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'draw' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'skin' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'parts' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'draw' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'skin' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'parts' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'draw' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'skin' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'parts' in base 'GDScript'.
SCRIPT ERROR: Invalid call. Nonexistent function 'draw' in base 'GDScript'.
```

**test_beast_lairs** @ 6bb04a5d (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Could not resolve class "BeastPlaces", because of a parser error.
```

**test_place_bodies_stand (seven_kinds)** @ 6bb04a5d (rc=-15, 52 s)
```
... last lines:
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```

**test_place_bodies -- lane=cr (t_renamed)** @ 6bb04a5d (rc=1, 163 s)
```
FAIL PB13 bone_pit: twenty seeds are twenty places  [4 of 190 pairs are one plan; most alike 0.91, on average 0.33; house alike 0.00, yard alike 0.31, 7 heights]
```

**test_place_bodies_stand (t_renamed)** @ 6bb04a5d (rc=1, 866 s)
```
FAIL BS3 fossil_bed respects done at the thing, and seen  [8.2 m short, '[@interact] Look over the fossil bed' (his words: 'Pay your respects') | Tusks and ribs thaw out of the ground every summer. Ivory hunters come with saws. You learn of the weir of petals, about 200 m south-west of here. It is on your map now. / after dark: Tusks and ribs thaw out of the ground every summer. Ivory hunters come with saws. You learn of the weir of petals, about 200 m south-west of here. It is on your map now. | changed false]
FAIL BS3 fossil_bed rob done at the thing, and seen  [10.2 m short, '[@interact] Look over the fossil bed' (his words: 'Dig for grave goods') | Tusks and ribs thaw out of the ground every summer. Ivory hunters come with saws. You learn of the weir of petals, about 200 m south-west of here. It is on your map now. | changed false]
PASS BS7 no SCRIPT ERROR; never through the floor  [0 [] falls 0; { "built": 38, "dropped": 36, "make_ms_max": 4273.72, "set_ms_max": 95.854, "faces": 46350 }]
```
