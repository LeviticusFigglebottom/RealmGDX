# Result 0101_090018_quests-fg-base_gt4 (part, 09:02 UTC, 1 to come)
- branch: claude/cloud-db-heard; run on 5d4dc371; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 0 pass, 0 not green; SCRIPT ERROR 0

**The answer before the run: yes, GL0 is older than e871b9b6.** The function (`ValleyHamlets.guided`) is the same on 5d4dc371, a3292b54da and e871b9b6, and the rows were red before on 7d644c98 and 81cc0420. **And the cure is proven on the build's sha: a3292b54da with only valley_hamlets.gd of MQ's 6c2de967aa (5 lines in, 2 out) has all six GL0 rows green** (GT4, 0101_083644_quests-abc). The run on 5d4dc371 is next.


To come: test_free_goal
