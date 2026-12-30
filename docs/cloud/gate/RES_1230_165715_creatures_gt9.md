# Result 1230_165715_creatures_gt9 (complete, by GT9)
- branch: claude/prod-creatures-measure @ 4a8bdeeb; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT9, 16:59 UTC: test_db_bosses_unit, test_measure_fight_a, test_wild_arts.** What is not named here is free.

- **test_db_bosses_unit: 41 of 43, red BU18, two rows of one cause.** Eight entries belong on `tier_rules.crowd.heavy` by what they cost him and are not there: tier 2 giant_scorpion, vrykolakas, bone_coyote, dust_devil; tier 3 vrykolakas, dust_devil; tier 4 vrykolakas, dust_devil. The planted row counts the same difference. The same check was red on this lane's sha of 1230_131701 (GT7) and 1230_132714 (GT11b), there with the lords. Not checked: which commit of the trial brings the eight. The list has to be made anew from the new numbers, if they are kept.

- **test_measure_fight_a, harpy_flock, 8 fights each, seed 7: every hero wins 6 of 8 (new, careless, skilled).** By the number of harpies: against two 9 of 9 won, against three 8 of 9 (careless lost one), against four 1 of 6 (careless, 14 hp left). (Corrected 17:16 UTC: this first said that all losses were against four.) rc 0; the word FAIL before MEASURE is the script's own way to print. All lines whole:
```
fight_log: boot 11515 ms, enc=wild:harpy_flock policies=new,careless,skilled runs=8 seed=7 frames=false
fight_log: open ground at (42.0, 2.25, -72.0), unevenness 0.1
fight_log: RESULT new run 0: win in 22.5 s, hero hp 99, hits 5 (ripostes 2), taken 0 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 1, enemy swings 3
fight_log: RESULT new run 1: win in 32.3 s, hero hp 12, hits 6 (ripostes 3), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 1, enemy swings 9
fight_log: RESULT new run 2: loss in 18.0 s, hero hp 0, hits 8 (ripostes 1), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 12
fight_log: RESULT new run 3: win in 11.3 s, hero hp 65, hits 6 (ripostes 0), taken 2 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 2, enemy swings 6
fight_log: RESULT new run 4: win in 10.4 s, hero hp 50, hits 8 (ripostes 1), taken 3 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 6
fight_log: RESULT new run 5: loss in 15.2 s, hero hp 0, hits 4 (ripostes 1), taken 5 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 1, enemy swings 9
fight_log: RESULT new run 6: win in 7.8 s, hero hp 84, hits 6 (ripostes 1), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 4
fight_log: RESULT new run 7: win in 13.0 s, hero hp 49, hits 8 (ripostes 1), taken 3 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 2, enemy swings 5
fight_log: RESULT careless run 0: win in 6.5 s, hero hp 83, hits 6 (ripostes 2), taken 1 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 2
fight_log: RESULT careless run 1: loss in 14.4 s, hero hp 0, hits 8 (ripostes 1), taken 5 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 9
fight_log: RESULT careless run 2: win in 29.5 s, hero hp 14, hits 11 (ripostes 2), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 4, enemy swings 8
fight_log: RESULT careless run 3: win in 6.7 s, hero hp 72, hits 5 (ripostes 1), taken 1 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 3
fight_log: RESULT careless run 4: win in 8.6 s, hero hp 66, hits 9 (ripostes 2), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 3, enemy swings 5
fight_log: RESULT careless run 5: loss in 12.7 s, hero hp 0, hits 6 (ripostes 1), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 7
fight_log: RESULT careless run 6: win in 8.2 s, hero hp 72, hits 6 (ripostes 1), taken 1 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 3
fight_log: RESULT careless run 7: win in 12.3 s, hero hp 23, hits 9 (ripostes 0), taken 4 (caught mid-swing 1), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 8
fight_log: RESULT skilled run 0: win in 7.5 s, hero hp 99, hits 4 (ripostes 2), taken 0 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 1, enemy swings 2
fight_log: RESULT skilled run 1: win in 33.0 s, hero hp 48, hits 6 (ripostes 1), taken 3 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 3, enemy swings 11
fight_log: RESULT skilled run 2: loss in 17.2 s, hero hp 0, hits 6 (ripostes 1), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 11
fight_log: RESULT skilled run 3: win in 19.3 s, hero hp 67, hits 5 (ripostes 1), taken 2 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 6
fight_log: RESULT skilled run 4: win in 13.0 s, hero hp 81, hits 7 (ripostes 2), taken 1 (caught mid-swing 0), blocks 2, parries 0, guard breaks 0, staggers dealt 2, enemy swings 7
fight_log: RESULT skilled run 5: loss in 15.8 s, hero hp 0, hits 4 (ripostes 1), taken 5 (caught mid-swing 0), blocks 0, parries 0, guard breaks 0, staggers dealt 2, enemy swings 10
fight_log: RESULT skilled run 6: win in 34.4 s, hero hp 31, hits 4 (ripostes 1), taken 4 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 2, enemy swings 10
fight_log: RESULT skilled run 7: win in 31.7 s, hero hp 48, hits 6 (ripostes 3), taken 3 (caught mid-swing 0), blocks 1, parries 0, guard breaks 0, staggers dealt 1, enemy swings 7
FAIL MEASURE wild:harpy_flock new: { "win": 6, "loss": 2 } | win of 2 22s hp99 hit5 took0 swings3; win of 3 32s hp12 hit6 took5 swings9; loss of 4 18s hp0 hit8 took5 swings12; win of 2 11s hp65 hit6 took2 swings6; win of 3 10s hp50 hit8 took3 swings6; loss of 4 15s hp0 hit4 took5 swings9; win of 2 8s hp84 hit6 took1 swings4; win of 3 13s hp49 hit8 took3 swings5
FAIL MEASURE wild:harpy_flock careless: { "win": 6, "loss": 2 } | win of 2 6s hp83 hit6 took1 swings2; loss of 3 14s hp0 hit8 took5 swings9; win of 4 30s hp14 hit11 took5 swings8; win of 2 7s hp72 hit5 took1 swings3; win of 3 9s hp66 hit9 took2 swings5; loss of 4 13s hp0 hit6 took5 swings7; win of 2 8s hp72 hit6 took1 swings3; win of 3 12s hp23 hit9 took4 swings8
FAIL MEASURE wild:harpy_flock skilled: { "win": 6, "loss": 2 } | win of 2 8s hp99 hit4 took0 swings2; win of 3 33s hp48 hit6 took3 swings11; loss of 4 17s hp0 hit6 took5 swings11; win of 2 19s hp67 hit5 took2 swings6; win of 3 13s hp81 hit7 took1 swings7; loss of 4 16s hp0 hit4 took5 swings10; win of 2 34s hp31 hit4 took4 swings10; win of 3 32s hp48 hit6 took3 swings7
```
- **test_wild_arts: green (78 s).** Its lines:
```
ok   WA1 from 45 m it calls and is not seen to (4 in 45 s)
ok   WA1 at 20 m it stands up and beckons, and does not come
ok   WA1 at 5 m it is on him
ok   WA1 by day it is silent
ok   WA1 planted: without its art it comes at 12 m like any other
ok   WA2 hard pressed they throw it, once, and it lies 9 s
ok   WA2 whom the smoke hides cannot be locked on
ok   WA2 one of them comes round behind him (6.1 s of nine at his back, 2.24 rad off his facing; from him: )
ok   WA2 in the rain there is none
ok   WA2 planted: the same band without its art hides nobody and is less at his back (0.0 s against 6.1)
ok   WA3 he goes to the doors and knocks once at each, round the house too: [(36.69989, 0.0, -0.010376), (46.96277, 0.0, 0.265717)]
ok   WA3 where nobody is in he does not knock
ok   WA3 by day he lies at home
ok   WA3 and knocks no more
ok   WA4 one touch of water: it is gone
ok   WA4 one touch of crush: it stands
ok   WA4 the rain that comes over it ends it
ok   WA3 a house is asked by the hours its people keep
ok   WA6 it is spoken of when it is light
ok   WA6 and then somebody does: You heard it too, then. Once. My mother counted under her breath, waiting for the second. Just past the last houses east, off the road.
ok   WA6 planted: without its own words it is told like anything else
ok   WA5 bone_coyote: calls is spoken of and heard
ok   WA5 bone_coyote has the clip for it
ok   WA5 charcoal_outlaws: smoke is spoken of and heard
ok   WA5 charcoal_outlaws has the clip for it
ok   WA5 vrykolakas: knocks is spoken of and heard
ok   WA5 vrykolakas has the clip for it
ok   WA5 dust_devil: undone_by is spoken of
ok   WA5 dust_devil has the clip for it
ok   WA7 the dead man is alone in his crypt, the coyotes are two at most { "bone_coyote": 2, "vrykolakas": 1 }
ok   WA7 a snatcher is weaker than a griffin and as quick (life, blow, pace [70.0, 17.0, 2.4] against [130.0, 21.0, 2.4])
ok   WA7 planted: without her own row she would have a griffin's life (130)
WILD ARTS: PASS (32 passed, 0 failed)
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_db_bosses_unit | 4a8bdeeb | **FAIL** rc=1 | 84 | 3.2 | 0 |
| test_measure_fight_a [--fixed-fps 60] | 4a8bdeeb | pass | 697 | 4.8 | 0 |
| test_wild_arts | 4a8bdeeb | pass | 78 | 3.2 | 0 |

**test_db_bosses_unit** @ 4a8bdeeb (rc=1, 84 s)
```
  [FAIL] BU18 the list of the heavy at each tier is what the sums say: by what they cost him, not by name ["2 -giant_scorpion", "2 -vrykolakas", "2 -bone_coyote", "2 -dust_devil", "3 -vrykolakas", "3 -dust_devil", "4 -vrykolakas", "4 -dust_devil"]
  [FAIL] BU18 planted: one missing and one too many are told
SUMMARY: 41/43 PASS, 2 FAIL
```
