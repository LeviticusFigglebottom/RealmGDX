# Result 1231_193338_dungeons-t27-p4_gt3 (final, 20:08 UTC, by GT3)
- branch: claude/prod-dungeons-trial27-p4 @ 371af4103; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**test_db_barrow_e2e --style=name: 12 of 12**, BN3 with it. test_db_barrow_king runs on t28 instead (RES_1231_194017_dungeons-t28-p4_gt3), as you ask there.

**QA's world 2, --place=bearers_fire --whole --seed=2: it ends `stood_not_knowing` again** (PLAY_ROW below), 14 of 15 rooms, all three riddles solved, health 100, no fall. What the log shows already:
- **The king is never fought.** "Aelfhere the Ring-Giver" stands 30 m off at the end; the hero was in "The king's hall" at 20:47 and took the mound-king's grave-hoard there at 20:54, with the king alive.
- The last room seen is "The bearers' hoard" (21:23), then the silver locket, one more skeleton, and nothing more is known to him.
- Frames of 1.9 to 2.8 s stand in the log every few seconds down there (HITCH lines; two other jobs beside, 4 cores: numbers, no verdict).

**The room not seen is L1R05, the secret chamber ("name": secret, depth 11), and nothing else is shut to him.** Every other room of the level is seen and reached whole; all three locks are open, all three riddles solved. Both clues to it (clue:sec0:plan, clue:sec0:tell) were read; `secrets_opened` is empty. So 14 of 15 is no fault: the bot does not search the wall.

**Why he "stands not knowing" is the king, and there are two causes, one of the game and one of the tool:**
1. **The king never wakes, though the hero is in his hall** (L1R03, all 5,060 cells of it reached). `engaged` false, awake false, 410 of 410 health, in his seat at voxel (560, 33, 79). In this hall he sits still by `LordEvent.holds` until somebody comes within `arrival.near` of the seat (9 m unless the hall says otherwise). The hero took the grave-hoard some 15 to 20 m from him (from the ten-minute marks, not to the metre), and left. **So a player too can empty the king's hoard, and go, without the king lifting his head.** If that is not meant, taking the hoard should wake him, whatever the distance.
2. **The tool does not go to him:** he sits 9 voxels above the floor (home at y 24, seat at y 33). `_seek_foe` asks whether the cell under his feet is in the flood of cells one can walk to, and the seat is not, so he is passed over and the walk ends. It should take the nearest reached cell to him, as `_near_key` does for the stairs.

(The probe's walk ended the same as the first: same rooms, same end. By reading the code and the state; no cure was tried.)

**Every line, whole, of the runs that have ended:**

MY_COPY_run_db_play_probe
```
PLAY_ROW {"boss_slain":false,"drinks":0,"ended":"stood_not_knowing","error_lines":[],"errors":0,"falls":0,"fights":10,"found":["You take 3 coppers.","You take A silver locket with a lock of hair, 4 coppers. Matron Edyth Barrow in Belorgard would want this back."],"guards":38,"hits":{"Mummy":[5,76.0],"Restless Ghost":[7,92.3],"Skeleton":[34,619.8]},"jumped_over":1,"jumps":1,"killed_by":[],"kind":"crypt","left_standing":["Aelfhere the Ring-Giver 30 m off"],"levels":2,"lost_s":0.0,"minutes":4.1,"moment":"","mouth_prompt":"[@interact] Go down into The Lamplit Howe / Old bones scattered at the threshold, a breath of the grave from the dark: a barrow; a hold, two levels down: under the half hour; a fair match for you","no_words":0,"out_by_mouth":false,"prompts":{"[@interact] Go down to the king's floor":1,"[@interact] Look at the bearers":3,"[@interact] Look closer":3,"[@interact] Open it":3,"[@interact] Take it":3},"puzzles_seen":3,"puzzles_solved":3,"road":{"how":{"keys":101,"keys+step":1},"left_m":7,"metres":1192,"minutes":170,"points":304},"rooms":"14/15","secrets":0,"secrets_opened":0,"size":"hold","step_fallbacks":0,"struck":{"blocked":[28,13.9],"guard_break":[7,0.0],"hit":[2,17.8]},"style":"guard","swings":134,"tier":1,"to_marta":"keys+step(stuck 2m short)","to_mouth":"keys","toasts":39,"told":["there is light in the Lamplit Howe at night, going down and down | half a mile east along the road to Belorgard | made:site_2"],"way_out":false}
```

run_db_play_bearers_fire_seed2
```
PLAY_ROW {"boss_slain":false,"drinks":0,"ended":"stood_not_knowing","error_lines":[],"errors":0,"falls":0,"fights":9,"found":["You take 3 coppers.","You take A silver locket with a lock of hair, 4 coppers. Matron Edyth Barrow in Belorgard would want this back."],"guards":45,"hits":{"Mummy":[5,78.4],"Restless Ghost":[7,90.3],"Skeleton":[34,617.0]},"jumped_over":1,"jumps":1,"killed_by":[],"kind":"crypt","left_standing":["Aelfhere the Ring-Giver 30 m off"],"levels":2,"lost_s":0.0,"minutes":4.2,"moment":"","mouth_prompt":"[@interact] Go down into The Lamplit Howe / Old bones scattered at the threshold, a breath of the grave from the dark: a barrow; a hold, two levels down: under the half hour; a fair match for you","no_words":0,"out_by_mouth":false,"prompts":{"[@interact] Go down to the king's floor":1,"[@interact] Look at the bearers":3,"[@interact] Look closer":3,"[@interact] Open it":3,"[@interact] Take it":3},"puzzles_seen":3,"puzzles_solved":3,"road":{"how":{"keys":101,"keys+step":1},"left_m":7,"metres":1192,"minutes":171,"points":304},"rooms":"14/15","secrets":0,"secrets_opened":0,"size":"hold","step_fallbacks":0,"struck":{"blocked":[32,15.8],"guard_break":[8,0.0],"hit":[2,17.8]},"style":"guard","swings":151,"tier":1,"to_marta":"keys+step(stuck 2m short)","to_mouth":"keys","toasts":39,"told":["there is light in the Lamplit Howe at night, going down and down | half a mile east along the road to Belorgard | made:site_2"],"way_out":false}
```

test_db_barrow_e2e_style_name
```
  [PASS] BE0 the road's first question is answered by its key, and he can go
  [PASS] BE1 at the barrow's mouth the HUD says what the key does -- [@interact] Go down into Hollowbone Barrow, by keys, keys
  [PASS] BE1 down in the barrow; Eadwulf Under-Lord sits in its hall
  [SKIP] BE1 the colours of what hangs in the barrow: nothing is drawn without a window
  [PASS] BN0 who has not read his name cannot speak it
  [PASS] BE2 in the room before his hall E reads what lies there -- [@interact] Read a grave-warden's tally, wrapped in oilcloth (0.6 m from it, learnt true)
  [PASS] BF1 planted: four metres from it there are no such words, and BE2 would fail
  [PASS] BE3 he keeps his seat until the hero stands in his hall, and then he rises
  [PASS] BE3 the HUD has his name and his words -- Eadwulf Under-Lord rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?" You reme
  [PASS] BN1 whoever has read his name may say it, from the moment he has risen -- ["record", "end:rest"]
  [PASS] BN2 the HUD offers it by those words, and E says it with the king still upon him -- [@interact] Speak his name and lay him to rest, health 90, he had 330
  [PASS] BN3 he is laid to rest, and that is what the save knows -- { "locks_opened": [], "secrets_opened": [], "oneways_opened": [], "traps_sprung": ["drop:0", "drop:1", "web:0", "web:2"], "rewards_looted": ["hero_room"], "packs_slain": ["0/hero_room/draugr"], "shortcut_opened": 0, "boss_slain": 0, "cleared": 0, "boss_end": ["rest"] }
  [PASS] BN4 what was his stays with him
    what the screen said: You speak his name, Eadwulf, and the names of his fathers. He sits back down in the high seat and is still. You leave his grave-gold where it lies.
SUMMARY: 12/12 PASS, 0 FAIL
```

3 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: MY_COPY_run_db_play_probe, run_db_play_bearers_fire_seed2

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| MY_COPY_run_db_play_probe | PASS | 548 | 5.9 | 1 |
| run_db_play_bearers_fire_seed2 | PASS | 533 | 6.1 | 1 |
| test_db_barrow_e2e_style_name | PASS | 134 | 4.6 | 1 |
