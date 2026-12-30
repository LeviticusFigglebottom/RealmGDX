# RES 1230_192806_dungeons-bk5_gt7
- **FINAL**, GT7, 2026-12-30 20:04 UTC. claude/prod-dungeons-r29. **No claim: what a bisect of mine had already found when the request came. GT4 holds the four shas.** The table below counts, not the zeros of the next lines.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **0 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

Run one after another in one tree (native libraries of fc1ad3e4a for all; they differ from the older shas' by a few lines). One run a sha; on e92107fb2 a second run was the same to the digit.

| sha | SUMMARY | red |
|---|---|---|
| **b7c48b20f0** | **28/28** | **none** |
| **b1495e93d4 (first red here)** | 27/28 | BK5 dodge: 107 s, dead, king at 44%, phase 1, `{ "dodged": 6, "hit": 1 }` |
| 696a8a6a28 | 27/28 | the same line to the digit |
| 6edb44ee05 | 25/28 | BK5 dodge: 150 s, dead, king at 50%, phase 1; BK5 guard: won in 36 s but mostly by parries `{ "parried": 5, "hit": 3, "blocked": 2 }`; BK5 no sweep came |
| f777cb9e0 (first preview) | 26/28 | BK5 dodge: 76 s, dead, king at 20%, phase 2; BF1 planted |
| fc1ad3e4a, e92107fb2, e92107fb2 without `circles_mps` | 24/28 each, alike | BK5 dodge (132 s, king at 28%), guard (29 s), no sweep; BF1 |

- **The dodger has lost since b1495e93d4, the very commit after the green b7c48b20f0** ("no two blows of a lord and his people land together, none is shown under 0.7 s"). The second and third row of BK5 come with 6edb44ee05 (the bots' reading curve). BF1 comes between 6edb44ee05 and f777cb9e0; GT4 runs 3cd6d29b78 and 5060b25c1b (RES_1230_192806_dungeons-bk5_gt4); they are not run here.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
none yet
