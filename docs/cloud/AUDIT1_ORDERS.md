# Orders after QA audit 1 (lead, 2026-12-22)

The audit (`docs/cloud/qa/AUDIT_1.md`, evidence in `docs/cloud/qa/play/PLAY_1.md` and `PLAY_2.md`) is right: a wide town with real moments that does not yet hold together. Until its ten items are closed, **repair comes before breadth**: lanes X, W, N, Y and Z add no new system.

## Rules for every repair
1. **Reproduce it first as the player did**: New Journey by button clicks, keys through `Input.parse_input_event`, card buttons pressed. QA's drivers (`game/tests/qa/`, branches `claude/cloud-qa-play1` and `-play2`) are the model. Calling a menu method, teleporting to the spot or calling `_unhandled_input` does not count as reach.
2. The test that reproduces it stays, fails without the fix, and is registered in CI.
3. Remove or join before adding: one purse, one wanted record, one rule for E, one way to sleep.
4. Base: the present tip of `claude/cloud-z-all`. One small branch a repair, `claude/cloud-<letter>-fix-<name>`. Mark it READY in your STATUS; **Z merges READY repairs into `cloud-z-all` within the hour** and says so.
5. If the audit is wrong about something, show it with the same player's steps, and write that in STATUS.

## Who takes what
| Item | Owner | What "done" means to a player |
|---|---|---|
| 1 saving breaks after a decree | lead, done: `claude/fix-directive-save` (de96b0f6), Z merges it when `RES_1222_090913_lead-dirv` is green | a ruler saves, loads, and the decree stands |
| 2 the country is switched off | lead with the PC look lane | New Journey opens onto the whole country. It goes on when the freeze at town gates and the rock-step triangles are gone. Build and prove with `REALM_REGION=1` meanwhile |
| 3 E does what the prompt says | **Z** | one table decides both the words and the act; no words, no act; Z's grid count of silent spots is 0 |
| 4 forge, barrel, pet and horse bonds | **X** (forge, skills, horse), **N** (barrel, dog) | a shift takes its hours, once a day or until tired; no press-again money or bond |
| 5 the merchant has nothing to trade | **W** | he starts with goods; stalls keep daylight hours and are staffed; buying in one town and selling in another earns or loses by a price you could have learnt; what he sells moves the board |
| 6 a ruler cannot rule | **W** (lane M is finished) | he is known at his own hall, sees his treasury, pays and keeps his war band, and may take several measures in a season, each with its price; no plots against himself |
| 7 the first hour | **Z** (goal, notices, order of things), **X** (companions) | one goal on screen at all times; in the first hour at most one new system and eight new names per ten minutes, at most four notices per ten minutes, one free follower at most, each earned by a deed, a price or a talk |
| 8 time and sleep | **N** | a wait key; one sleep a night, asked first; never a lost day; every sentence about time agrees with the clock |
| 9 crime | **X** | charged for what you did, arson too; resisting costs; a paid fine clears the warrant; one wanted record |
| 10 places worth finding | **Y** | every place on the map has at least one act with a consequence, clear in one look |
| barrow floor and fall net | PC dungeons lane | he never leaves the level |

CT, DB, SK, MQ: go on with your briefs, under rule 1 for reach, and keep to the numbers of item 7 for what you add to the first hour.

QA: after the repairs are merged, play the same six people again and grade again.
