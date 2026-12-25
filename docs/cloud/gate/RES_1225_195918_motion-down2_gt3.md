# Result 1225_195918_motion-down2_gt3 (final, 20:31 UTC, by GT3)
- branch: claude/prod-motion-getting-down @ dfeb680b1; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**All answered; motion-down3 (f32b58fe7) is the newer commit of this work, see its answer.** Green: test_ride_pose 63 of 63 (no MOUNT row red, so no TR lines), dismount_hillside, saddle_fight, getting_on, n_horse_e2e, valley_saddle, every_script_loads, horse_river. Red:
- **test_getting_down, 3 rows:** `CLOTH :: three bodies lie under him and behind him -- 3, 0.16 m from his seat, 1.72 m from her feet at most`; `FEET :: a step is asked for: the far foot is on the floor before the near one leaves the iron -- the far one lands at tick 36, the near one leaves at 3`; `STILL :: he stays by her until both feet are down, and then he walks -- 0.020 m before, 0.02 m after` (he does stay, but then he does not walk).
- **test_mount_saved_e2e, 1 row:** `SAVE :: up: and goes where he wants -- 0.01 m`: loaded half way up he sits in the saddle ("rides true"), but forward held for 1.5 s moves them 0.01 m. Loaded half way down he walks 4.01 m.
- **test_valley_mounts, 110 of 112:** `SOUND :: she breathes with the gallop, once a stride — 7 breaths`, and PERF, the tick cost on a full box, which is no judgement. (Forward held after getting on: 1.38 m here, green again; it was 0.05 m on 3c6699978.)

STILL is traced on f32b58fe7 (answer to motion-down3): the test sends him into her, he comes down on her other side. SAVE "up" is green on f32b58fe7; its cause here was not traced.

DISMOUNT and HELD of test_ride_pose:
    [PASS] HELD :: mount: something carries him all the way — 0 ticks at most with nothing under him, his soles 0.00 m up then; 0:floor 57:iron 
    [PASS] DISMOUNT :: he goes down by the iron
    [PASS] HELD :: dismount: something carries him all the way — 0 ticks at most with nothing under him, his soles 0.00 m up then; 0:iron 36:floor 
    [PASS] HELD :: planted: beside her with his feet in the air nothing carries him — ["", 0.29941445589066]
    [PASS] DISMOUNT :: in the first frame he still sits: his knee is where it was — 0.17 m before the hip, 0.17 before
    [PASS] DISMOUNT :: his hands are on the saddle until his feet are down — 41 ticks, 0.090 m off at the worst
    [PASS] DISMOUNT :: one foot stands in the iron until the other is on the floor — 33 ticks, 0.064 m off at the worst
    [PASS] DISMOUNT :: no hand reaches out into the air: what lets go falls to his side at once — 2 ticks with a hand up and nothing in it
    [PASS] DISMOUNT :: the descent starts in the saddle — 0.000 m
    [PASS] DISMOUNT :: the hips never jump: at most 5.4 m/s, no step changes by 2 cm — largest step 0.068 m, largest change 0.009 m
    [PASS] DISMOUNT :: it ends standing beside her — hips 0.80 m over the feet (standing 0.84)
    [PASS] DISMOUNT :: dismount_start and dismount_land are emitted

test_getting_down:
    [PASS] SPOT :: there is an open place by the stable -- (16.24188, 2.25, 49.39855)
    [FAIL] CLOTH :: three bodies lie under him and behind him -- 3, 0.16 m from his seat, 1.72 m from her feet at most
    [PASS] FEET :: he stands still: the far foot is on the floor before the near one leaves the iron -- the far one lands at tick 36, the near one leaves at 42
    [PASS] FEET :: his hips do not jump -- longest step 0.067 m
    [PASS] PLANT :: a foot beside the iron is seen -- 1.21 m
    [FAIL] FEET :: a step is asked for: the far foot is on the floor before the near one leaves the iron -- the far one lands at tick 36, the near one leaves at 3
    [FAIL] STILL :: he stays by her until both feet are down, and then he walks -- 0.020 m before, 0.02 m after
    [PASS] ELSE :: no room beside her: he comes down where there is, and stands free -- , plain true, at (0.0, 0.000176, -2.099998)

test_mount_saved_e2e:
    [PASS] START :: a journey begins
    [PASS] SAVE :: up: he is half way -- 0.43
    [PASS] SAVE :: the pause menu's Save Journey writes the journey
    [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
    [PASS] SAVE :: up: the journey goes on
    [PASS] SAVE :: up: he is in the saddle or beside her, whole -- rides true, 0.81 m from her
    [FAIL] SAVE :: up: and goes where he wants -- 0.01 m
    [PASS] SAVE :: down: he is half way -- 0.61
    [PASS] SAVE :: the pause menu's Save Journey writes the journey
    [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
    [PASS] SAVE :: down: the journey goes on
    [PASS] SAVE :: down: he is in the saddle or beside her, whole -- rides false, 1.00 m from her
    [PASS] SAVE :: down: and goes where he wants -- 4.01 m
    [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0

8 pass, 3 not; SCRIPT ERROR lines 0; leaks at exit: test_getting_down, test_getting_on, test_horse_river, test_mount_saved_e2e, test_n_horse_e2e, test_valley_mounts, test_valley_saddle

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_dismount_hillside | PASS | 37 | 2.9 | 2 |
| test_every_script_loads | PASS | 128 | 3.0 | 1 |
| test_getting_down | **red** | 195 | 4.2 | 2 |
| test_getting_on | PASS | 158 | 4.2 | 1 |
| test_horse_river | PASS | 133 | 4.2 | 1 |
| test_mount_saved_e2e | **red** | 323 | 4.7 | 2 |
| test_n_horse_e2e | PASS | 330 | 4.9 | 1 |
| test_ride_pose | PASS | 44 | 3.1 | 1 |
| test_saddle_fight | PASS | 78 | 3.1 | 2 |
| test_valley_mounts | **red** | 267 | 4.5 | 1 |
| test_valley_saddle | PASS | 381 | 4.6 | 1 |

test_getting_down:
```
  [FAIL] CLOTH :: three bodies lie under him and behind him -- 3, 0.16 m from his seat, 1.72 m from her feet at most
  [FAIL] FEET :: a step is asked for: the far foot is on the floor before the near one leaves the iron -- the far one lands at tick 36, the near one leaves at 3
  [FAIL] STILL :: he stays by her until both feet are down, and then he walks -- 0.020 m before, 0.02 m after
```

test_mount_saved_e2e:
```
  [FAIL] SAVE :: up: and goes where he wants -- 0.01 m
```

test_valley_mounts:
```
  [FAIL] SOUND :: she breathes with the gallop, once a stride — 7 breaths
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 122.4 us, idle 3.8 us, live average 207.1 us
```
