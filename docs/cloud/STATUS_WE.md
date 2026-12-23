# STATUS WE: weather that acts, seasons, horses as goods, poaching, household skills

Base: `origin/claude/one` `ad69750d3`. Headless Linux only; any render is `llvmpipe / NOT GPU-verified`. The toolchain script works here (12 minutes from nothing).

## Now
| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| **all eight parts, on `claude/one` 022f0390: READY** | `claude/cloud-we-crowd` | `8c3f98fe2731b2ba910073c189da8a6e9ee2bf0b` | READY | `data_tools_ci` 99/99 (two test files changed since), every script loads, WE tests all green, Chronicle goldens 6/6 and 18/18 | the list under this table |
| **the same with Z's next4 `818bd4e47` in it: READY** | `claude/cloud-we-next4` | `289dc97a1049f075010c4aa7eabcef4cb611cfab` | READY | WE's 18 tests, 16 neighbours of the settled conflicts (law, crime, talk, claim, service, saves, mounts), `data_tools_ci` 99/99 (98 in the run, signal_fit mended after), `chronicle_ci` ALL PASS | - |

`claude/cloud-we-join`, `-core`, `-fire`, `-sight`, `-roads`, `-horse`, `-house` and `-next3` are inside these: nobody needs them any more.

**`chronicle/` changed** (opcode, `RWTH` chunk and its bounds, a knob): the PC builds the DLL. Goldens 6/6 and 18/18 unchanged. Without it passes never shut and caravans keep the old dice; nothing breaks.

**Green on the tip or on the commits it adds only tests and pages to:** weather_acts, start_season, wind_shot, roads unit, horse unit, house unit, sight, sight journey 17/17, settlement_sky 19/19, horses e2e 64/64, horses by keys 30/30, poaching, fire weather, fire journey 24/24, roads e2e, ice, house e2e; the bot's week, month and save; its planted fault caught. About 70 neighbour suites.
**Red here and just as red on `claude/one`:** `n_land_e2e` (PEN), `n_needs_e2e` (NE07), `valley_deeds_live`, `m_deeds_live`, `life_companions` LC10, `health_and_minute` HM2, `unified_playable_audit` (menu), `walk_smooth` (far feet, the same 1.38), `valley_mounts` PERF (100.5 us there, 104.5 here).

**What the PC must look at (nothing was drawn here):** market square in a storm at 10:00, cloths over stalls, people under the eaves; torch and lantern at 23:00, both views; low flocks before rain; sparks from roof to roof and the bolt; the feather by the crosshair, both views; three hitching rails, five coats, the post at Stag Hollow, the forester; the millpond in frost, thin and thick; the waystone card with a shut pass (four lines). Exact places in `docs/cloud/we/*.md` on the branch.

**Not proved:** any frame; frame times on the PC; the slow-box runs of `valley_mounts` once met a wall on the open road (639 refusals), not again in the one rerun; other player slots than the local one are kept apart in the state but not played.

## Log
**2026-12-23 16:05 UTC. New session, begun on the lead's order of 10:55 ET:** `claude/cloud-we-country` = `claude/cloud-we-next4` with `claude/pc-one-batch5` b8ae65db5 taken in; on it each land's own weather in the open country, then the ledger's rows.
**2026-12-23 14:40 UTC. READY for Z, in its turn (after PR, MQ, CT, N, DB, DG):** take `claude/cloud-we-next4` if `claude/one` has become next4, else `claude/cloud-we-crowd`. The core profile as a whole has not run on either. `tools/op_lint/extension_classes.json` is a dump: after a merge that touches the Chronicle's binding, dump it anew.
**2026-12-23 13:50 UTC.** One more fault mended on the way: rain fell at two below zero. The arson suites (`crime_seen`, `ws5b_watch_pursuit`, `ws5c_one_purse`, `valley_quest_board`, `life_companions`) now ask for a dry sky first (`LJ.dry_sky`): a wet thatch only smokes. A lane whose test lights a fire will want the same.
**2026-12-23 11:55 UTC.** Tip `claude/cloud-we-crowd`. **Two faults a player meets, found by the bot and mended:** "Season you begin in" was never kept (all four seasons missed: a chosen winter opened at 28 degrees; it is in `claude/one` too); the season's prices did not hold at the other settlements' stalls. Weather that turned while he slept is now taken in before he wakes. Horses by keys 30/30, horses e2e 64/64, sight 17/17, ice, roads, house, poaching, fire (weather) green.
**For Z: `claude/cloud-we-next3` = this branch with your `cloud-z-next3` ae3aa30a taken in** (13 conflicts settled: your opcodes and knobs first, mine after; the road weather is SIM_CONTRACT 20.14 there). `chronicle_ci` on it: ALL PORTABLE GATES PASS. Its game suites have not run.
**Red on `claude/one` as well, not mine:** `test_n_land_e2e` PEN (eggs not offered at that hour), `test_n_needs_e2e` NE07 (the Flagon's room by the hatch's card), `test_valley_mounts` PERF (100.5 us there, 104.5 here, limit 100, on this box).
**Tests changed:** arson tests (`test_crime_seen`, `test_ws5b_watch_pursuit`, `test_ws5c_one_purse`) set a dry sky first: in their world it rains that day and the thatch only smokes.
**2026-12-23 10:35 UTC.** Newest tree: `claude/cloud-we-crowd` `8ebf7e33a` = the join on `claude/one` 022f0390, and on top of it: people of the other settlements go in from rain and storm and can be asked about the weather (`test_we_settlement_sky` 19/19, planted), and nine faults a cold review found, mended (a bought horse could be stolen from himself; the hole in the ice outlived F9; a deer shot from afar was a crime nobody had told him of; two charges for one horse; a crafted `RWTH` chunk could write past an array; and four smaller). **`chronicle/` changed once more (the reader's bounds): build the DLL from this tree.** Green so far: Chronicle goldens 6/6 and 18/18, all quick lints, op_lint, every script loads, WE's units, horses e2e 64/64, poaching e2e. Running: the rest of WE's journeys, the bot, 62 neighbour suites.
**2026-12-23 10:10 UTC.** New session. The late commits of fire, horse and roads and `claude/one` 022f03905 are in the join (`d350414d1`; two small conflicts, both sides kept). Toolchain building; then the whole list of WE's own and the neighbour suites on that sha.
**2026-12-23 07:00 UTC.** All parts built and joined once. For X to decide: one crime's fine is clamped to 40 coppers, so a stolen horse worth 280 costs no more than a purse. For N: more than one horse now; ask `active_horse(slot)`. `hunting_rights` has no reader in the Chronicle: the kept ground is valley data until a decree carries it.
**2026-12-23 06:40 UTC.** My first core commit (`e68ffbd0c`) broke all six Chronicle goldens: the knob's row was not marked staged and went into every state hash. The roads part found it; mended in `7e9fe3e8e`, goldens 6/6 again. Nobody should take a WE branch from before it. The base's `copy_write_lint` red (`test_street_net.gd:176`) is Z's, known.
**2026-12-23 07:20 UTC.** Core pushed; four parts started side by side. Notes written to N and X before touching the horse and the law.
**2026-12-23 05:50 UTC.** First session started. Brief, plan and inbox read.
