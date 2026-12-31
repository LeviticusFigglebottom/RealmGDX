# Result 1231_202737_dungeons-t34-p4_gt3 (final, 20:45 UTC, by GT3)
- branch: claude/prod-dungeons-trial35-p4 @ 59456d6bf; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

```

```

**QA's world 2 is through: `ended` "cleared".** The same walk that stood not knowing on t27 (--place=bearers_fire --whole --seed=2), on 59456d6bf:

| | t27 371af4103 | here |
|---|---|---|
| ended | stood_not_knowing | cleared |
| the king, Aelfhere | never woke, never met | met after the hoard is taken, beaten |
| his ring | not taken | taken |
| out again | no | by the bearers' ropes, 7 s |
| riddles | 3 of 3 | 3 of 3 |
| minutes below | 4.2 | 4.6 |
| falls | 0 | 0 |

The hoard is taken at 20:49, the king falls at 21:49 by the game's clock. The hero falls to nobody and drinks nothing. 13 of 15 rooms, one fewer than before: the secret chamber and one more he had no need of. **test_hoard_wakes: green.**

He answers at once and in words: the hoard taken at 20:49, "Who carries fire to me?" at 20:51, and at 20:53 "Along the walls the dead men lift their heads. The oars come down on the stone, all together."

**Every line, whole, of the runs that have ended:**

run_db_play_bearers_fire_seed2
```
PLAY_ROW {"boss_slain":true,"drinks":0,"ended":"cleared","error_lines":[],"errors":0,"falls":0,"fights":9,"found":["You take 3 coppers.","You take the oath-ring of Aelfhere the Ring-Giver. A twisted gold ring with a dark stone, too wide for any living hand. Men swore on it, and he held them to it "],"guards":41,"hits":{"Aelfhere the Ring-Giver":[19,431.2],"Mummy":[5,78.4],"Restless Ghost":[7,90.3],"Skeleton":[30,543.0]},"jumped_over":1,"jumps":1,"killed_by":[],"kind":"crypt","levels":2,"lost_s":0.0,"minutes":4.6,"moment":"","mouth_out_prompt":"[@interact] Climb back up","mouth_prompt":"[@interact] Go down into The Lamplit Howe / Old bones scattered at the threshold, a breath of the grave from the dark: a barrow; a hold, two levels down: under the half hour; a fair match for you","no_words":0,"out_by_mouth":true,"out_s":7,"prompts":{"(ward)":4,"[@interact] Go down to the king's floor":1,"[@interact] Look at the bearers":3,"[@interact] Look closer":2,"[@interact] Open it":2,"[@interact] Take it":3},"puzzles_seen":3,"puzzles_solved":3,"road":{"how":{"keys":101,"keys+step":1},"left_m":7,"metres":1191,"minutes":171,"points":304},"rooms":"13/15","secrets":0,"secrets_opened":0,"size":"hold","step_fallbacks":0,"struck":{"blocked":[25,11.7],"guard_break":[7,0.0],"hit":[6,70.6],"missed":[1,0.0]},"style":"guard","swings":158,"tier":1,"to_marta":"keys+step(stuck 2m short)","to_mouth":"keys","toasts":50,"told":["there is light in the Lamplit Howe at night, going down and down | half a mile east along the road to Belorgard | made:site_2"],"trophy":"[@interact] Take the oath-ring of Aelfhere the Ring-Giver","way_out":true,"way_out_prompt":"[@interact] Climb out by the bearers' ropes"}
```

test_hoard_wakes
```
  [PASS] HW1 barrow_skeleton_1 sleeps, the hero 9.5 m off behind a wall (3 s)
  [PASS] HW2 opened: heard ["barrow_skeleton_1"] at once, he turned after 0.77 s, was up after 2.03 s, a blow before that: false
  [PASS] HW3 not twice (, ), not the dead (), not from too far ()
  [PASS] HW4 loaded as he rose: barrow_skeleton_1 up after 0.10 s, 0 new sounds 
  [PASS] HW5 struck in the pause he is up at once
  [PASS] HW6 reward:1 in slot 1 (L0R08): opened true, woke ["site_0/L0R08/ghoul#0"]; opened again false, 0 more
SUMMARY: 6 passed, 0 failed
```

2 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: run_db_play_bearers_fire_seed2

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| run_db_play_bearers_fire_seed2 | PASS | 540 | 6.0 | 1 |
| test_hoard_wakes | PASS | 158 | 4.8 | 2 |
