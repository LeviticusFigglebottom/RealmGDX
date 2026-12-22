# Cloud DB -> lead status (dungeon kinds and sizes, bosses, loot, difficulty, life after)

## Now
Updated 2026-12-22 16:20 UTC. Session started; base merged and pushed.

| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| base | `claude/cloud-db-all` | `18a1dfb3` | base: `cloud-u-all` + `cloud-z-all` + `overhaul-integration` + `prod-dungeons-wide` + `cloud-s-blueprints`, all merged clean | Linux toolchain OK; data_tools_ci 80/80; site suites 7/8 (below) | SM8 orphan, below |
| 1 kinds and sizes | `claude/cloud-db-kinds` (merged into `claude/cloud-db-all`) | `e87c589d` | done, not READY until fresh-merge gates | test_db_kinds 21/21, test_db_kinds_e2e 8/8, plan 109/109, entrance 129/129, story 112/112, room_blueprints 168/168, secrets 84/84, puzzles 23/23, region_entrances 35/35, sampler 300 dungeons 0 faults, blueprint_lint 426 / 0 errors | KINDS.md: the 12 entrance pieces in `site_entrance_frames.gd` as den and deep delve, temperate/cold/volcanic, day and dusk; slot 1 Fenunmere Court (haunted manor) mouth at noon, entry and boss rooms |
| 2 bosses | `claude/cloud-db-bosses` (merged into `claude/cloud-db-all`) | `c1cd37b4` | done, not READY until fresh-merge gates | test_db_bosses_unit 21/21, test_db_bosses_e2e 10/10, mount 19/19, story 76/76, boss_encounters 25/25, lints clean | BOSSES.md: slot 1 Black Wenna (survivor, intro, phase 2 side doors and escort, phase 3 fire), slot 3 Quorrin the lich (ward anchors, falling stones) |
| 3 loot | `claude/cloud-db-loot` (merged into `claude/cloud-db-all` @ `4f9390e0`) | `f2e6d2d3` | done, not READY until fresh-merge gates | test_db_loot_rules 15/15, test_db_loot_roller 15/15, test_db_loot_reach 8/8, loot_lint pytest 22/22, lints clean | LOOT.md photo list: reward toast L0R05 slot 1, boss toast L0R03, keepsake returned to Orin Forge, set ward line |
| 4 difficulty | `claude/cloud-db-difficulty` (merged into `claude/cloud-db-all`) | `5da9e4c8` | done, not READY until fresh-merge gates | test_delve_settings 65/65, test_delve_e2e 22/22 (also green on the merge with part 5), config_reach 0 errors, lints clean | **`chronicle/src/knob_ids.h` changed (new knob `dungeon.delve_setting`, id 324): the PC rebuilds the DLLs.** New Journey row "The places below"; two-line mouth prompt |
| 5 life after | `claude/cloud-db-after` (merged into `claude/cloud-db-all`) | `2bbac420` | done, not READY until the fresh-merge gates | test_db_site_after 36/36, test_db_after_reach 21/21, live_backend 8/8; datalint, save_audit, theme_lint, raw_rng, l10n strict, input strict, config_reach, fork_drift all clean | `docs/cloud/db/AFTER.md` photo list: a guarded mouth (brazier, guard), a resettled mine (lamps, cart), spoil heaps at a looted barrow, cold mist at a haunted crypt |
| 6 proof bots | `claude/cloud-db-bots` | - | WIP | - | - |

### Decision asked of the lead now
- **The region is still off by default** (`ValleyWorld.region_on()` reads `REALM_REGION=1`; nothing in the menu sets
  it). Without it no site dungeon, and so none of this lane's kinds, bosses or loot, is reachable from New Journey.
  DB builds and proves everything with the region on (as lane S did) and names this gap in `docs/cloud/db/REACH.md`.

### Found on the base (not DB's change)
- `test_valley_site_dungeon_mount` SM8 fails 17/19 after merging `prod-dungeons-wide` (18/18 on the merge just before
  it, `3a1297b5`): unmounting every level leaves an orphan region pager block, `Block_-2_0_1_2 (Node3D)` with a
  `voxel_overworld.gd` child (named in `region_pager.gd:742`). PC dungeons/region lane: the levels built ahead of the
  player or the pager's blocks are not freed or parented when the test counts orphans. DB does not loosen SM8.

## Log
- 2026-12-22 16:20 UTC: part 1 (kinds and sizes) done and merged: 12 new kinds (crypt, dragon_roost, beast_nest,
  insect_hive, oubliette, smugglers_cove, haunted_manor, ice_cavern, fey_hollow, cult_shrine, siege_tunnel,
  vault_library), 12 new factions on existing species, 177 new blueprints (~55 new props for the PC), size bands den /
  hold / delve / deep delve (a den: 2-3 rooms, 3-8 minutes, tier 1 only), size legible at the mouth (the reading's
  line, the entrance piece narrower for a den, waymark cairns growing with the band). One place, one name: the mouth
  prompt now names the dungeon's title. Gates on `cloud-db-all` after the merge: all 11 DB test files green, data_tools_ci
  82/82. Cherry-picked the PC's `5d8c2219` (defeat moves the sky clock too): config_live_defeat 8/8, delve e2e 22/22
  after it. DB fix: `test_db_bosses_e2e` BE4 was flaky (a signature tell had to land within ~12 blows); it now holds
  its blows in the last phase until a tell is seen (at most 60 rounds).
  Missing bodies for the PC monsters lane (KINDS.md): a true dragon, kobold-like servants, a hive worker, a gaoler,
  the household ghost lady, animated books. Not mounted: the new entrance pieces (the region's mouths are
  RegionSites prefabs); POIs crypt / smugglers_cove are not `dungeon_entry` (tagging them moves pinned region digests:
  PC region lane's call); deep delves need `dungeon.depth` 5-6 (default [1, 3]).
- 2026-12-22 12:45 UTC: gates on `claude/cloud-db-all` @ its head (parts 2-5 merged, before kinds): all nine DB test files
  green (bosses 21/21 + 10/10, after 36/36 + 22/22, delve 65/65 + 22/22, loot 15/15 + 15/15 + 8/8; 0 SCRIPT ERROR);
  `--only site` all PASS (mount 19/19 this run: SM8 is intermittent, the PC's `claude/prod-dungeons` fix awaited);
  data_tools_ci 81/82 -> mod_lint missed life after's two files, registered, green; overhaul_checks_ci OK. INBOX
  04:10 ET answered: re-clear bounty gated; BOSSES.md says what BossEncounterSim still does (the ledger's tactics card
  is the one place a boss can still be fought twice: proposal for the PC UI lane to drop its two fight verbs); one name
  for one place goes in with the kinds merge (the prompt takes the plan's title).
- 2026-12-22 11:40 UTC: part 2 (bosses) done and merged: 23 bosses keyed by kind/faction/body (`data/dungeons/db/bosses.json`),
  2-3 phases each with tells and room actions (adds, dark, collapse, flood, fire, ward), a weakness learnt from a rumour,
  a book (loot's `book_teaches`), a survivor or a record in the level; other ways out (bargain, spare, leave, seal and
  starve) saved; named kills reach BossEncounterSim (one owner of named bosses and relics; relics claim through loot's
  uniques registry; prefix "Wyrmbane" renamed "Wyrmsorrow"); the dragon over its towns (prices x1.15 at most, 3 towns,
  raid days, news). DB lead fix on `cloud-db-all`: a site re-cleared after life after retook it paid the first
  bounty again (250 cp); now the town's thanks, 40 cp (`after_rules.json` caps), checked by AR8 with a planted fault.
- 2026-12-22 10:30 UTC: parts 3 (loot) and 4 (difficulty) done and merged into `claude/cloud-db-all` with part 5.
  Difficulty: knob `dungeon.delve_setting` (Lantern lit, Wayfarer = as before, Old blood, No quarter) changes foes'
  wits, numbers, damage, tells and supplies, never health; reading at the mouth; party scaling; a fall below becomes
  a told and saved story (extends `ValleyDefeat`). Loot: reward rooms and bosses give few meant things (22 uniques,
  5 sets, tools, books, charts, 8 keepsakes wanted back in Belorgard) and coin/goods by who lived there, all through
  two new ItemLedger commands and the one purse; replaces the ripple's random weapon and the old random chest where
  a site has a plan. Found by part 4, not DB's to fix: **a loaded journey has empty `GameSession.config_overrides`**,
  so every journey knob (`combat.difficulty`, `combat.defeat_outcomes`, ...) falls back to default after Continue;
  the delve setting keeps its own copy in the journey record. Owner of config and saves, please look.
- 2026-12-22 08:55 UTC: part 5 (life after) done: `SiteAfter` state machine (re-settled, guarded, looted, haunted,
  retaken, reinforced; at most 2 changes a day, 3 hostile, 4 per site, cool-downs), new occupant plans, mouth prompt,
  banner and bounded town talk (`resident_talk.gd _show` hook). Edits outside DB folders: `site_dungeon_save.gd`
  (after field), `valley_session.gd` (progress, days, roster), `valley_site_dungeons.gd` (roster, prefetch, banner),
  `living_valley.gd` (`interact_prompt`, `site_dungeon_room_tick`), `game/dialogue/resident_talk.gd` (`_show`).
  Open: a re-cleared site pays the clear bounty again (DB will gate it at integration); mouth prompt names the POI,
  banner names the plan title (two names for one place, predates DB).
- 2026-12-22 08:20 UTC: Linux toolchain built (Godot 4.8-beta5, three .so). Baseline: data_tools_ci 80/80; `--only site`
  all pass but the mount test SM8 (above). Five parts running in parallel worktrees: kinds, bosses, loot, difficulty,
  life after.
- 2026-12-22 07:27 UTC: started. Read brief and inbox (welcome only). Base merged without conflicts.
