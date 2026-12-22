# STATUS QA (independent auditor)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| 0. Base + toolchain | `claude/cloud-qa-audit` | `9e0f9493` | `cloud-u-all` f97d0ee9 + `cloud-z-all` fb72922f + `overhaul-integration` ae62fb98, clean merge | Linux toolchain OK (Godot 4.8-beta5, 3 .so built, import 0, native smoke OK) | - |
| 1. Reach map | `claude/cloud-hub` | see log | done (code trace; 101 systems: 49 good, 31 need work, 13 unreachable, 8 missing) | read-only | - |
| 2a. Players: first-timer, explorer, fighter | `claude/cloud-qa-play1` | `d90991fe` | done (fighter has no 30 h sample: re-run stopped for time) | 0 SCRIPT ERROR in final runs | frame freezes 15-54 s out of town (headless, shared CPU); Flagon forecourt barrel vs rest; barrow floor |
| 2b. Players: trader, lord, chaos-maker | `claude/cloud-qa-play2` | `5e09de43` | done (trader2 crafting driver written, not run) | 0 SCRIPT ERROR | what town stands around the waystone after "You reach Zanigard." |
| 3-5. Density, quality, progress | `claude/cloud-hub` | see log | done (`qa/QUALITY.md`, `qa/PROGRESS.md`) | theme 0 (vs 12,949 baseline), input 0, save_audit OK, config_reach 0, l10n 0 | - |
| 6. AUDIT_1 | `claude/cloud-hub` | see log | done; findings copied to INBOX_Z/M/X/N/W/Y/K/U/R | - | list in AUDIT_1 "What the PC must look at" |

**For the lead (QA does not write INBOX.md):** decide the region default (`valley_world.gd:222`, `REALM_REGION`);
merge or cut the unmerged CT/DB/MQ/SK/S/L work; cut the Wave 5 pillar sims; **public repository: the owner's personal
profile path is in 262 tracked files, decompiled code and `reference/` mp3s have unsettled licences (`qa/QUALITY.md` A5).**

## Log

- **2026-12-22 07:30 UTC:** QA started (no earlier STATUS_QA). INBOX_QA read (welcome only). Base branch made and pushed; toolchain built in 10 min, no errors.
- **07:50 UTC:** four parts started in parallel (reach map, two player drivers in their own worktrees, quality + lane progress).
- **08:10-08:50 UTC:** all parts back. Verified by reading code: the DIRV save break (`save_game.gd:822` has no DIRV row; `chronicle/src/save.cpp:251` writes it), the forge shift with no cap or clock (`living_valley.gd:3054-3060`), `REALM_REGION` gating the region (`valley_world.gd:222`), `action_cast_composed` with no player caller. `docs/cloud/qa/AUDIT_1.md` written; findings copied to nine lane inboxes.
- Drivers' honesty: play2 walks by standing the body along a line (passes walls); play1 walks by held W with camera turned, stepping only when stuck 4 s (3 and 19 times); play1 drove the wizard by menu calls, play2 by button clicks. Not reached by anyone: sieges, war, plots, road encounter scenes, lock-up, fence, death/permadeath, F9 in play1, crafting an item.
- Next round: when `cloud-z-all` or `overhaul-integration` moves by much (at most every 4 h): re-run the six drivers on the merged tree, re-check AUDIT_1's ten, run the trader2 crafting driver and the fighter's 30 h.
- **09:00 UTC:** round 2 started: trader crafting/land, lord war-first and plots, chaos loan default/lock-up/fence/death (play2, after merging cloud-z-all 7e1c3003); fighter to 30 h and minimal repros of AUDIT_1 #3/#4/#8/#10 plus F9 (play1, same base as round 1).
- **10:00 UTC:** INBOX_QA read: lead's `AUDIT1_ORDERS.md` (repairs before breadth; QA replays the six once Z reports the repairs merged). Round 2 done (play1 `ec16432b`, play2 `9a32d24b`); `AUDIT_1.md` gains a Round 2 section. **For the lead: AUDIT_1 #10's barrow floor is refuted (QA's driver stepped through the wall; keys alone hold), so the PC dungeons lane's row can go; #8's lost day is caused by defeat moving the Chronicle and not the sky (`valley_defeat.gd:138`), not by a 23:5x sleep; #7's first hour is too full, not empty (21 toasts, 126 names in 60 min).** New: a failed F9 deletes the war band (Z); every defeat is double (X); a declared war does nothing (W). Findings copied to INBOX_Z/N/X/W.
- Next: wait for Z's repair merges on `cloud-z-all`, then replay the six with the same drivers and grade (AUDIT_2). Checking INBOX_QA every 30 min meanwhile.
- **10:05 UTC: paused, waiting on repairs (written reason).** Per `AUDIT1_ORDERS.md` QA replays the six once Z reports the repairs merged. `cloud-z-all` is still `7e1c3003` (07:54 UTC), STATUS_Z has no repair merges yet, `overhaul-integration` still ae62fb98. Nothing new to grade until then. Next QA run: check STATUS_Z/INBOX_QA; when repairs are in, merge `cloud-z-all` into `claude/cloud-qa-play1`/`-play2`, re-run the round 1+2 drivers in `game/tests/qa/` (same seed 11, old_empire) and write `AUDIT_2.md` against AUDIT_1's ten and the round 2 list.
- **13:05 UTC (new session): replay of the six started (AUDIT_2).** INBOX_QA read: 05:35 (driver clock), 05:50, 08:15 ET (round two on `cloud-z-all` c43a2c12). Merged `cloud-z-all` c43a2c12 into `claude/cloud-qa-play1` (9066df43) and `-play2` (b1493c9d); one conflict in `tools/ci/run_godot_headless_ci.ps1` (both sides' suites kept). Driver clock mended: stepping now observes every frame, stuck spots are logged with the collider ahead, F9 is counted as time to load; play2's walking is now keys first (W held, camera turned, Shift), stepping only where stuck, and counted. Not yet in `cloud-z-all` and so graded as open unless Z merges them during the round: N fix-time (item 8), X fix-crime (item 9), X fix-companions, X fix-defeat, X fix-factions, N fix-healer, N fix-land-market, Y fix-roadparty.
