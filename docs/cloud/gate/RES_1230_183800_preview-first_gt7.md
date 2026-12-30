# RES 1230_183800_preview-first_gt7
- **FINAL**, GT7, 2026-12-30 19:38 UTC. claude/cloud-db-preview f777cb9e0. **Taken by GT7, 18:35 UTC: test_killing_in_the_hall.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **1 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 0 suites.

- **`test_new_journey_entry` does not exist on f777cb9e0** (no file of that name in the tree and no row in the CI list), so nobody can run it. The other seven names are there.
- `test_killing_in_the_hall`: green on f777cb9e0.
- **Not asked for, but it is on this build: `test_db_barrow_king` is red on f777cb9e0, 26 of 28.** Found while looking for the origin of the same red on e92107fb2 (RES_1230_190233_dungeons-z2_gt7). `BK5` the one whose answer is the dodge loses to the king: 76 s, all 5 of his kit used, the king at 20%; the parrying one (29 s) and the guarding one (48 s) win. `BF1` planted: with blows that weigh nothing the stranger falls all the same, so something else in the hall hurts him. One run, played by the test's bots, not by a hand. Since when, I am looking for now.

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_killing_in_the_hall | f777cb9e0 | pass | 774 | 5.2 | 0 |
