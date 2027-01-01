# Result 0101_001338_motion-parley-p4_gt5 (FINAL, 01:41 UTC, by GT5; 4 of 2)
- taken by GT5, 2027-01-01 00:17 UTC
- branch: claude/cloud-z-p4 @ 55760a88; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

**ANSWER: the red PARLEY row is not the roll's. It is red WITHOUT the roll as well (55760a88, seed 15, row "on the path up the camp's men see him (they come)", 0 roused), and it is the dark.**
| seed 15, Jory of Belaeias | with the roll | without the roll (55760a88) |
|---|---|---|
| parley and camp alone, by day | green, 3 roused (001f0c4b) | green, 3 roused |
| the careful fight first, then the same | red, 0 roused (622eedda, GT5's long run) | **red, 0 roused** |

Just before both red rows the game says "The dark hides you. Somebody near would have seen you on a clear day."; it says so in none of the four green runs. The search for the toll-takers takes so long that he comes to the camp by night and in the rain, where the men do not see him at eleven metres: the game's own rule. Cure, in the test: wait for the day before _gate_parley, or ask the row by day only. **Nothing here stands against the roll.**


| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_n_fights_e2e_part_crag | PASS | 282 | 4.7 | 0 | 1 |
| test_n_fights_e2e_part_crag_seed_15 | PASS | 273 | 5.2 | 0 | 1 |
| test_n_fights_e2e_careful_then_crag_seed_15 | **red** (exit 1) | 972 | 5.2 | 0 | 1 |
| test_n_fights_e2e_part_careful | **red** (exit -15) | 29 | 3.3 | 0 | 0 |



### test_n_fights_e2e_part_crag_seed_15: 13 lines
```
< 		j = await _boot("n_fights_1")
> 		j = await _boot("n_fights_1", 15)
  [PASS] PARLEY :: on the path up the camp's men see him (they come) -- 3 roused
    at the lookout: HUD '[@interact] Parley with Jory of Belaeias' -> card 'Jory of Belaeias' (chief Jory of Belaeias), 0 roused, nearest 28.2 m
  [PASS] PARLEY :: at the lookout E opens the chief's card -- HUD '[@interact] Parley with Jory of Belaeias' card 'Jory of Belaeias'
  [PASS] PARLEY :: twelve seconds with the chief's card open: nobody strikes him (no blow begun at him, no health lost) -- card 'Jory of Belaeias' hp 100 -> 100, blows begun at him 0
  [PASS] PARLEY :: while their chief parleys the camp's men keep away (none within 8 m) -- nearest 25.1 m
  [PASS] PARLEY :: card closed, ten seconds at the lookout: the camp keeps to its camp (none within 8 m, no blow) -- nearest 26.3 m, 0 roused, hp 100 -> 100
  [PASS] CAMP :: the camp's card stands at its fire (within 4 m) with its men about (within 15 m) -- card (-38, 166), fire (-38, 166), 3 men within 15 m
  [PASS] CAMP :: they saw him come: at their fire, in the fight, the HUD does not offer the camp -- HUD '', 3 roused, nearest 1.0 m
  [PASS] CAMP :: planted: without the fight's rule its words ("Creep up on the outlaws' camp") stand there
  [PASS] CAMP :: and E opens no card -- card ''
  [PASS] CAMP :: they strike at him -- hp 53 -> 53, 3 roused, nearest 1.7 m
```

### test_n_fights_e2e_careful_then_crag_seed_15: 21 lines
```
< var seed_two := SEED                              # the seed whose road held two toll-takers
> var seed_two := 15                              # the seed whose road held two toll-takers
< 	if only == "crag" or only == "careful":
> 	if only != "":
    TOAST [687.2] Travellers flee down the road to Belorgard: toll-takers with drawn blades.
    toll-takers wait at (-409, -44) on road_16 (688 s)
  [PASS] CAREFUL :: walking the road, two toll-takers wait ahead (seed 15) -- highwaymen
  [PASS] CAREFUL :: E and "Fight them" put the two toll-takers on the road as fighters -- ["wild_0_8_0", "wild_0_8_1"]
  [PASS] CAREFUL :: a careful player wins the fight against two toll-takers and stays on his feet -- 0 left, down false, hp 100
  [PASS] LAWFUL :: no watchman is sent after the traveller the toll-takers set upon -- goal {  }, 3 deeds of self-defence, charges []
  [FAIL] PARLEY :: on the path up the camp's men see him (they come) -- 0 roused
    at the lookout: HUD '[@interact] Parley with Jory of Belaeias' -> card 'Jory of Belaeias' (chief Jory of Belaeias), 0 roused, nearest 25.4 m
  [PASS] PARLEY :: at the lookout E opens the chief's card -- HUD '[@interact] Parley with Jory of Belaeias' card 'Jory of Belaeias'
  [PASS] PARLEY :: twelve seconds with the chief's card open: nobody strikes him (no blow begun at him, no health lost) -- card 'Jory of Belaeias' hp 100 -> 100, blows begun at him 0
  [PASS] PARLEY :: while their chief parleys the camp's men keep away (none within 8 m) -- nearest 24.1 m
  [PASS] PARLEY :: card closed, ten seconds at the lookout: the camp keeps to its camp (none within 8 m, no blow) -- nearest 24.6 m, 0 roused, hp 100 -> 100
  [PASS] CAMP :: the camp's card stands at its fire (within 4 m) with its men about (within 15 m) -- card (-38, 166), fire (-38, 166), 3 men within 15 m
  [PASS] CAMP :: they saw him come: at their fire, in the fight, the HUD does not offer the camp -- HUD '', 3 roused, nearest 1.3 m
  [PASS] CAMP :: planted: without the fight's rule its words ("Creep up on the outlaws' camp") stand there
  [PASS] CAMP :: and E opens no card -- card ''
  [PASS] CAMP :: they strike at him -- hp 84 -> 73, 3 roused, nearest 1.0 m
```

### test_n_fights_e2e_careful_then_crag_seed_15: failing lines
```
  [FAIL] PARLEY :: on the path up the camp's men see him (they come) -- 0 roused
```

### test_n_fights_e2e_part_careful: failing lines
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

```

## Notes
- The part crag is green here without the roll, and with it on 622eedda. **That does not answer the question yet: the red row was seen in seed 15 (chief Jory of Belaeias, after the careful fight), the part alone plays seed 12 (Cedric of Halunmund).** The same part runs now on seed 15 on both sides, by a copy of the test with that one number (rows _seed_15 here and in 0101_001336_motion-pair5-p4_gt5).
- Besides the parts asked, one run more on each side: the careful fight of seed 15 and then, in the same journey, the parley and the camp (row _careful_then_crag_seed_15), since that is the order in which the row was red at GT5 and GT8.
- **Seed 15 (Jory of Belaeias), the parley and the camp alone: green on both sides, 3 roused with the roll (001f0c4b) and without (55760a88).** So it is not the journey, and not the roll by itself. What is left is what comes before: the red row was seen twice after the careful fight in the same journey. That order runs now on both sides.
- The row part_careful, exit -15 after 29 s, was ended by hand once the answer above stood: no verdict. The careful fight of seed 15 without the roll is green in the row _careful_then_crag_seed_15.
