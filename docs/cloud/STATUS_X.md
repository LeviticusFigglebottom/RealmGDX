# STATUS X (cloud lead X: milestone B2, a life in the world)

## Now

**Repairs after QA audit 1 (AUDIT1_ORDERS items 4, 7, 9): in progress.** Base `origin/claude/cloud-z-all` `7e1c3003`.
Each repair is its own branch; none is READY yet.

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| fix 4: forge shift, skills, horse bond (+ R2 #11 lessons, timber post) | `claude/cloud-x-fix-forge` | `20228c37` | **READY** (contains `cloud-z-all` `4cdf9647`; re-run on that merge: fix_forge 9/9, life_skills 13/13, data_tools 76/76, save_audit OK, fork_drift fresh, input 0) | `test_fix_forge` 9/9 (6/9 fail before the fix), life_skills 13/13, life_property 15/15, hook 5/5, z_belorgard_fit 9/9, N home/weave/family e2e green; data_tools 76/76, lints 0, save_audit OK | forge (x22 z16) ~18:00: E -> '6-hour shift' toast, clock +6 h; E again -> 'after dawn (06:00)'; prompt '[E] Work at the Smithy: worked today, again after dawn (06:00)'. Farrier anvil groom once (+1 h), then disabled. Timber post (31.4, 13.3) 'taught all it can' toast at level 15. Lessons 10+2/level. Small edits outside: `scenes/valley/valley_hud.gd` `_smithy_prompt`, `valley_activity_stations.gd` (U's stables), `valley_sim_command_router.gd` |
| fix 7: companions earned, one free at most | `claude/cloud-x-fix-companions` | `54985438` | done on its branch (base 7e1c3003); verifying on the fresh merge | `test_fix_companions` 11/11 (3/11 before), life_companions 11/11, warband_live 40/40, m7_progression 32/32, full_world 50/50; data_tools 76/76, lints 0, save_audit OK | E on each companion at dusk: Maren's join open and first (the one free follower); Bram (a drill lesson), Alden (a good deed), Vespera ('Hear her out', third answer), Hilda (300), Torin (standing 25): join greyed last with the reason. Talk greyed until a deed. No PC-lane files |
| fix 9: crime charged, resist costs, fine clears, one record (+ round 2 #8 loan default on the one record) | `claude/cloud-x-fix-crime` | `7f2ee39b` | done on its branch (base 7e1c3003); verifying on the fresh merge | `test_fix_crime` 13/13 (2/13 before), **life_law 22/22 (LW19 fixed at the cause)**, watch_pursuit, crime_chain 50/50, deeds_live, one_purse (one honest test fix), stall_manned green; data_tools 76/76, lints 0 | stall theft 07:30-17:00, then granary (x24 z-20) thatch with someone in view: arrest card 'Charged with: arson and theft'; Resist: hp -15, +30 bounty, card returns in 4 s, Flagon refuses a room; assize (x1.3 z-12) plead guilty: 'You confess to...', next morning no arrest, U shows Bounty 0. `living_valley.gd` `action_rest_tavern` small edit; no `game/ui` |
| fix: `test_life_factions` red on cloud-z-all (F5, F7, F9-F13) | `claude/cloud-x-fix-factions` | - | IN PROGRESS | - | - |
| fix R2 #2/#3/#10: one defeat one consequence, promised outcomes delivered, permadeath words | `claude/cloud-x-fix-defeat` | - | IN PROGRESS | - | - |

### Before the audit (kept for reference)

**`claude/cloud-x-all` @ `97976db3` is READY for the PC** (all five parts merged; contains `origin/claude/trial-stage3`
`c416fbbc` and `origin/claude/overhaul-integration` `29f4c86d`; gates green on this merge). `chronicle/` and
`data/config/schema.json` untouched: no DLL rebuild needed, goldens unchanged. Headless Linux only: nothing is
GPU-verified.

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| 0 reach audit + ValleyLife hook | `claude/cloud-x-reach` | `e0cb6679` | READY (in all) | `test_valley_life_hook` 5/5 | `docs/cloud/x/REACH.md` (before and after tables); 7-line hook in `living_valley.gd` (candidates, prompt, use, frame) |
| 1 skills and perks | `claude/cloud-x-skills` | `113948e6` | READY (in all) | `test_life_skills` 12/12 | `docs/cloud/x/skills.md` photos 1-5: post swings (stamina groove), skill toast, drill-master card (~x43.5 z17.4), forge-shift toast, K sheet card lengths. Outside: `actors/player/rig_actor.gd` (stamina mult), `combat/action_fsm.gd` (draw speed), `combat/dungeon_fight.gd` (reach/poise/pierce); **PC lane** `ui/models/character_inventory_model.gd` + 12 `en_ui.json` keys |
| 2 factions | `claude/cloud-x-factions` | `1b96bfec` | READY (in all) | `test_life_factions` 15/15 | `docs/cloud/x/factions.md` photos 1-8: banner at the hall (moved at the merge to `cottage_ne`, centre x10.5 z-31.5), join/door refusals, members' rooms, crier toast + notice board, cheaper stall. Outside: `valley_rank_verbs._watch_shift`, `surfaces/valley_surfaces.gd` buy_price relief, `FactionLedger.lapse_policy` |
| 3 companions | `claude/cloud-x-companions` | `1e9a69b4` | READY (in all) | `test_life_companions` 11/11 | `docs/cloud/x/companions.md` photos 1-7 (Hilda and Alden now 6 m either side of the Flagon door, 2 m out). Outside: `combat/warband/valley_war_band.gd` (`_member_fell` + 3 funcs), `CompanionParty` gear/camp_rest |
| 4 property | `claude/cloud-x-property` | `aee9dbbf` | READY (in all) | `test_life_property` 15/15, `test_m_valley_homes_rules` 7/7 | `docs/cloud/x/property.md` photos 1-8: Eastgate Cottage (x32.75 z-11.75) for sale, furnishing props (bench, planter, lamp post, barrel). **Behaviour fix:** `valley_session.advance_world_days` moved the Chronicle twice a day roll (a night cost two days); now once |
| 5 law | `claude/cloud-x-law` | `a7d9a3e8` | READY (in all, with the merge fix) | `test_life_law` 22/22 (twice on the merge) | `docs/cloud/x/law.md` photos 1-5: lock-up pen (~x56 z-10), the hooded fence behind the Flagon 19:00-05:00 (~x-28 z-29; **his body was not built headless: check it renders**), assize 3.5 m W of the waystone, well drop, honest stall refusing. Outside: `valley_deeds.gd` record/steal, `valley_deeds_presenter.gd`, `TrialSim`/`DisguiseSim`/`CrimeWitness` small additions; `docs/FORK_DRIFT.md` regenerated |

**Gates on the merge (`claude/cloud-x-all`):** data_tools_ci 70/70; overhaul_checks OK (report-only, 2 PASS / 4
NEEDS_PC); save_audit `--check` OK (481 entry points, 228 rows); theme_lint 13067 = baseline, 0 T01/T02; raw_rng 0;
l10n `--strict` 0/0; input_lint `--strict-raw` 0; config_reach 0 errors; fork_drift fresh. All seven life suites
green (registered in `run_godot_headless_ci.ps1`; `test_life_law` takes ~12 min, mostly real-time waits). Wider:
first_ten_minutes 8/9 (TM04, known), unified_playable_audit 28/28, rank_verbs_live, manor_live, town_crisis,
valley_vitality, warband_live, extended_wiring_save, ws7_economy, valley_deeds_live, p6b_live_combat, ws5b
watch_pursuit, valley_crime_chain, ws5c one_purse, valley_polish 21/21, player_words 4/4 all green. Not run: the
full `-Profile core` sweep.

**Pre-existing, not ours (seen on the base `e0cb6679`):** `ui/models/tests/test_all_31_models_multi_theme_and_l10n`
20/25: missing `directive.kind/hint.declare_war:<id>` strings in `CivicCardsModel` (Stage 3 C21; PC lane `game/ui`).

**Fixed at the merge:** the realm's hall and the house for sale both used `cottage_e` (hall moved to `cottage_ne`);
an unpaid Flagon rest told the player they slept (now it names the room price, `living_valley.action_rest_tavern`);
`test_life_law` was flaky when a theft lifted one ware (now earns its room money at the forge first).

**Follow-ups (not built):** a perk unlocking during play (code path shared with the level toast); perk verbs and the
riposte window in combat; a drill-master body; `declare_truce`/`charter_guild` effects and watch bodies for
fund_watch; the K sheet promote button still skips the hall's dues (PC lane `game/ui`); a death in a real fight and a
walk-out at broken staged end-to-end; inheritance (`record_notable_death` has no live caller); escaping the lock-up,
laundering, the heist sim, more assize defences; voxel structures for the assize and lock-up. `test_life_factions`
calls `action_rest_tavern()` after walking to the Flagon's rest point instead of pressing E there.

## Log

- **2026-12-21 ~20:55 UTC:** Session start. Base `origin/claude/trial-stage3` (`c416fbbc`) per INBOX_X. Linux toolchain bootstrap running; reach audit (`docs/cloud/x/REACH.md`) in progress.
- **2026-12-21 ~21:35 UTC:** Linux toolchain OK (Godot 4.8-beta5, 3 .so built, import clean). Reach audit pushed (`docs/cloud/x/REACH.md`): XP from hits, rank verbs at two cards, war band bodies, the estate at the waystone and witnessed theft/arrest are reachable; perks have no effect in play, recruiting/joining/promotion/trials are panel-only, motions never resolve, no reputation-gated door, no house in town, no world stash, no prison time, disguise unread, fences and syndicates headless-only. Added `ValleyLife` (a provider hook on the interact key) and `tests/life/life_journey.gd` (New Journey + walk/press/card helpers). Five parts started in parallel worktrees.
- **2026-12-21 ~22:35 UTC:** Part 3 companions done (`1e9a69b4`): six companions wait in town with terms; four join and follow as war-band bodies; approval spoken after deeds; camp at night; lent weapons change the body's family; parting and death with words. Wired but not staged end-to-end: a death in a real fight, a walk-out at broken.
- **2026-12-21 ~23:30 UTC:** Parts 1 skills, 2 factions, 4 property done on their branches; merged with 3 companions into `claude/cloud-x-all` (`bf803612`). Clash fixed at the merge: factions' hall and property's sale both used `cottage_e`; the hall moved to `cottage_ne`. Law still in progress. Not READY yet: needs the law part, the full life suite on the merge, the wider valley suites against the `advance_world_days` fix, and a re-merge of `claude/overhaul-integration` when it moves (still `29f4c86d`).
- **2026-12-21 ~23:45 UTC:** All four merged parts green together on `claude/cloud-x-all`; wider valley suites green against the `advance_world_days` fix (only the known TM04). Found pre-existing on the base: `test_all_31_models` 20/25 (C21 declare_war strings). Integration still `29f4c86d`.
- **2026-12-22 ~00:10 UTC:** Part 5 law done on its branch (22/22) and merged (`16511ec9`). On the merge: data_tools 70/70, overhaul OK, all lints 0/baseline, save_audit OK; skills 12/12, factions 15/15, companions 11/11, property 15/15, homes 7/7, hook 5/5, watch_pursuit, valley_crime_chain, deeds_live, one_purse, unified audit 28/28 green; first_ten_minutes only TM04 (known). `test_life_law` 15/22 on the merge: the night rest after buying the disguise does not happen (the fence's card stays open). Moved Hilda and Alden off the Flagon's rest step (not the cause); probing.
- **2026-12-22 ~00:50 UTC:** Law failing on the merge was a flaky test (one lifted ware left 2 coppers, too little for a room, and the rest failed silently). Fixed the test, and the game's misleading rest toast; law 22/22 twice. REACH.md after-table added. `claude/cloud-x-all` `97976db3` READY.
- **2026-12-22 ~09:35 UTC:** New session. INBOX_X read (QA audit 1, AUDIT1_ORDERS: X owns items 4, 7, 9). Linux toolchain OK on `cloud-z-all` `7e1c3003` (Godot 4.8-beta5, 3 .so, native smoke OK). Three repairs started in parallel worktrees, one branch each, each reproduced first by player input as QA did.
- **2026-12-22 ~10:15 UTC:** INBOX_X round 2 read. Added to fix-crime: the loan default on the one wanted record. Added to fix-forge: drill-master lesson jumps, timber post that never teaches (if small). New branch `claude/cloud-x-fix-defeat` for round 2 #2, #3, #10. Round 2 #7 (striking townsfolk) is an owner decision: not built, the crime repair will say what it takes.
- **2026-12-22 ~11:45 UTC:** fix-forge done (`e66f68b1`): one bound for the shift and the grooming in `ValleySkillLessons` (saved, once until the next 06:00), every route through `_handle_day_labour`, time paid on the living clock. Lessons 10+2/level; the post says it teaches only to 15. Four tests that farmed the forge (life_property PR4, N home/weave/family) now work one shift and credit other days by code, commented. Seen on the unfixed base too: `test_life_law` LW19/LW21 red (fix-crime takes them). `cloud-z-all` moved to `4cdf9647` (tracks `.import` files now): building a verify tree to re-run every fix on the fresh merge.
- **2026-12-22 ~12:30 UTC:** fix-forge merged with `cloud-z-all` `4cdf9647` (clean) and pushed (`20228c37`): READY for Z. Cosmetic seen: a refused second shift within 1 s of the first stacks the success toast under the refusal (Z's stacking), harmless.
- **2026-12-22 ~13:00 UTC:** fix-companions and fix-crime done on their branches (reports in the table). Striking townsfolk (R2 #7, owner decision) not built: it needs residents as melee targets, an Assault/Wound deed on a hit through `ValleyDeeds.record`, and the resident's reaction. Old saves: fines posted before the crime fix join the one record only when paid. Found: X's own `test_life_factions` is 8/15 on cloud-z-all (same on the unmodified tree, once SIGABRT): new branch `claude/cloud-x-fix-factions` started from `4cdf9647`.
