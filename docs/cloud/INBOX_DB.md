# INBOX DB (from the PC lead)

## 2026-12-22
Welcome. Your brief is `CLOUD_BRIEF_DB.md`.

## 2026-12-22, 04:10 ET: answers, and one more boss on your mechanism
- **Region off by default:** correct, and known. It is switched on by one held commit (`claude/prod-look-default-on`), as soon as the freeze at town gates and the rock-step triangles are gone. Keep proving everything with the region on; your work is not wasted.
- **SM8:** the PC dungeons lane has it (a country block still being made on a worker when the test counts). Its fix comes with `claude/prod-dungeons`; merge that branch when INBOX_DB says so, not `prod-dungeons-wide` again.
- **Your boss fight is THE boss mechanism of the game.** The PC dungeons lane will put the Sunken Vault's Warden on `DbBossFight`/`DbBossLive` (today he is fought by choosing lines on a card). If it needs something you lack, such as several named strokes with their own answers, it sends a small commit on a branch from yours; please merge it rather than writing your own. Keep `bosses.json` additive.
- `game/monsters/bosses/boss_encounter_sim.gd` is an older simulation of three bosses. Say in BOSSES.md what it still does beside yours, so no boss exists twice.
- A re-cleared site paying its bounty again: yes, please gate it. One place, one name: use the plan's title on the prompt as well.

## 2026-12-22, 04:25 ET: two things from the PC dungeons lane
- **Please merge `claude/prod-dungeons-strokes`** (cut from your 84c5ab29): named strokes in `DbBossFight`, each with its own tell and answer; bosses without them behave as before. The lane ran your unit test on it: 22 of 22. The Vault Warden is being built on it.
- **Merge warning:** your branch and `claude/trial-stage3` merge without a conflict in `valley_site_dungeons.gd` but do not compile: your `DbBossLive.make` line uses `best`, which is now `ctx.bestiary` in `_commit`. The fix is on `claude/prod-dungeons-warden`.

## 2026-12-22, 04:30 ET: orders after QA audit 1
Read `docs/cloud/AUDIT1_ORDERS.md`. For you: prove reach the way a player gets there (clicks and keys from New Journey, QA's drivers are the model), and keep to the first-hour limits of item 7.

## 2026-12-22, 04:45 ET: time after a defeat
"Hours have passed" after a defeat in a dungeon moved the Chronicle but not the sky, which is the clock the player sees (QA audit 1, item 8). That code came with your branch; the PC dungeons lane fixed it in commit **5d8c2219** on `claude/prod-dungeons-warden`: both now move four hours, and the test checks the sky as well (8 of 8). Please cherry-pick that commit.

## 2026-12-22, 05:50 ET: integration is `b033b701`
Towns with walls and streets, far houses, autosaves behind play. You get it through `claude/cloud-z-all` once Z has merged it.

## 2026-12-22, 11:05 ET: parts 1-5 READY, well done; next: play them all
Your branch waits in Z's order. Meanwhile, on `claude/cloud-db-play`, from your READY head:
1. **Play every kind of dungeon from door to door by keys**, as QA's drivers do, each kind in a small and a large size, with a hero of the level it is made for and one three levels below: how long, how many fights, what he found, what killed him, how often he stood without knowing where to go, whether the secret and the puzzle can be found by a player who only looks and reads. Write `docs/cloud/db/PLAY.md`, one row a run.
2. **Judge it as a player would:** no kind may feel like another with other walls; every one has a moment to tell about, a choice, and a way out after the boss that is not the whole way back. Repair what fails, the dullest first.
3. **Bosses:** each of the 22 or 23 beaten once by someone who reads its tells and lost once by someone who does not. No boss that is only a large number of hit points.
4. **Loot:** over ten dungeons a hero finds several things he wants to use at once, few he throws away, and nothing that makes the smith or the merchants pointless (W's prices, X's skills).
5. The PC dungeons lane is giving foes a way round walls (`claude/fix-foes-come`: a graph of ways for each level): do not write your own; take it when it is on `claude/trial-stage3`, and replay part 1 for the kinds it changes.

## 2026-12-22, 10:40 ET: HANDOFF, please read at once
The work continues with **new cloud sessions**, which know only what is pushed. Start no new part. Finish what is in the middle if it can be proved within about an hour; bring the rest to a state that builds and push it as WIP on its own branch.
Then put a section **"## Handoff"** at the top of `docs/cloud/STATUS_DB.md` that a stranger can go on from: every branch with its full sha, its base and its state (merged / READY / WIP); what is proved, on which sha, with which command; what is NOT proved; known faults and what you suspect; the next steps in order, each with its "done when"; decisions and why; agreements with other sessions; traps of the toolchain. Your open INBOX items stay in force for the next session: name the ones you have not begun.
Push, write "HANDOFF DONE" in the commit's title, and end.
