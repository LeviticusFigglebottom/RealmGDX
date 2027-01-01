# Result 0101_090018_quests-fg-base_gt4 (FINAL)
- branch: claude/cloud-db-heard; run on 5d4dc371; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**The answer before the run: yes, GL0 is older than e871b9b6.** The function (`ValleyHamlets.guided`) is the same on 5d4dc371, a3292b54da and e871b9b6, and the rows were red before on 7d644c98 and 81cc0420. **And the cure is proven on the build's sha: a3292b54da with only valley_hamlets.gd of MQ's 6c2de967aa (5 lines in, 2 out) has all six GL0 rows green** (GT4, 0101_083644_quests-abc). The run on 5d4dc371 is next.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_free_goal | - | RED (exit 6) | 418 | 6.5 | 0 | 2 | 5d4dc371 |

test_free_goal, the failing lines:
```
FAIL GL0 at (8.0, 12.0) the villages' own words stand  [["", "Find work in town: the notice board by the market cross, or ask at the Flagon."]]
FAIL GL0 and the compass is theirs  [[(-16.0, 0.0, -10.8125), (inf, inf, inf)]]
FAIL GL0 at (-48.0, -348.0) the villages' own words stand  [["", "Quenuven lies north of here. Ask there for work."]]
FAIL GL0 and the compass is theirs  [[(-80.0, 21.76198, -580.0), (inf, inf, inf)]]
FAIL GL0 at (-80.0, -580.0) the villages' own words stand  [["", "Quenuven has work for willing hands, at The Lantern and Rope: Ask for an odd job (an hour\'s carrying)."]]
FAIL GL0 and the compass is theirs  [[(-79.63432, 23.75, -592.4124), (inf, inf, inf)]]
```
