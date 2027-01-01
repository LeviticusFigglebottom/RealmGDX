# Result 0101_001336_motion-pair5-p4_gt5 (partial, 01:24 UTC, by GT5; 7 of 7)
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

Still to come: test_n_fights_e2e_part_fall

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
