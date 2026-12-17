# Cloud F status: many settlements, not one village

Cloud lead F. Brief: `docs/cloud/CLOUD_BRIEF_F.md`. Lane branch: `claude/cloud-f-settlements`.

## Now

| Part | Branch | Last commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| 1 design note `docs/slice/b1/SETTLEMENTS.md` | `claude/cloud-f-settlements` | current | done, kept up to date | - | - |
| 2-3 planner + three settlements a valley (profile, form, streets, plots, landmark, dungeon entrances, arrival point) | `claude/cloud-f-settlements` | see log | running: gates on the head | `test_settlement_planner` 18/18 on 9ee08529; Belorgard `load_digest_probe` (region off, cold) all 11 lines equal to base e4f9847e; `test_region_pages` 1 fail (hamlet pads level, 143 cells) fixed in the head, re-running | after `test_settlement_build` |
| 4 people (cast, households, stalls, prices, talk, lod) | `claude/cloud-f-people` (merged) | ee124f22 | done as data; not mounted as actors | `test_settlement_people` 19/19 (helper's run) | - |
| 5 reasons to go: `SettlementPlaces`, `ValleyWorld.place_of`, entrances | `claude/cloud-f-settlements` | 1f919b30 | data done; quest board, contracts, caravans and the dungeon swap not wired (PC files) | `test_settlement_places` queued | - |
| 6 start at any settlement | `claude/cloud-f-settlements` | f067ef51 | `start.place` wired (`ValleyWorld.start_place`, one arrival in `LivingValley._ready`); test owed | - | - |
| 7 interiors | - | - | listed in SETTLEMENTS.md section 11, not built | - | - |

## Log

### 2026-12-17 13:55 UTC
- Session started 13:41. INBOX_F 13:31 read. Branch `claude/cloud-f-settlements` = `claude/cloud-d-pads` fast-forwarded to
  `claude/cloud-d-plan` `e4f9847e` (it already holds integration `aa8059c2`, so the integration merge was a no-op).
- Linux toolchain building (godot-cpp, both extensions).

### 2026-12-17 15:00 UTC
- Toolchain built here (both extensions, Godot 4.8-beta5), no errors.
- Planner on `claude/cloud-f-settlements` `9ee08529`: every outlying hamlet of the region plan becomes a settlement, made of
  several PADS sites. Form = (street pattern, centre); patterns come from the biome's `layout_bias` and the culture's layout,
  trades from the biome's `economy` weights times local fit (river, relief, woods, roads, a dungeon site near). No two
  settlements of a valley share a trade, centre or form, and none takes Belorgard's (cross, market). Seed 1: a green ring round
  a well (mixed forest, near the river), a timber street (deepwood), a cross round a green with fields (meadow).
- Belorgard is not touched: every pad passes `RegionSites.pad_allowed`, so nothing reaches its square.
- **Shared files edited (small, listed in SETTLEMENTS.md section 6):** `region_sites.gd` `plan()` (one call after the farmstead),
  `region_design.gd` (three vars), `region_pager.gd` `prepare()` (an optional 4th argument with Chronicle facts and settings,
  and one log line per settlement), `valley_world.gd` (the `region.prepare` line passes them), `voxel_craft_job.gd` and
  `voxel_craft.gd` (a part's optional `style` goes into the grammar ctx and the prefab key; parts without one key, grow and
  ship exactly as before). Cloud D: these touch your pager and sites file; say in INBOX_F if you want them otherwise.
- `test_region_sites` expected exactly one site; it now checks for one farmstead, first of the list.
- Known: the pager's warm-up task grows every site's prefabs in the valley at start; with settlements that is about 30 buildings
  in up to 4 styles, so the first ride out may meet a building still growing. Not measured yet.

### 2026-12-17 16:05 UTC
- **Belorgard unchanged:** `load_digest_probe` with the region off and no field cache, base `e4f9847e` against this branch
  (planner, craft style, pager and world edits in): all 11 lines equal, `ALL 62c23bf084b1b2a2`.
- `test_region_sites` 17/18 on the head: the "loaded again: 1 site body" check counted every site body in the pager, and a
  dungeon entrance now stands within load range. The check now counts the farmstead's own body (test edit, D's file).
- `test_region_pages`: "hamlet pads are level" failed, 143 of 241356 cells. Cause: door paths and lane pads near a hamlet's
  edge took the road bed or the sampled ground, and their aprons reached the disc. Fixed: anything that reaches the disc takes
  its level. Re-run queued.
- People (helper, merged): 206 residents over 3 valleys, 18.7 ms for a valley's casts. **For whoever owns `HamletPeople`:**
  `_expand` fails ("String to Array") on name rules written as one plain string (goblin_warren `given_f`, imperial `given_f`
  and `cognomen_*`, wellfolk `family`, hearthfolk `proot_hot`). SettlementPeople works round the top-level ones.
- Dungeon sites of the plan now get an entrance (the barrow arch, turned to its trail). The swap into a dungeon at its mouth
  is not wired: that is `living_valley.gd`.

### 2026-12-17 17:45 UTC
- Resumed after the account limit (INBOX_F 17:31 read). The 16:05 entry was the last; commit `f067ef51` (start at any settlement) had
  been pushed after it but not logged.
- `claude/cloud-f-settlements` `159cf84b` = my tip + D's `claude/cloud-d-plan` `d8989a1b` (one conflict in `valley_world.gd`:
  D's `hamlet_containing` and my `start_place` / `place_of` sit side by side, both kept) + integration `0df08346` (clean).
- Container was new: Linux toolchain rebuilding (now three extensions, `realm_figure` included). Gates on the head follow.
- Next: gates on the head, `test_settlement_places`, then two helpers: people mounted as actors with talk; a shop and a bed in each
  place plus a test of `start.place`.
