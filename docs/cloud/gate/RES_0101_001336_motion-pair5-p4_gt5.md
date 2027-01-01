# Result 0101_001336_motion-pair5-p4_gt5 (FINAL, 02:20 UTC, by GT5; 10 of 7)
- taken by GT5, 2027-01-01 00:17 UTC
- branch: claude/prod-motion-trial-p4 @ 001f0c4b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_roll_held | PASS | 150 | 3.4 | 0 | 0 |
| test_roll_cloak | PASS | 78 | 3.4 | 0 | 0 |
| test_roll_key | PASS | 217 | 4.5 | 0 | 0 |
| test_dodge_feet | PASS | 107 | 3.3 | 0 | 0 |
| test_n_fights_e2e_part_crag | PASS | 268 | 4.8 | 0 | 1 |
| test_n_fights_e2e_part_crag_seed_15 | PASS | 285 | 5.1 | 0 | 1 |
| test_n_fights_e2e_part_careful | PASS | 2349 | 5.5 | 0 | 1 |
| test_n_fights_e2e_careful_then_crag_seed_15 | **red** (exit 143) | 1479 | 5.4 | 0 | 0 |
| test_n_fights_e2e_careful_then_crag_seed_15_four_tries | **red** (exit 143) | 827 | 5.3 | 0 | 0 |
| test_n_fights_e2e_part_fall | **red** (exit 1) | 2340 | 5.5 | 0 | 1 |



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
  [PASS] CAMP :: they saw him come: at their fire, in the fight, the HUD does not offer the camp -- HUD '', 3 roused, nearest 0.6 m
  [PASS] CAMP :: planted: without the fight's rule its words ("Creep up on the outlaws' camp") stand there
  [PASS] CAMP :: and E opens no card -- card ''
  [PASS] CAMP :: they strike at him -- hp 66 -> 66, 3 roused, nearest 1.3 m
```

### test_n_fights_e2e_careful_then_crag_seed_15: 6 lines
```
< var seed_two := SEED                              # the seed whose road held two toll-takers
> var seed_two := 15                              # the seed whose road held two toll-takers
< 	if only == "crag" or only == "careful":
> 	if only != "":
    seed 15: no two toll-takers on the road
    seed 12: no two toll-takers on the road
```

### test_n_fights_e2e_careful_then_crag_seed_15: failing lines
```
ValleyWorld arrival: a plant stands at (-407.73, 27.50, -355.62); set down beside it at (-408.38, 27.61, -355.25)
ValleyWorld arrival: a plant stands at (-407.78, 27.50, -355.67); set down beside it at (-408.16, 27.61, -355.02)
ValleyWorld arrival: a plant stands at (-407.83, 27.50, -355.71); set down beside it at (-408.21, 27.61, -355.06)
ValleyWorld arrival: a plant stands at (-407.88, 27.51, -355.76); set down beside it at (-408.26, 27.61, -355.11)
ValleyWorld arrival: a plant stands at (-407.93, 27.51, -355.80); set down beside it at (-408.30, 27.61, -355.15)
ValleyWorld arrival: a plant stands at (-407.98, 27.51, -355.85); set down beside it at (-408.35, 27.61, -355.20)
ValleyWorld arrival: a plant stands at (-408.03, 27.52, -355.89); set down beside it at (-408.40, 27.62, -355.24)
ValleyWorld arrival: a plant stands at (-408.08, 27.52, -355.94); set down beside it at (-408.45, 27.62, -355.29)
ValleyWorld arrival: a plant stands at (-408.13, 27.52, -355.98); set down beside it at (-408.50, 27.62, -355.33)
ValleyWorld arrival: a plant stands at (-408.18, 27.53, -356.03); set down beside it at (-408.18, 27.58, -355.28)
    TOAST [1345.2] Tap, tap, tap, behind you, for longer than so short a name should take.
    TOAST [1387.7] The birds fly high again. It will clear soon.
    TOAST [1406.6] Found: The mausoleum row
    TOAST [1410.8] There is a roof to the south, some 100 metres off, with walls round it. It would keep this off you. That is the mausoleum row.
Terminated
```

### test_n_fights_e2e_careful_then_crag_seed_15_four_tries: 8 lines
```
< 	if only == "crag" or only == "careful":
> 	if only != "":
< 	var order: Array[int] = [seed_two]
< 	for sd: int in [SEED] + CHIEF_SEEDS:
> 	var order: Array[int] = [15, 15, 15, 15]
> 	for sd: int in []:
    TOAST [619.6] Travellers flee down the road to Belorgard: toll-takers with drawn blades.
    seed 15: no two toll-takers on the road
```

### test_n_fights_e2e_careful_then_crag_seed_15_four_tries: failing lines
```
ValleyWorld arrival: a plant stands at (-275.69, 18.70, 15.87); set down beside it at (-274.94, 18.78, 15.87)
ValleyWorld arrival: a plant stands at (-275.76, 18.69, 15.87); set down beside it at (-275.01, 18.76, 15.87)
ValleyWorld arrival: a plant stands at (-275.82, 18.68, 15.87); set down beside it at (-275.07, 18.75, 15.87)
ValleyWorld arrival: a plant stands at (-275.89, 18.67, 15.87); set down beside it at (-275.14, 18.74, 15.87)
ValleyWorld arrival: a plant stands at (-275.96, 18.66, 15.87); set down beside it at (-275.21, 18.73, 15.87)
ValleyWorld arrival: a plant stands at (-276.02, 18.65, 15.87); set down beside it at (-275.27, 18.72, 15.87)
ValleyWorld arrival: a plant stands at (-276.09, 18.64, 15.87); set down beside it at (-275.34, 18.71, 15.87)
ValleyWorld arrival: a plant stands at (-276.16, 18.62, 15.87); set down beside it at (-275.41, 18.70, 15.87)
    TOAST [736.2] Cedric of Draumar is asking for you: outside the Flagon.
    TOAST [742.2] A grey curtain of rain hangs over the mixed forest ahead.
    TOAST [746.5] Found: The scarecrows' wedding
    TOAST [751.5] The road ahead is churned to mud where it goes through the mixed forest. It should be firm again in three days.
    TOAST [761.8] The birds have gone to ground, and the cloud piles up. Thunder by evening.
    TOAST [763.3] Your scouting improves: level 5.
Terminated
```

### test_n_fights_e2e_part_fall: failing lines
```
  [FAIL] FALL :: toll-takers wait on the road in the second journey
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

## Notes
- The run _careful_then_crag_seed_15 was ended by hand after 25 minutes, **no verdict (exit -15 is that hand):** begun at seed 15 it met no two toll-takers there this time and went on to the other seeds. So seed 15 does not always have them. Again with up to four tries at seed 15 (row _four_tries). The part careful by itself is green, 2,349 s.
- **The open question is answered in RES_0101_001338_motion-parley-p4_gt5: the PARLEY row is red without the roll too; it is night when he gets there.** The run _four_tries was dropped for that. careful, crag and crag on seed 15 are green here; the part fall is to come.
- **The part fall: no fight, so no verdict on the roll.** Its one red row is the test's own search, 'toll-takers wait on the road in the second journey': in 39 minutes none met him in seeds 12 to 15. GT8 had the same part green on the pair before (39c5f903, 444 s). careful and crag, where there are fights, are green here. FINAL.
