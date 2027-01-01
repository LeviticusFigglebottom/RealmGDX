# Result 0101_001338_motion-parley-p4_gt5 (partial, 01:02 UTC, by GT5; 2 of 2)
- taken by GT5, 2027-01-01 00:17 UTC
- branch: claude/cloud-z-p4 @ 55760a88; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_n_fights_e2e_part_crag | PASS | 282 | 4.7 | 0 | 1 |
| test_n_fights_e2e_part_crag_seed_15 | PASS | 273 | 5.2 | 0 | 1 |

Still to come: test_n_fights_e2e_part_careful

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

## Notes
- The part crag is green here without the roll, and with it on 622eedda. **That does not answer the question yet: the red row was seen in seed 15 (chief Jory of Belaeias, after the careful fight), the part alone plays seed 12 (Cedric of Halunmund).** The same part runs now on seed 15 on both sides, by a copy of the test with that one number (rows _seed_15 here and in 0101_001336_motion-pair5-p4_gt5).
- Besides the parts asked, one run more on each side: the careful fight of seed 15 and then, in the same journey, the parley and the camp (row _careful_then_crag_seed_15), since that is the order in which the row was red at GT5 and GT8.
- **Seed 15 (Jory of Belaeias), the parley and the camp alone: green on both sides, 3 roused with the roll (001f0c4b) and without (55760a88).** So it is not the journey, and not the roll by itself. What is left is what comes before: the red row was seen twice after the careful fight in the same journey. That order runs now on both sides.
