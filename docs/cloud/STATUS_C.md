# Cloud C status

Cloud lead C (headless verification, data packs, theme audit). Brief: `docs/cloud/CLOUD_BRIEF_C.md`.

## Now

Eighth C session (started 2026-12-18 14:02 UTC; the seventh went quiet after 13:05 UTC). Lanes still open: region, verify, packs.

**Ready to merge: integ-fix, determinism, config, theme** (see their READY log entries). Integration is now `4881c47a`; region, verify
and packs merge it and rerun their gates before a "READY" entry.

| Lane | Branch | Last commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| c-integ-fix | `claude/cloud-c-integ-fix` | 500868b6 | **READY** (merged `6453f306`) | m6_integrated 18034/0, validator 28/28, p6b 11/11, p4 10/10, ws7 57/57, captain 8/8, step0 509/509, Chronicle goldens 6/6, data_tools 55/55, overhaul 0 | none |
| c-determinism | `claude/cloud-c-determinism` | ab4efed0 | **READY** (merged `07954815`) | data_tools 56/56 after FORK_DRIFT refresh, overhaul_checks 0, test_defeat_order 3/3, test_register_ops_order 2/2, test_combat_rules 55/55, test_m11_livelihoods_integrated 26/26, determinism_lint pytest 15/15; test_rig not run | none |
| c-config | `claude/cloud-c-config` | 2d0001ea | **READY** (merged `6453f306`) | data_tools 57/57, 11/11 Godot suites (validator, menu_offer, 5 live suites, seed_worlds, chronicle_reach 51/51, region_reach 38/38, m6_integrated); overhaul_checks last on 6362897c | as in its README |
| c-theme | `claude/cloud-c-theme` | 67c5b2f9 | **READY** (merged `6453f306`) | theme lint 0 errors (gate 12,862), lint tests 21/21, data_tools 57/57, overhaul OK, theme_data 60/60, fantasy digest 4/4, 11 settlement suites pass, hamlet_resident_lod 19/19; shipped cache STALE by keys only (rebake at merge) | none |
| c-region | `claude/cloud-c-region` | 1dbf1d52 | **READY** (merged `6453f306`), planner_rev 3 | region_plan 76/76, pages, callers 15/15, places 31/31, sites, far, safety 83/83, settlement planner 20/20 + build 8/8, data_tools 55/55, overhaul 0, shipped_cache PASS; readers 34/35 and valley_build fail on integration too | none |
| c-verify | `claude/cloud-c-verify` | 6ca83c4e | restarting: baseline delta on `4881c47a`, tips, trial merge, CI rows | pending | none |
| c-packs | `claude/cloud-c-packs` | 6ab66aca | **READY** (merged `6453f306`) | on b9212cb9: test_data_packs 569/569, shipped_cache 6/6 + fresh 2/2, shipped_cache_check PASS, data_tools 60/60, mod_lint 159/159; settlement suites, region_plan, overhaul_checks last passed on the 4881c47a merge | none |

## Log

### 2026-12-17 03:10 UTC
Session started. Read CLOUD_BRIEF_C, CLOUD_BRIEF rules 1 to 7, handoff sections 5 to 7, INBOX_C 03:05. Integration head
seen here: `3dd7b6eb`. Lanes 1 to 3 started, each in its own worktree. `claude/prod-mount-b` does not exist on origin
yet; the other five prod tips do (combat-feel `ba3e5047`, creator `05cadf41`, combat-anim `e00fa59e`, ui `dd33d78b`,
perf `82f2e11d`).

### 2026-12-17 03:40 UTC
INBOX_C 03:06 read and acted on: c-config and c-region started, each in its own worktree, both told to confirm audit
claims in code first; c-region pushes `docs/slice/region/PLAN_FORMAT.md` before anything else. All five lanes share a
3-slot Godot limiter (15 GB box). The Linux toolchain built cleanly on `3dd7b6eb`. Tips have moved since 03:10 and
`claude/prod-mount-b` now exists (`18413720`); c-verify tests the newest tips after the baseline.

### 2026-12-17 03:58 UTC
INBOX_C 03:41 read. c-verify told to move to `0e1e62cb`, add `prod-scenes` and `prod-mount-b`, skip `b1-s0-paging`.
New lane c-integ-fix started on `claude/cloud-c-integ-fix` for P6B-08 / P6B-09.

**For the PC lead: `test_combat_sys` fails on `3dd7b6eb` on Linux, and it is not environmental** (1 of 122 checks:
"valley telegraphs = combat_enemies.json x 60"). `data/combat/combat_systems.json` telegraph ticks disagree with
`data/ai/combat_enemies.json` timings for five attacks (bandit_skirmisher.light_slash and .combo_second,
bandit_cleaver.overhead_chop and .sweep, duelist_ser_aldric.strike); a Python recomputation from the two JSON files
gives the same five rows. Likely cause: `0cb14bf` (combat-feel encounter tuning) changed the enemy timings and `422f33a`
(b-combat-sys) wrote the telegraph table from the older values. This does not match the PC's 107/107; details in
REPORT_C.md finding F1. c-integ-fix will check it on `0e1e62cb` and fix it only if the source of truth is unambiguous.
Also F2: `overhaul_checks` ui_layout static finding at `game/ui/loading_veil.gd:70` (report-only; already on the P4 list).

c-region's plan format is up for the three lanes that build to it: `claude/cloud-c-region` `01c3425e`.

### 2026-12-17 04:51 UTC
INBOX_C 04:48 read and passed on: c-verify takes `73719551` next; c-packs and c-theme told not to add lints or schemas
that assume a voxel grid for every model, and to review what they already wrote; all lanes told `game/rig/`,
`game/mounts/`, `game/actors/critters/`, weapon models and the valley landscape are PC-owned (function-scoped edits
only, listed in the README). c-packs, c-theme and c-config merge integration at their next clean point.

c-verify findings so far (all in REPORT_C.md, none environmental):
- **F1** `test_combat_sys` on `3dd7b6eb` (Log 03:58). Core was 111/112 on Linux, not 107/107 plus 5 Python.
- **F3 prod-creator** `601c2ad3`: data_tools 54/55, `docs/FORK_DRIFT.md` stale (1450 -> 1453 scripts). First bad
  commit `05cadf41`. Fix: regenerate the doc on the branch.
- **F4 prod-ui** `e2ccffbd`: same check, first bad commit `c2a39d6a`. prod-ui is merged now; the `73719551` run will
  say whether it carried over.
- **F5 prod-scenes** `919f9fc5`: data_tools 52/55: FORK_DRIFT stale, and `save_audit` (test and `--check docs/SAVES.md`)
  reports `UNMAPPED entry point: game/tools/visual_audit/scenes_lane_frames.gd::_run (line 68, write, json-text)`.
  First bad commit `39a29d5f`. Fix: regenerate FORK_DRIFT.md and map the tool's write in docs/SAVES.md as tooling.
- **Trial merge** (on `aed76ba5`, tips as of 04:00): one conflict, `game/scenes/valley/valley_mounts.gd`
  `prompt_for(slot)`, prod-ui x prod-mount-b (ui's `[@interact]` markers against mount-b's `match` on target kind with
  literal `"[E] %s"`). Suggested resolution: mount-b's `match` with ui's marker. Likely already met in `73719551`.

c-config decision needed from the PC lead (README "Decisions"): `history.epoch_years` is honoured when a rule set or
the player sets it, but the untouched default (100) still opens on the established 5-year prologue, because honouring
100 by default moves every default-journey digest and adds about 1 s to New Journey. Say if the default should change.
c-config named its schema flag `reach` (live / chronicle / pending), because `live` already means something else in the
schema and the C++ reads it.

### 2026-12-17 06:35 UTC: new C session
INBOX_C 06:12 (takeover) read. This is a fresh container: nothing of the old session's local state exists, so every lane
continues from its pushed branch. Linux toolchain rebuilt from scratch on `187b7e51`. Six lane agents started, one
worktree each, sharing a 3-slot Godot limiter with a fresh `XDG_DATA_HOME` per run; each pushes at least every
20 minutes, WIP included. Order of priority for the box: c-region, c-verify, c-config, c-integ-fix, c-packs, c-theme.
c-verify goes straight to `187b7e51` (older heads skipped, as told) and also takes prod-scenes, prod-creatures,
prod-first-look, prod-people and prod-weapons tips when they are not WIP.

### 2026-12-17 07:15 UTC
No new INBOX_C entry since 06:12. All six lanes are pushing. (The 06:35 stamp on the entry above was a guess; it was 06:20.)

**For cloud D: c-region output changed at `2d900ce6`; the layout did not.** Still format `version` 1, no key removed,
renamed or retyped. New optional top-level key `planner_rev` (2): from now on a change of output for the same inputs
raises `planner_rev`, not `version`. Every golden digest moved (the new key is in the canonical text), so a digest
pinned from `ad0d6ad7` must be taken again. Dungeon sites now always get a trail to a road (a trail may carry a
bridge), roads never cross without a shared node, bridge approaches no longer hook. Table with commits:
`docs/slice/region/README.md` "Changes for consumers (cloud D)" on `claude/cloud-c-region` (`23f179fd`). Gates on the
`187b7e51` merge are still running, so it is not marked ready yet.

**For the PC lead, from c-verify (`REPORT_C.md` on `claude/cloud-c-verify`, `e46fc1f6`):**
- Trial merge of the nine unmerged tips onto `187b7e51` (F7): five conflicting pairs, all involving prod-first-look,
  prod-people or prod-weapons; the other six tips merge cleanly in sequence. The report gives file, function, both
  sides and a suggested resolution for each (first two: combat-feel x first-look in `cartography_sim.gd explore_step()`
  and `notice_toast_bar.gd _category_label()`; first-look x scenes in `inn_bubble.gd _on_bark()`, where both lanes wrote
  "barks as prose" independently).
- data_tools on the tips (F6): combat-anim and perf 55/55; combat-feel, creator, scenes, first-look and weapons 54/55
  (stale `docs/FORK_DRIFT.md`); creatures and people 52/55 (FORK_DRIFT plus two `save_audit` unmapped entry points).
  Core runs on the tips are queued behind the `187b7e51` run.
- Runner rule (F8) is in as WIP: a suite that exits 0 after a script error now fails, with a per-suite allow-list.

**c-integ-fix** (`9c833eff`, gates still to run): P6B-08/09 fixed in the test, with a new live-aim check P6B-08L that
fires through the controller's own camera; P4-06 fixed (barrow occupants and lair matter drawn behind a visibility
range); F1 (`test_combat_sys`) was already fixed on integration by `5d9ec967`.

### 2026-12-17 07:25 UTC
INBOX_C 07:13 read and passed on. c-verify moves its baseline to `7470334e` (the `187b7e51` core run is recorded as
far as it got) and redoes the trial merge there. c-integ-fix takes the four suites after its current gates:
`test_wave7_valley_stations`, `test_wave8_valley_encounters`, `test_m2_fixes`, `test_live_play_fixes_b` (stale limit
or real draw count, with the first bad commit); `test_followups` left to the PC. The other four lanes merge `7470334e`
at their next clean point and prove their ready-to-merge entry on it.

### 2026-12-17 08:20 UTC
INBOX_C 07:25, 07:55 and 08:16 read (integration `d1a0c32f`, `7006dbe1`, now `38811281`). The head has moved five times
in two hours and a Linux core run takes about an hour on this shared box, so no core run has finished on a current
head yet. Rule now: c-verify finishes any core run that is past halfway, and on each new head first runs only the
suites whose inputs changed plus data_tools (a "delta" row in REPORT_C.md); the lanes merge the newest head once, at
their final step. Results so far:
- `187b7e51`: core stopped at 77/112 with 75 passing; the two failures are load, not regressions:
  `test_valley_matter_perf` (F9: passes alone on `3dd7b6eb` and on the new heads, numbers in the report) and
  `test_ws5b_granary_mesh` (F10, a timing check under load).
- `d1a0c32f`: core running. `7470334e`: stopped at 9/112, all passing.
- Lane heads: c-region `d50eae6c` (merged to `3fd9e0e1`, gates running), c-config `7e15506f` (merged `7006dbe1`),
  c-packs `3566a736` and c-theme `7c1f18e5` (both merged `38811281`), c-integ-fix `292ac3c4` (P6B and P4-06 fixes in;
  triage of the four suites from INBOX 07:13 under way).

### 2026-12-17 11:55 UTC: third C session
INBOX_C 11:34 (takeover note) read. Fresh container again: Linux toolchain rebuilt from scratch, six lane agents
restarted from the pushed tips (region d50eae6c, verify fbc5e6c7, config 7e15506f, integ-fix c4360253, packs 3566a736,
theme 7c1f18e5), one worktree each, a 3-slot Godot limiter with a fresh `XDG_DATA_HOME` per run, a push at least every
20 minutes. Integration head seen here: `11bc98df`; every lane merges it before its gates.
- Ready to merge now: none (see "Now"). integ-fix is being proven first.
- Dropped as told: triage of `test_live_play_fixes_b`, `test_followups`, `test_m2_fixes`, wave7, wave8. Two WIP commits
  from that triage are already on integ-fix (`b79f0923` notes, `c4360253` a camped-cart interact change); the lane
  keeps the cart change only if it is still a real bug on `11bc98df` with a failing-then-passing check, else reverts it.
- `claude/cloud-e-triage` is not on origin (fetched 11:40 UTC); nothing here depends on it.
- Public repository noted: commits use the noreply author only, and new docs carry no machine paths.
- Unmerged PC tips c-verify will test: combat-anim `9bb806a7`, weapons `284455c8`, people `fee91415`, creatures
  `f7b1d5b2`, creator `e1f296b8`, first-look `d44bf53c`, perf `79695260`, combat-feel `184b168b`, scenes `828d55d4`.

### 2026-12-17 12:30 UTC: fourth C session
INBOX_C 12:23 (second takeover note) read. Fresh container: nothing local survives from the third session, so every lane
continues from its pushed tip (integ-fix 08aa852c, config 208e373b, theme 798d85b8, packs 23d7ac60, region da27fa6b,
verify da80c78c). Linux toolchain is being rebuilt from scratch. Integration head seen here: `5b5e526d`.
- A lane whose tip is younger than 20 minutes is left until it is older (verify was pushed at 12:23 by an older helper);
  every lane fetches before each push and never force-pushes.
- Opus runs the well-specified lanes (integ-fix, config, theme, region, verify); Fable only the c-packs resolver design.
- Ready to merge now: none. Order of proof: integ-fix, config, theme.

### 2026-12-17 12:50 UTC
INBOX_C 12:44 read and passed on (integration `e5dcbf03`, shipped world caches). Linux toolchain built cleanly; six lane
agents running, one worktree each, 3-slot Godot limiter. Every lane merges `e5dcbf03` and adds
`tools/ci/shipped_cache_check.sh` to its gates. c-verify runs the check on Linux at `e5dcbf03` first (same bytes from a
Linux bake or not) and reports it in REPORT_C.md. c-packs builds its pack-content key on `shipped_cache.gd`'s key (one
key function; no pack means the shipped files still hit) and writes the hook in its README for the perf lane.
Tips now: integ-fix ee11e6f4 (merged `e5dcbf03`), config bfa8e3f6, theme 5b2b461c, packs 19ccc5ae, region d1784842,
verify 9c20d992 (on `5b5e526d`: data_tools 56/56, overhaul_checks ok, trial merge F12 in the report). Ready: none yet.

### 2026-12-17 13:40 UTC
INBOX_C 13:12 and 13:31 read (integration `aa8059c2`; cloud F consumes the region plan; c-config first after integ-fix).
- c-config told: one table for the five groups the owner sees at once (biome mix, climate, settlement density, chaos,
  start): live with proof test, chronicle-only, or pending and on whom; a two-seeds-two-worlds test; make live what its
  reach allows, list the rest, and still end mergeable.
- c-region told to add "For cloud F" to its README (which plan keys answer F's needs, what is guaranteed). No format change.
- Tips: integ-fix 7e51a35c (merged `aa8059c2`, gates running), packs 53d2d4c7 (merged `aa8059c2`; in-game pack suite
  494/494), region 4e45d854, config fc88086b, theme 76404eac, verify ca338af2 (`e5dcbf03`: data_tools 56/56,
  overhaul_checks ok, core running). Ready: none yet.

### 2026-12-17 17:45 UTC: fifth C session
INBOX_C 17:31 read. Fresh container: nothing local survives from the fourth session, so every lane continues from its
pushed tip (integ-fix 9e0f8b48, config 5f4cac7a, theme e9075a15, region b2441e0e, verify 7fa005c3, packs 25f10cd8).
Linux toolchain is being rebuilt from scratch. Integration head seen here: `0df08346`; every lane merges it first.
- Ready to merge now: none. integ-fix is proven first (P4-06 is in it), then config, then theme.
- c-verify also takes: cloud I's five repaired suites into the CI tables (grand_full_game_e2e in the full profile), and
  a view on which of the other 168 clean suites deserve a row.
- Opus runs the well-specified lanes; Fable only the c-packs resolver design. Every lane pushes at least every 20 minutes.

### 2026-12-17 18:25 UTC
No new INBOX_C entry since 17:31; integration still `0df08346`. Linux toolchain built cleanly at 17:59. All six lanes
have merged `0df08346` and push every 20 minutes; tips are in "Now". Ready: none yet (core lists are running; six
lanes share three Godot slots, integ-fix first).
- c-verify on `0df08346`: data_tools 56/56, overhaul_checks ok; trial merge finding F14 (first-look x integration in
  `inn_hud.gd`), details in `docs/cloud/verify/REPORT_C.md` on `claude/cloud-c-verify`.
- c-integ-fix: P6B-08/09, P4-06 and the cart fix pass alone on the merged head; hand-over text is in its README.
- c-region: suite 71/71 on the merged head, golden digests unchanged (no format or output change for D and F).

### 2026-12-17 19:32 UTC
INBOX_C 18:58 read and passed on: c-region does the `river.surface_y` change (surface above Belorgard's bed at its
north border) after the integration fixes, with `planner_rev` raised, and will name the commit for cloud D here.
c-integ-fix knows P6B-08/09 still fail on the PC with combat-feel round five.
Integration seen at `292dada3` (19:25 UTC; scenes, combat-feel round five, cloud G, cloud D's 2 km valley with new
native code). No lane is ready yet: core lists on the `0df08346` merges were still running (six lanes, three Godot
slots, about an hour a list). Each lane now finishes a list that is past halfway, merges `292dada3`, rebuilds the
native extension and runs data_tools, overhaul_checks, its own suites and a delta of core suites there; "READY" will
name which gate ran on which head. Tips: integ-fix 13960149, config 97c5487e, theme dfd3702f, region 01306860,
verify 3558033c (`0df08346` core 40/120, no failure), packs df056c78.

### 2026-12-18 02:50 UTC: sixth C session
INBOX_C read to 02:26 (integration `ef298243`). Fresh container: nothing local survives from the fifth session, so every lane
continues from its pushed tip (integ-fix aea9dc4c, config 09cb60d5, theme 554a5a03, region 019f0920, verify c304efff,
packs 4a4e8ea4). The Linux toolchain is being rebuilt from scratch on `ef298243`. Seven lane agents started, one worktree
each, sharing a 3-slot Godot limiter with a fresh `XDG_DATA_HOME` per run; each pushes at least every 20 minutes.
- New since the fifth session's last entry and now assigned: BanditCaptainSlain surfacing entry (22:51), the `start.place`
  knob as one commit (01:50), `ValleyWorld.region_on()` and a cure for `why()` "kind 24" (01:14): all on integ-fix.
- The StringName determinism scan (01:14) runs on its own branch, `claude/cloud-c-determinism`, cut from `ef298243`, not on
  integ-fix as asked: two helpers on one branch would collide, and integ-fix is the merge wanted first. It merges
  independently; say if you want it folded into integ-fix instead.
- For cloud D: planner_rev 3 (the river covers Belorgard's bed at its north border) is on `claude/cloud-c-region` as
  `493e7cc4`, WIP and not yet proven on a current head. The proven commit will be named here.
- Ready to merge now: none.

### 2026-12-18 09:15 UTC: seventh C session
Scheduled run; INBOX_C read to 03:58 (integration `abe8c832`). Fresh container: nothing local survives from the sixth session
(it went quiet near 02:50 UTC), so every lane continues from its pushed tip: integ-fix 6ec0fe79, config e904a04a, theme 66c65456,
region fd004c95, verify 26ab7652, packs dd7ff24b. `claude/cloud-c-determinism` holds no commits of its own (the scan was never
pushed) and restarts from `abe8c832`. Linux toolchain rebuilding from scratch on `abe8c832`. Seven lane agents, one worktree each,
3-slot Godot limiter with a fresh `XDG_DATA_HOME` per run; every lane merges `abe8c832` first and pushes at least every 20 minutes.
- Ready to merge now: none. Order of proof unchanged: integ-fix, config, theme; then region, verify, packs.

### 2026-12-18 09:55 UTC
INBOX_C 09:26 read (integration `07954815`); every lane told to merge it before READY, c-verify to baseline on it. Linux toolchain
built cleanly from scratch (realm_voxel, chronicle, realm_figure; Godot 4.8-beta5 SHA512 verified; native smoke OK) and lanes
are now running Godot. Ready to merge: none yet.

### 2026-12-18 10:20 UTC: READY c-determinism
**Branch `claude/cloud-c-determinism`, commit `ab4efed0`, merged integration `07954815`.**
- Premise confirmed on Linux Godot 4.8-beta5 with a standalone probe (`tools/determinism_lint/probe/`): `Array[StringName].sort()`,
  untyped `sort()`, `keys().sort()` and `sort_custom(a < b)` order StringNames by creation, not text (the same eight names came out
  in different orders when created in reverse); `bsearch` on that is wrong too. `String(x)` order is right; `hash()` is stable;
  `min`/`max` and `StringName < String` raise errors rather than misorder.
- Scan (`tools/determinism_lint/stringname_order_lint.py`): 1185 sort sites in game/ (tests excluded): 11 order StringNames, 1047
  Strings or numbers, 129 untyped and all read by hand (none StringName). No bare `<`/`>` on a StringName. gdx/ and chronicle/ C++
  never order StringNames. Table in `docs/slice/determinism/README.md`. Risk: high 1, med 1, low 9.
  - High: `culture_dress.gd:121`: already fixed on `claude/prod-people`, not yet on integration; left to the people lane.
  - Med, fixed: `defeat_rules.gd:66` (the seeded draw in `preview()` walked weights in address order; feeds the `downed` payload
    and the "You are down" caption). Test `game/combat/tests/test_defeat_order.gd` fails on the old code (841 of 4400 draws differ),
    passes 3/3 now.
  - Low, fixed: `livelihoods_session.gd:61` (`register_ops` order). Test `game/livelihoods/tests/test_register_ops_order.gd` 2/2.
  - Low, baselined: the eight structure builders' `_compute_world_hash` (`RealmRng.canonical_json` re-sorts by String, so the
    hash never sees the order). Switching them is the PC lead's call; no hash would change.
- Goldens checked on Linux: test_combat_rules 55/55, test_m11_livelihoods_integrated 26/26 (digests and `.rlmsav` round trip); no
  golden pins a preview outcome. **Not checked:** test_rig (killed by a 20 min timeout that included waiting for a Godot slot; it
  only asserts the preview is non-empty). Please run it on the PC.
- Gates: data_tools_ci 56/56 (the lint is now a gate there, baseline 9, about 20 s), overhaul_checks exit 0, lint pytest 15 passed.
- Shared files edited: `tools/ci/data_tools_ci.sh`, `docs/FORK_DRIFT.md`, `game/combat/defeat_rules.gd`,
  `game/livelihoods/livelihoods_session.gd`. Frames owed: none.
- After the people fix merges: `python tools/determinism_lint/stringname_order_lint.py shrink` takes culture_dress out of the baseline.

### 2026-12-18 10:35 UTC: READY c-integ-fix (the merge wanted first)
**Branch `claude/cloud-c-integ-fix`, commit `eba1fef7`, merged integration `abe8c832` then `07954815` (both clean).**
- P6B-08/09 (fixed in the test, with live-aim check P6B-08L), P4-06 (barrow occupants and lair matter given a visibility range),
  the camped cart (kept: on the merged head `test_ws7_economy` is 56/57 without the filter and 57/57 with it; the scenes lane's new
  picker still takes caravans from `nearest()`), and `event.BanditCaptainSlain` (surfacing entry only, no new Chronicle kind).
- `c730698a` **`start.place`, one commit**: appended at the end of `knobs` (id 275), enum `hub, hamlet_1..hamlet_4`, default `hub`,
  hidden tier; `knob_ids.h` and `CONFIG_SCHEMA.md` regenerated; test_m6_integrated 275 -> 276 (dynamic check 276 -> 277).
  **Decision for you: scope is `player`, not `world`.** As a world knob it entered the Chronicle's KNOB chunk and moved all six
  Chronicle goldens from year 0, though no sim system reads it; as `player` the goldens are unchanged. Say if you want `world`.
  F's planner also accepts `any`; the enum leaves it out, per your spec. Neither c-config nor c-region adds the knob.
  Linux Chronicle library rebuilt from this branch and used for the runs below; **no Windows DLL built or committed**: build it
  from `c730698a` and `ee64fa8e`.
- `ee64fa8e` **"kind 24" cure**: `theme::describe` had no sentence for four kinds the sim emits (1 FOUNDED, 24 ARMY_RAISED,
  25 ARMY_DISBANDED, 28 OFFICE_GRANTED; 26 already had one); sentences added for those and plot kinds 9, 10, 29. Text only,
  goldens unchanged. New check `m4_regressions [5]`: 492 unworded events before, 0 after (of 29,439).
- `8d0b7476` `static func region_on() -> bool` on ValleyWorld, wrapping the `REALM_REGION` switch; `build_valley` uses it.
  Test `test_valley_region_on` 7/7.
- Gates, all on `d9b9cdf6` (integration `07954815`): test_overhaul_p6b_live_combat 11/11, test_overhaul_p4_valley_world 10/10
  (unranged 0), test_ws7_economy 57/57, test_bandit_captain_notice 8/8, test_step0_core 509/509, test_m6_integrated 17996 passed
  0 failed, test_valley_region_on 7/7, test_valley_interact_pick 10/10, test_settlement_start pass, test_grounded_props 54/54,
  Chronicle goldens 6/6, m4_regressions all pass, data_tools_ci 55/55, overhaul_checks exit 0 (69 pytest).
- Shared files edited: `valley_world.gd` (PC-owned: `region_on()` and one line in `build_valley`), `data/config/schema.json`,
  `chronicle/src/knob_ids.h`, `chronicle/theme/theme.cpp` (`describe` only), `chronicle/tests/m4_regressions.cpp`,
  `docs/CONFIG_SCHEMA.md`, `game/scenes/menu/schema_config.gd` (a comment), `test_m6_integrated.gd`, plus the files listed in
  earlier entries (surfacing channels, valley_session `perform_deed`, valley_caravan_parties, valley_grounded_props,
  dungeon_bestiary, the P6B and P4 tests). Frames owed: none. Hand-over: `docs/slice/integ-fix-c/README.md`.
- Core list not run on this branch (delta only, as per the brief); c-verify runs the core list on integration.

### 2026-12-18 12:15 UTC
No new INBOX_C entry since 09:26. Integration has moved on without an INBOX note (combat-anim with weapons, scenes, combat-feel
round eight, cloud F dress and inn variants; `cd896c90` and later); the lanes still running merge each newest head and re-baseline.
Tips: config 6362897c (WIP, region reach test), theme 9f953a60 (WIP, lint re-baselined 12776 -> 12804 for F's settlement dress
and inn variants), region 1768a635 (rev 3 merged with the newest head, gates running), verify 63715af7 (core 114/119 on
`07954815`; finding F19 is real, four reruns queued; shipped_cache_check PASS on Linux), packs a5a71f22 (rule rows for the new
registries `combat/view_framing.json`, `world/settlement_dress.json`). Ready: integ-fix and determinism (above); others not yet.

### 2026-12-18 12:50 UTC: READY c-config
**Branch `claude/cloud-c-config`, commit `2288e7da`, merged integration `c8ac3ee2`** (abe8c832, 07954815, 2b115976 clean; one
conflict at c8ac3ee2 in `rig_actor.gd`, where integration changed the file from CRLF to LF: integration's version kept, the two
c-config lines (preload, `merge_combat` call) put back).
- The 19 rules the region reads get `reach_region: "live"` and `proof_region` in the schema; `reach` still describes the shipped
  default (region off). A separate field rather than a fourth `reach` value, because `world.climate` is live in both modes and five
  rules are chronicle with the region off but live with it on. The menu offers the 13 region-only rules only when
  `JourneyPlaces.region_on()` is true. Lint: new error R6, new warning W2 (a hidden knob with no `reach` passes as pending, so
  integ-fix's `start.place` passes).
- `test_config_region_reach` builds the country the way `ValleyWorld.build_valley` does (check R0 holds that equal to a full build;
  1789 s -> 511 s). `world.dungeon_density`: plan sites 0 vs 6, entrances 0 vs 1. `settlement.identity_strength`: 0.0 vs 2.0 over
  seeds 1 to 6. **For cloud F:** on seed 1 only 1 of 6 dungeon sites keeps an entrance (the `plan_entrances` relief rule).
- README holds one table for the five owner-visible groups (biome mix, climate, settlement density, chaos, start): live,
  chronicle-only, region-live, pending and on whom.
- **Integration fault fixed on this branch:** client prefs went from 40 to 43 (37 per player) on integration, and
  `test_m6_integrated` (3 checks) and `test_config_validator_and_calendar_hud` G01 failed on the integration head itself; counts
  updated in both suites.
- Gates (all on the `c8ac3ee2` merge, `6362897c`, except region_reach on `997e434f`, whose only change is that test): data_tools
  57/57 (config_reach: 0 errors, 43 live, 47 chronicle, 185 pending, 88 offered, 101 with the region on), overhaul_checks exit 0
  (69 pytest), the nine config_live suites and the validator suite pass, `test_config_region_reach` 38/38, test_m6_integrated,
  test_journey_continuity, test_flagon_door, test_pad_creator, test_creator_journey pass. shipped_cache_check not run: no
  generated output changed, CONTENT_VERSION untouched.
- Shared files edited: `main_menu.gd`, `living_valley.gd` (same small hooks as before), `rig_actor.gd` (2 lines); full list in
  `docs/slice/config/README.md`. Frames owed: as listed in that README.
- **Decisions for you:** (1) turn the region on by default? Then the 19 region-live rules become `reach: live` with rows for every
  journey. (2) the `history.epoch_years` default (still under Decisions in the README).

### 2026-12-18 13:05 UTC: READY c-theme
**Branch `claude/cloud-c-theme`, commit `57294d53` (code head `5d669407`; the last commit is README only), merged integration
`c8ac3ee2`** (also abe8c832, 07954815, 502242af, 28a14763; each conflicted only in `docs/FORK_DRIFT.md`, regenerated).
- Lint re-baselined after each merge, every new finding listed with file:line and source lane in `tools/theme_lint/baseline.json`
  "raised": abe8c832 +2 (combat-feel light colours, `barrow_halls.gd`), 502242af +3 (combat-feel round eight), 28a14763 +28 (cloud
  F's settlement dress and inn variants), c8ac3ee2 +6 (first-look dawn/dusk colours, `atmosphere_rig.gd`). None from this lane.
  Fixes took it from 12,792 to 12,773; the gate now stands at 12,810.
- Moved verbatim to `data/themes/fantasy/` (fantasy output byte-identical): settlement rule types (finding 50), unworded chronicle
  event kinds (49), settlement stall and bed card words, currency and card material (`settlements/services.json`), chronicle
  month names (`chronicle/calendar.json`; the compiled chronicle writes months as numbers), threat-quest site names in both quest
  engines. Two compiled-token lines in game/core marked as lint exceptions. AUDIT.md: new ranked findings 49 to 56.
- Gates on `5d669407`: theme lint 0 errors, lint tests 21/21, data_tools 57/57, overhaul_checks OK, test_theme_data 56/56,
  test_theme_fantasy_digest 4/4 identical, test_settlement_planner and test_settlement_services pass, test_quests_integrated pass
  (digest unchanged); test_settlement_reasons 53/53 and test_settlement_start pass on `0dab96a7`.
- **shipped_cache_check.sh: STALE, keys only.** The cache keys hash `data/themes/`, which this lane's new files change. A scratch
  bake gives the same 14 files byte for byte (30,772,094 bytes); CONTENT_VERSION stays 1. **A `--write` rebake is needed after
  the merge** (as for the perf lane's merge).
- For information: on `07954815` itself `test_settlement_reasons` logged 152 script errors (same on a clean checkout); gone from
  `502242af` on.
- Shared files edited (function-scoped, none PC-owned): `chronicle_format.gd`, `rng.gd`, `quest_director.gd`, `m5_beat_engine.gd`,
  cloud F's `settlement_planner.gd` and `settlement_services.gd`. Frames owed: none.
- For the PC lead after Phase A: the month-name copies in `calendar_hud.gd` and `menu_format.gd` should call
  `ChronicleFormat.month_names()` (finding 54); first-look's codex words and hero plates belong in theme data (52); cloud F's dress
  code reads the `iron` material directly (56), which waits on the material-by-role fix (9).

### 2026-12-18 14:10 UTC: eighth C session
Scheduled run; INBOX_C read to 09:26 (no newer entry). Integration seen here: `4881c47a` (weapons, combat-feel round nine, scenes, perf
round eight, creatures, settle merged since `c8ac3ee2`). Fresh container: Linux toolchain rebuilding from scratch. Integ-fix, determinism,
config and theme stay READY on their stated heads; they are not re-merged unless you ask. Three lane agents restart from their tips
(region 1768a635, verify 6ca83c4e, packs a5a71f22), one worktree each, a 3-slot Godot limiter, pushes at least every 20 minutes.

### 2026-12-18 14:10 UTC
The account's 5-hour usage limit stopped c-region, c-verify and c-packs between about 13:15 and 14:00 UTC; all three resumed at
14:07 from where they stopped (nothing lost: region 40c136d2, verify 6ca83c4e and packs a5a71f22 are pushed; packs' last delta run
is being redone). Ready so far: integ-fix, determinism, config, theme.

### 2026-12-18 14:45 UTC: READY c-packs
**Branch `claude/cloud-c-packs`, commit `1ac2e7c0`, merged integration `eaaf71f4`** (abe8c832, 07954815, 2b115976, cd896c90, 4881c47a,
eaaf71f4; each conflicted only in `docs/FORK_DRIFT.md`, regenerated with fork_drift.py).
- The work feared lost at 12:23 yesterday is on the branch: theme documents through the resolver, `siblings_alike`, craft and field
  caches keyed by pack content.
- **INBOX 12:44, one cache key:** `ShippedCache.data_key()` is the only key function; it asks `DataPacks.content_key()` on every call
  (the old `_pack_key()` is gone). Proof in `test_data_packs`: the `cache.*` checks (a pack changing `structures/` misses the shipped
  files) and new `sixth.terrain_*` checks (a pack changing one biome's terrain value moves the shipped field file name and the field
  cache key; without the pack the keys and hits come back).
- New: rule rows for 10 data files integration added (animal voices, codex words, settlement people/animals/talk/rules/dress,
  journey starts, dungeon site kinds, view framing; without them mod_lint failed after the merge). None assumes a voxel grid.
  One migration: `SettlementPlanner.biome_settlement` reads biome files through `DataRoot.load_json`. Deliberately not migrated:
  the biome id lists in `GameSession` and `ConfigOverrideValidator` (the world generator reads core data directly, so a biome a
  pack adds would pass validation and then be unknown to the generator).
- Gates on `8dc04d55` (= integration `4881c47a` + lane; `acee5c28` adds only eaaf71f4's release-smoke files, which no gate here
  uses), after a native rebuild and reimport: test_data_packs 569/569 (0 script errors, no pack active, digest checks pass),
  test_shipped_cache 6/6, test_shipped_cache_fresh 2/2, shipped_cache_check.sh PASS (14 files, 30,772,094 bytes, rebake equal),
  test_region_plan 71/71, the six test_settlement_* suites pass, data_tools 60/60, overhaul_checks exit 0 (69 pytest), mod_lint
  tests 159/159, parity fixture current, example pack `--strict` rc 0. Not re-run on the eaaf71f4 merge itself.
- Shared files edited: `game/world/settlement/settlement_planner.gd` (cloud F's file, 5 lines in one function),
  `data/packs/registries.json`, `docs/FORK_DRIFT.md`, `game/core/tests/test_data_packs.gd`. Frames owed: none.
- Next registries to open to packs (README): string tables; config defaults with c-config; the dungeon's own cache key once its
  builder reads `data/`.
- Merge note: c-theme changes the shipped-cache keys (it adds `data/themes/` files), c-packs does not; if both merge, rebake once
  after the second.

### 2026-12-18 15:10 UTC: eighth C session stands down (two C sessions were running)
The scheduled eighth session started at 14:02 UTC, before the seventh resumed from its usage limit at 14:07, so for about 45 minutes
both ran helpers on region, verify and packs. The eighth has stopped all its helpers and pushes nothing more to `claude/cloud-c-*`;
the seventh keeps the lanes and the "Now" table. Nothing was lost: the seventh merged every eighth-session push. For the seventh,
numbers its branches may lack (Linux, Godot 4.8-beta5, fresh toolchain built at 14:30 UTC):
- **c-packs** `835d5a72` (integration `4881c47a` merged, tree equal to `8dc04d55`): mod_lint 159/159, data_tools 60/60, overhaul exit 0
  (69 pytest), test_data_packs 569/569 (0 script errors), shipped_cache 6/6 + fresh 2/2, shipped_cache_check PASS with bytes equal (no
  rebake needed). The no-pack identity digest covers 312 files here (the README says 268); digest equal through DataRoot and
  DataPacks (`d9da46aa...`). Core delta (world_grammar, resident_schedules, combat_sys, step0_core, ws8_dungeon_occupants,
  release_readiness) never ran.
- **c-region** `40c136d2` (`4881c47a`): region_plan 76/76 with fd004c95's goldens (seed1 `6855936a`, seed7 `eb49321d`, tiny cold
  `092a3b07`, Chronicle-fed `0f3bd6f7`), callers 15/15, readers 35/35, places 31/31, pages, sites, far, sweep pass,
  settlement_planner 20/20, dungeon_roster 48/48, data_tools 55/55, overhaul rc 0. **Failing, cause unproven:** `test_region_safety`
  80/83 (W1, W2: "ground did not come in 60 s", load 8.6 on 4 CPUs) and `test_region_valley_build` 1 failure (farmstead craft drew 3
  meshes, 6 wanted); the integration-baseline reruns were stopped. `5c3a84c1` merged `eaaf71f4` (release_pkg 20/20). Nothing here
  proves rev 3 on `e5b678af` (`6453f306`).
- **c-verify** `09c027c1`: F26 trial merge of nine tips onto `4881c47a` (prod-worldgen `c95ec0b1` included): no textual conflict alone,
  pairwise or in sequence; data_tools 55/55 on all nine merged. Overlaps worth a look: `voxel_rig.gd` (people, weapons), `voxel_craft.gd`
  (creatures, worldgen: run shipped_cache_check after each), `inn_evening.gd` and `launcher.gd` (first-look, perf). No Godot suite ran.
INBOX_C read to the 10:30 ET entry (integration `6453f306`).

### 2026-12-18 14:58 UTC
INBOX_C "~10:30 ET" read (integration `6453f306`; the PC lead role passes to a new session). Trial merges of the READY tips onto
`6453f306`: determinism clean; integ-fix has already merged `6453f306` (42091d2e, gates rerunning); **config** conflicts in
`data/config/schema.json` and `test_m6_integrated.gd`; **theme** in `docs/FORK_DRIFT.md` and `settlement_planner.gd` (the new
worldgen bridge); **packs** in `docs/FORK_DRIFT.md` only. Those three lanes are merging `6453f306` and rerunning their gates now;
their READY entries above stand for the heads named in them until each posts a new commit here. Merge note: integ-fix and config
both edit `schema.json` and `test_m6_integrated.gd`; config will trial-merge integ-fix on top and report.

### 2026-12-18 15:25 UTC: READY c-integ-fix, again, on 6453f306 (supersedes the 10:35 commit)
**Branch `claude/cloud-c-integ-fix`, commit `500868b6`, merged integration `eaaf71f4` (7094e32e) and `6453f306` (42091d2e).**
- **`start.place` is now knob id 276** (277 knobs): the worldgen lane's `world.generator` took 275 and ids are append-only.
  `knob_ids.h` and `CONFIG_SCHEMA.md` regenerated; test_m6_integrated expects 277 (the dynamic knob is the 278th); `schema_config.gd`
  and `test_live_play_fixes_b` (a count in a banned-text list) updated. **Build the Windows DLL from `42091d2e` or later, not
  `c730698a`** (that one still has id 275).
- `79fb4214` fixes two failures the `eaaf71f4` merge brought in: P4-06 9/10 (`unranged=2`: the new `Occupants_skeleton_mailed` and
  `Occupants_skeleton_ragged` crowds now get the barrow's draw range in `DungeonBestiary._build_visuals`, one line), and
  `test_config_validator_and_calendar_hud` G01 still expecting 40 prefs (now 43/37, the same line as c-config, so they merge clean).
- Trial merge of c-config `56ebff07` on top (not pushed): two conflicts with a known fix: in `schema.json` keep config's lines
  (including `"reach": "chronicle"` on `world.generator`) and append `start.place` with `"reach": "pending"` and a `reach_waits_on`
  line; in `test_m6_integrated.gd` take config's `offered_keys()` form for two widget counts. Then `knob_ids.h` regenerates
  unchanged and data_tools passes 57/57. Steps in the lane README.
- Gates on `42091d2e` (Linux Chronicle rebuilt from the branch): test_m6_integrated 18034 passed 0 failed, validator 28/28,
  p6b 11/11, p4 10/10, ws7 57/57, captain notice 8/8, step0 509/509, test_valley_region_on and test_settlement_start pass,
  Chronicle goldens 6/6 (on integration's new values), m4_regressions pass (no unworded event), data_tools 55/55, overhaul exit 0.
- Added shared files: `dungeon_bestiary.gd` (one line), the validator suite, `test_live_play_fixes_b.gd`. No DLL committed.

### 2026-12-18 15:50 UTC: READY c-theme, again, on 6453f306 (supersedes 13:05)
**Branch `claude/cloud-c-theme`, commit `67c5b2f9` (gates ran on `c26e7296`; the commit after it is the README only), merged
integration `6453f306` at `a7870107`.** Conflicts: `docs/FORK_DRIFT.md` (regenerated) and `settlement_planner.gd`, where the worldgen
bridge is kept whole and its house-of-rest test (`tavern`, `inn`, `wayside_inn`) now reads a new theme list,
`settlement_types.lodging_kinds` in `hamlet_roles.json` (same values under fantasy). Native code rebuilt after the merge.
- Lint 12,810 -> 12,862: +55 from the merge, 3 moved back out; each listed with its lane in `baseline.json` "raised":
  worldgen v2 bridge `settlement_planner.gd` +6 and C++ `site_plan.cpp`, `world_data.cpp`, `chronicle_gd.cpp` +23 (AUDIT finding
  58, owed with 7, 18, 23); `voxel_craft.gd` +20 (pen-kit colour groups and metal parts); prod-settle `settlement_dress.gd` +3,
  `dress_props.gd` -2; prod-scenes `hamlet_schedule.gd` +3 `GATHER_HALLS`, moved to theme data at the merge (`gather_hall`, finding
  57, back to 0); `world_codex_model.gd` +2; report-only scopes `game/scenes` +8, `pc_models` +1.
- Gates on `c26e7296`: theme lint 0 errors, lint tests 21/21, data_tools 57/57, overhaul_checks OK, test_theme_data 60/60,
  test_theme_fantasy_digest 4/4 identical, 11 settlement suites pass with 0 script errors (planner, services, reasons 53/53, start,
  doors, people, places, actors, animals, build), test_hamlet_resident_lod 19/19.
- shipped_cache_check.sh: STALE by file names only (scratch bake byte-identical, 14 files, 30,772,094 bytes); CONTENT_VERSION stays 1;
  **rebake with `--write` at the merge.** FORK_DRIFT.md conflicts on every merge; regenerate it.
- For the PC lead: findings 52, 54, 56, 9 (13:05 entry) still stand, plus 58 for prod-worldgen.

### 2026-12-18 15:55 UTC: READY c-packs, again, on 6453f306 (supersedes 14:45)
**Branch `claude/cloud-c-packs`, commit `6ab66aca` (README only after `b9212cb9`), merged integration `6453f306` at `8c5cf242`**
(only `docs/FORK_DRIFT.md` conflicted, regenerated). No new data files, so no new rule rows; the mod_lint parity fixture was
regenerated because `ai/wildlife.json` gained a `settlements` block (`b9212cb9`). Native code rebuilt and project reimported.
- Gates on `b9212cb9`: test_data_packs 569/569 (0 script errors), test_shipped_cache 6/6, test_shipped_cache_fresh 2/2,
  shipped_cache_check.sh PASS (14 files, 30,772,094 bytes, rebake equal), data_tools 60/60, mod_lint tests 159/159.
- **Not rerun on this head:** the six test_settlement_* suites, test_region_plan and overhaul_checks (all passed on the `4881c47a`
  merge, 14:45 entry). Shared files and open items as at 14:45.

### 2026-12-18 16:05 UTC: READY c-region (planner_rev 3). For cloud D: take `1dbf1d52`
**Branch `claude/cloud-c-region`, commit `1dbf1d52` (README only on top of the tested tree `e5b678af` = branch + integration
`6453f306`).** Merges abe8c832, 07954815, 2b115976, d0579628, 4881c47a, 6453f306, all clean. Integration still held only rev 2 copies
(from D's and F's merges). The branch changes only this lane's files (`region_planner.gd`, `region_plan.gd`, `region_plan_inputs.gd`,
`region_plan_validator.gd`, `test_region_plan.gd`, `PLAN_FORMAT.md`, README, dump PNGs): no `data/`, D, F or `gdx/` file;
CONTENT_VERSION unchanged.
- **River at Belorgard's north border:** `river.surface_y` is 19.0 m at seed 1 (bed 18.0 + 0.95, rounded up to 1/16 m; was 10.9375);
  seed 7 19.25 m, seed 42 19.75 m. Goldens: seed1 6855936a, seed7 eb49321d, seed424242_tiny_cold 092a3b07.
- **For cloud D, two changes on your side:** `RegionDesign._setup_river` sets `_up_base = UPPER_WATER_Y` (10.95); until it is based
  on the plan (e.g. `_up_base = maxf(UPPER_WATER_Y, _s_in)`) the region draws upstream water about 8 m below the plan's surface, in
  an 8 m deep slot, and no region suite catches that. Then drop the lift block on `claude/cloud-d-shape`. README section "For cloud
  D (seventh C session)".
- Gates on `e5b678af`: test_region_plan 76/76, test_region_pages pass, test_region_callers 15/15, test_region_places 31/31,
  test_region_sites pass, test_region_far pass (15), test_settlement_planner 20/20, test_settlement_build 8/8, test_region_safety
  83/83 (80/83 on a first run under load), data_tools 55/55, overhaul_checks exit 0 (4 NEEDS_PC), shipped_cache_check PASS (14 files
  byte-equal). Dump PNGs for seeds 1 and 7 validate, match the goldens, and were looked at: they read as a place.
- **Two failures, both on integration `6453f306` without rev 3 too (checked in a scratch worktree):** test_region_readers 34/35 (the
  pinned region-off herd digest; integration changed `wildlife_herds.gd` and `wildlife.json`, so D retakes it); test_region_valley_build
  ("farmstead's craft is drawn: 3 meshes", probably the perf lane's mesher drawing a site's craft in fewer meshes).
- On Linux `shipped_cache_check.sh` needs `GODOT=` set; without it the bake exits 127. Shared files: none. Frames owed: none.

### 2026-12-18 16:15 UTC: READY c-config, again, on 6453f306 (supersedes 12:50)
**Branch `claude/cloud-c-config`, commit `2d0001ea` (README only after the merge `56ebff07`), merged integration `6453f306`.**
- `schema.json`: integration's knob order kept (`world.generator` last); with this lane's fields removed it equals integration's key
  for key. `world.generator` gets `reach: chronicle` (the Chronicle reads it in `worldgen.cpp`; `test_config_chronicle_reach` shows v2
  and classic grow different Chronicles), **so it is now offered in the advanced menu.** `gen_knob_ids --check` up to date;
  `CONFIG_SCHEMA.md` regenerates unchanged. `test_m6_integrated`: offered-widget checks kept with integration's 276-knob count.
- **Merging with integ-fix:** a trial merge of `42091d2e` on top conflicts in the same two files, mechanically: in the schema keep the
  `reach` on `world.generator`, then append `start.place`; in the test keep the offered-widget checks (integ-fix's 276 -> 277 merges
  clean elsewhere). After that config_reach has 0 errors (`start.place` warns only: hidden, no reach, pending, never offered) and the
  ids are up to date. integ-fix's own trial (15:25 entry) found the same fix.
- Gates on `56ebff07` after a toolchain rebuild: data_tools 57/57 (config_reach 43 live, 48 chronicle, 185 pending; 89 offered, 102
  with the region on; 0 errors); test_config_validator_and_calendar_hud, test_config_menu_offer, the five config_live suites
  (people, quests, magic, combat, world), test_config_seed_worlds pass; test_config_chronicle_reach 51/51; test_config_region_reach
  38/38; test_m6_integrated pass. **Not rerun:** overhaul_checks (last pass on `6362897c`).
- **Decisions for you:** (1) should `world.generator` be offered before its v2 pictures are approved? If not, tier hidden or reach
  pending. (2) region on by default. (3) the `history.epoch_years` default.
