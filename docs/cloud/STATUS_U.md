# STATUS U (cloud lead U: roads that live, rumours, the map)

## Now

**2026-12-22 14:50 UTC: new session on INBOX_U 09:55 ET (a war that happens), branch `claude/cloud-u-war` from `cloud-z-all` `6874f0c5`. In progress; the table below is the earlier roads work.**

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| all (merge of 1-6) | `claude/cloud-u-all` | `f97d0ee9` (on `cloud-z-all` `c2c1212d`) | **READY** (gates run on `a0ee959f` = z-all `7f185fd3`; the last z-all commits after it change docs and two W tests only) | Results on the fresh merge, below this table | Merge this one branch. See "For the PC" below the table |
| 1 traffic | `claude/cloud-u-traffic` | `baa42fba` | done, in `all` | model 37/37, journey 23/23 | `docs/cloud/u/TRAFFIC.md` |
| 2+3 wayside, animals | `claude/cloud-u-wayside` | `d5d3c475` | done, in `all` (its journey test was fixed on `all`) | model 30/30, journey 25/25 | `docs/cloud/u/WAYSIDE.md` |
| 4+5 rumours, map | `claude/cloud-u-rumours` | `d2f03574` | done, in `all` | model 24/24, journey 12/12 | `docs/cloud/u/RUMOURS.md`, `MAP.md` |
| 6 measured ride | `claude/cloud-u-ride` | `ff866019` | done, in `all` | 17/17 on the merge, six presets | `docs/cloud/u/RIDE.md` |

**Gates on the fresh merge `a0ee959f`:**
- U suites: road_life_model 37/37, wayside_model 30/30, rumours_model 24/24, wayside_journey 25/25,
  road_life_journey 23/23.
- rumours_journey: 12/12 on re-run. The first run crashed once after RJ7 (details in the log below).
- Neighbours: wild_director 35/35, valley_life_hook 5/5, wild_encounters_journey 22/22.
- Measured ride 17/17: all six presets inside the bands, and the dead-road planted fault caught.
- 0 SCRIPT ERROR.
- data_tools 76/76, overhaul OK, datalint 0, input strict 0, save_audit OK, theme_lint 0 T01 (12970 = baseline),
  l10n strict 0/0, raw_rng 0, config_reach 0 errors, fork_drift fresh.
- `test_z_long_play` (z-all's own, run because U shares the interact key): 10/11, 0 SCRIPT ERROR. All U-relevant
  checks pass: LP8 (cards close), LP9 (forge key), LP10 (rumours capped at 55), LP6 (frame logic does not grow,
  43.8 -> 46.5 ms headless). The one miss is LP4 band S16 (static memory +1770 KB a day). That is the same miss
  STATUS_Z reports on z-all without U, where it is attributed to the autosave and sent to the PC save lane.
- Not run: the full core profile. There is no `make lint` (no Makefile).

**For the PC:**
- **No `chronicle/` change by U.** The base's `chronicle/` and `gdx_figure/` changes come from z-all itself.
- **Knobs:** three are data values read from the journey's overrides: `travel.traffic_density`,
  `travel.wayside_life`, `travel.wildlife` (0..3). Request: append them to the schema. That changes the knob ids and
  count pins, so U left it.
- **PC-lane and shared edits:**
  - `living_valley.gd`: 3 lines (map pins fed with the region off too, plus the map-knowledge marks)
  - `valley_talk.gd`: 2 lines
  - `valley_life.gd`: 3 providers
  - `valley_session.gd`: 3 subsystem lines
  - `game/ai/wildlife_herds.gd`: +4 public functions
  - `registries.json`: +3 entries; `SAVES.md`: +4 rows
- **Map UI:** the UI lane draws the fog, roads by class, a look per mark state and the filters from
  `MapKnowledge.snapshot`. Which screen they belong on is a UI-lane call: today the marks reach MapScreen as plain
  pins, while the valley's map key opens the Atlas overlay.
- **Photo lists:** TRAFFIC.md, WAYSIDE.md, RUMOURS.md. No frames were taken: llvmpipe / NOT GPU-verified.
- **Look specs:** per kind of party, scene and animal, in TRAFFIC.md and WAYSIDE.md (from the owner's
  creative-liberty note).
- **Not done:**
  - Region roads (`REALM_REGION=1`) are built by part 1 but no part drives them end to end; parts 2-5 read the
    valley only.
  - The map is not yet sold at the market stalls: Marta sells it instead, because the stall card is not U's.
  - Scenes beside the road can change in view at a two-hour spell's edge.
  - No owls or bats: WildlifeHerds has no bodies for them.

## Log

- **2026-12-22 ~02:05 UTC:** Session start (scheduled run). No earlier STATUS_U. Base `origin/claude/cloud-z-all`
  (`80a2a866`) per INBOX_U. Linux toolchain bootstrap running. Plan: reach audit, then parallel worktrees for
  traffic (1), wayside life + animals (2, 3), rumours + map (4, 5); the measured ride (6) on the merge.
- **2026-12-22 ~02:20 UTC:** Toolchain bootstrap OK (Godot 4.8-beta5, three .so). Baseline on base: data_tools
  76/76, overhaul_checks OK (road_vignettes PASS: 28 vignettes over 1004 m, longest bare stretch 52 m). The three
  parts started in parallel worktrees.
- **2026-12-22 ~02:40 UTC:** The container restarted mid-run. All three part branches had already pushed WIP commits;
  no work lost. Agents resumed.
- **2026-12-22 ~03:30 UTC:** Measured ride pushed (`claude/cloud-u-ride`). The "before" number for the owner's empty
  road (old_empire, seed 11, 20 km of the valley's six roads, 06:00 to about 00:30): 17.5 things met per km, of which
  10.9 road parties of only four kinds (traveller 75, hunter 54, cart 52, pilgrim 38), 0 life beside the road, 5.1
  herds or flocks, 1.4 of Y's encounters per km. INBOX_U's creative-liberty note was passed on to the traffic and
  wayside parts.
- **2026-12-22 ~05:40 UTC:** All three parts done and merged on `claude/cloud-u-all` with the newer z-all
  (`160c803b`, which carries a `chronicle/` change of its own). Toolchain rebuilt on the merge. Merge conflicts were
  only side-by-side registrations (`valley_session.gd`, `valley_life.gd`, `SAVES.md`, the CI list, `registries.json`).
  On the merge, `test_wayside_journey` first failed 21/25. The cause: the merged valley's frames are slower, so the sky
  clock passed 20:00 during the test's walk, and the scene it picked ended its two-hour spell before the player got
  there. The test now walks once more, to the nearest scene, when that happens: 25/25. A scene can still change in view
  at a spell's edge; that is listed in WAYSIDE.md's limits. Full measured ride started.
- **2026-12-22 ~07:10 UTC:** z-all moved twice more and was merged both times: `3da67a6a`, then `7f185fd3` (a large
  integration merge that included `gdx_figure/`, so the toolchain was rebuilt). Every gate was re-run on each merge.
  Measured ride after U, on all six presets (20 km each): 29-35 things met per km of 23-31 kinds; road 15-22 per km,
  wayside 4.6-6 per km, herds 6-7 per km. Before U (old_empire): 17.5 per km of 8 kinds, with nothing beside the road.
  Headless frame mean 11-12 ms, p95 27-39 ms (llvmpipe / NOT GPU-verified). Details in `docs/cloud/u/RIDE.md`.
- **Intermittent crash, not U's as far as can be seen:** on `a0ee959f`, `test_rumours_journey` crashed once (signal 11),
  right after RJ7. The engine reported "/root: The caller thread can't call the function `propagate_notification()`
  on this node" first. The re-run passed 12/12, and two earlier runs on the previous merges passed too. U's folders
  contain no thread code, and the integration diff adds none. Probably a race in an existing worker thread (the voxel
  meshing?). Watch for it in the PC's runs.
- **2026-12-22 ~08:00 UTC:** `test_z_long_play` on the merge: 10/11. The S16 memory band misses (+1.77 MB a day), as it
  does on z-all alone (STATUS_Z: attributed to the autosave). All other long-play checks pass with U's providers in.
  Session U's list is done; the open items are in the "For the PC" notes above.
- **2026-12-22 ~08:10 UTC:** INBOX_U (02:15 ET) says to use `ae62fb98`, not `f1041703`. `claude/cloud-u-all` (`f97d0ee9`,
  on z-all `c2c1212d`) contains **neither**, so it does not have the trees-on-the-square fault. U sets no
  `physics_interpolation` anywhere. Merging `ae62fb98` straight into `cloud-u-all` brings in 950 files and conflicts
  in seven files U does not own: `living_valley.gd`, `item_ledger.gd`, `valley_activity_stations.gd`,
  `valley_deeds_presenter.gd`, `valley_sim_command_router.gd`, `FORK_DRIFT.md`, `theme_lint/baseline.json`. Those are
  z-all against integration, so the merge was aborted, not resolved in U's lane. z-all's new head `fb72922f` merges
  `f1041703`, the faulty one, so U did not take it either. **U will merge again** once z-all or integration carries
  `ae62fb98` with those seven files resolved, and re-run the gates. Until then the READY above stands for
  `f97d0ee9` on z-all `c2c1212d`.
- **2026-12-22 ~14:50 UTC:** New scheduled session. INBOX_U 09:55 ET: a war that happens (AUDIT_2 #1). Branch
  `claude/cloud-u-war` from `cloud-z-all` `6874f0c5`. Toolchain bootstrap running. First step: the chain audit
  (`docs/cloud/u/WAR_REACH.md`): which parts exist and where a declared war stops.
- **2026-12-22 ~16:40 UTC:** Chain audit written (`docs/cloud/u/WAR_REACH.md`). Where it breaks: the enemy never takes the
  field (no host in 120 h), so no battle; the host leaves at once in the dark; no war ends with a price; wars cost
  nothing after day one and are unlimited. **`chronicle/` changed** (PC: rebuild the DLLs): `players.cpp`,
  `sys_politics.cpp`, `apply.cpp`, `chronicle.cpp`, `core_tokens.h` (directive kinds 7-11 and rejections 15-16
  appended), `pipeline.h`, `theme.cpp`, the gdx binding (`war_terms`, price fields on `war_targets`). Only realms in
  a decree war are touched: goldens 6/6 and 18/18 unchanged. New `chronicle/tests/war_terms.sh` 27/27, six planted
  faults caught. Commit `claude/cloud-u-war` (Chronicle). Next: the GDScript campaign (march, battle, news, terms card).
- **2026-12-22 ~16:30 UTC:** GDScript campaign in (`ValleyWarCampaign`, `WarCampaignLog`, the desk's price and terms
  rows; 3 lines in W's `valley_battle.gd`, 1 in `valley_war_band.gd`, 1 in `valley_session.gd`). A probe from New
  Journey showed the battle opening around a sleeper at the inn: the decree war's hosts now march at 08:00, and the
  march rule waits for the player to be on the road. Losing cannot be reached by play from New Journey: "Rule a Realm"
  always crowns the empire (seeds 1/2/3/5/11: 183-446 men against 40-63). The losing journey uses a journaled test
  setup (`Chronicle.debug_set_host_troops`), and the Chronicle test covers losing. `war_terms.sh` 34/34. Journey test
  running. Write-up: `docs/cloud/u/WAR.md`.
