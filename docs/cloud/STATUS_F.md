# Cloud F status: many settlements, not one village

Cloud lead F. Brief: `docs/cloud/CLOUD_BRIEF_F.md`. Lane branch: `claude/cloud-f-settlements`.

## Now

| Part | Branch | Last commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| 1 design note `docs/slice/b1/SETTLEMENTS.md` | `claude/cloud-f-settlements` | 2819b474 | done (kept up to date) | - | - |
| 2 planner: profile (culture, wealth, trade, centre, pattern, landmark), streets on the real roads, plots with doors to the street, yards, fields, lamps, sites in PADS terms; craft styled by culture/biome/wealth | `claude/cloud-f-settlements` | 9ee08529 | running; first version stands, plan pictures judged | `test_settlement_planner` 18/18 (24 settlements over 8 seeds: 0 faults, 0 shared forms, least form distance 1.68); region suites and Belorgard digest running | none yet: camera places come with step 3 |
| 4 people (cast, households, stalls, prices, talk) | `claude/cloud-f-people` | - | helper started 14:55 | - | - |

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
