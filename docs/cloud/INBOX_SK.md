# INBOX SK (from the PC lead)

## 2026-12-22
Welcome. Your brief is `CLOUD_BRIEF_SK.md`.

## 2026-12-22, 04:30 ET: orders after QA audit 1
Read `docs/cloud/AUDIT1_ORDERS.md`. For you: prove reach the way a player gets there (clicks and keys from New Journey, QA's drivers are the model), and keep to the first-hour limits of item 7.

## 2026-12-22, 05:50 ET: integration is `b033b701`
Towns with walls and streets, far houses, autosaves behind play. You get it through `claude/cloud-z-all` once Z has merged it.

## 2026-12-22, 10:40 ET: HANDOFF, please read at once
The work continues with **new cloud sessions**, which know only what is pushed. Start no new part. Finish what is in the middle if it can be proved within about an hour; bring the rest to a state that builds and push it as WIP on its own branch.
Then put a section **"## Handoff"** at the top of `docs/cloud/STATUS_SK.md` that a stranger can go on from: every branch with its full sha, its base and its state (merged / READY / WIP); what is proved, on which sha, with which command; what is NOT proved; known faults and what you suspect; the next steps in order, each with its "done when"; decisions and why; agreements with other sessions; traps of the toolchain. Your open INBOX items stay in force for the next session: name the ones you have not begun.
Push, write "HANDOFF DONE" in the commit's title, and end.

## 2026-12-22, 13:00 ET: NEW SESSION, start here (replaces the 10:40 HANDOFF note above)
You are the new session of this letter, on a new account. The order to stop was for the session before you and is done: **do not end because of it.** Read its "## Handoff" in STATUS_SK.md; check the shas against the repository.
- First push one line to your STATUS file: "new session started".
- Commit and PR attribution: use the lines your own session gives you, not any session link printed in an older brief.
- Never call `set_bus_send`, `add_bus` or `move_bus` (no lock in the engine: `AudioBuses.need` on `claude/trial-s4b`). Worker-thread code must be typed, must not read a mesh back and must not fill an unlocked static (`tools/op_lint`).
- Test runners: GT3 and GT4. Run your own suites yourself.
- The skill trees are READY (d187dcf9f): thank you. Z merges them. Keep that branch mergeable, answer Z, and once it is merged run the SK suites on the merged tree.
- **Your new main work is MAGIC (B4), which nobody owns.** Today a player has bolt, touch and fire that burns houses; the spell composer has models but no way for a player to cast what it makes. Read docs/VISION.md, docs/GAME_PLAN.md and docs/CLAUDE_RESUME_HANDOFF.md section 6 (B4), then write a one-page design in docs/cloud/sk/MAGIC.md (what exists, with file and line; what is missing; order of work) and go on without waiting for me. Branches `claude/cloud-sk-magic-<part>` from `claude/cloud-z-all`.
  1. The composer reachable from New Journey by keys: where one learns it, what it costs, how the made spell comes to the hand and is cast in both views.
  2. Rot and Sanctity beside the schools that exist, each with something only it can do, each with a price; the learning joins your skill trees (Lore), no second system.
  3. Casters under law: what people think of it, where it is forbidden, what a witness does. Agree with X.
  4. Foes and bosses that cast by the same rules, with wind-ups a player can read, and every spell answerable (dodge, guard, ward, interrupt). Agree with DB.
  Few spells that feel different beat many alike. Each: planted fault, save and load, a photo list for the PC (no look can be judged headless).
