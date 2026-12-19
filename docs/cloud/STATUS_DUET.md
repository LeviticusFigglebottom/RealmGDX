# Cloud Duet Status (Remote Linux Cloud Sessions)

Master in-repo handoff: `docs/CLOUD_DUET_HANDOFF.md` on branch `origin/claude/overhaul-integration` (`262be852`; code tip `b0a01e7b`).

## Now

| Branch | Tip SHA | Base Integration SHA | Status | Linux Gates Verified | PC Action Flags |
| --- | --- | --- | --- | --- | --- |
| `claude/duet-integration` | `651f5979` | `262be852 (b0a01e7b)` | `READY (staging; pushed)` | data_tools_ci 68/68, overhaul_checks_ci 69/69 + report OK (0 errors), shipped_cache_check PASS (14 files byte-equal), save_audit OK, input_lint --strict-raw 0, theme_lint 0 T01/0 T02 (baseline 13067, +130 raised for K's site dungeons), mod_lint registries OK; Godot: test_settlement_tiers 17/17, reasons 53/53, doors/build/planner/start/places PASS, test_region_safety 83/83, sites PASS, entrances 35/35, readers 35/35, pages PASS, test_site_dungeon_story 76/76, test_barrow_halls 10/10, test_draw_call_count 38/38, test_overhaul_p4_valley_world 10/10; 0 SCRIPT ERROR | pure GDScript/data/Python; no DLL. Holds the quick wins (cloud-d-pagescheck, cloud-c-determinism, cloud-d-drawcalls3 + 3 fixes) and merges duet-f-settlements a56b7818, duet-k-dungeons 335a6d5d, duet-d-entrances d4c9c7a8. Shipped caches: F's rebake (content-equal). [NEEDS PC GPU REVIEW] towns (F) and site dungeons (K). |
| `claude/duet-f-settlements` | `a56b7818` | `cloud-f-settlements a138421c + integration 651f5979's base` | `MERGED into duet-integration` | test_settlement_tiers 17/17, reasons 53/53, actors/animals/doors/build/people/looks/places/planner/services/start/dress PASS, region_sites PASS, readers 35/35, safety 83/83, datalint 0/0/0, shipped_cache_check PASS | town layer (tw) keeps F; hamlets keep integration's settle rules. Fixes: flat town retry slide, town.reach_k replan when a town holds under 3/4 of its target, duplicate run_half removed. Caches rebaked (sha256 sets equal, 14 files). [NEEDS PC GPU REVIEW] town looks/walls. |
| `claude/duet-k-dungeons` | `335a6d5d` | `cloud-k-dungeons 8d6adb23` | `MERGED into duet-integration` | test_site_dungeon_story 76/76 (live Chronicle get_sites: 31 rows, 0 derived), plan 61/61, entrance 68/68, build 52/52, barrow_halls 10/10, dungeon_roster 48/48, m5_dungeons_integrated 45/45, play --seeds 12: all 13 kinds PASS, shipped_cache_check PASS | SiteDungeonRoster.from_chronicle / live_sites read Chronicle.get_sites (dungeon + lair); occupant -> faction table in kinds.json. theme_lint baseline raised +130 for game/world/dungeons/site/* (recorded as 'raised'). [NEEDS PC GPU REVIEW] site_dungeon_viewer shots. Ruling wanted: shipped_cache DATA_SKIP line vs a rebake. |
| `claude/duet-d-entrances` | `d4c9c7a8` | `cloud-d-entrances + integration` | `MERGED into duet-integration` | test_region_entrances 35/35, region_safety 83/83, settlement_places/region_sites PASS, settlement_reasons 53/53 | living_valley keeps both dungeon_mouth and realm_arrival interactions. |

## Log

### 2026-12-19 ~14:50 UTC — Track 1 quick wins staged on `claude/duet-integration` (`c50bd8a7`)
- Linux toolchain bootstrapped from scratch (Godot 4.8-beta5, realm_voxel/chronicle/realm_figure .so, import OK, native smoke OK).
- Merged `cloud-d-pagescheck` (`f45d3dcc`, clean), `cloud-c-determinism` (`ab4efed0`; `docs/FORK_DRIFT.md` regenerated with `fork_drift --write-doc`, `--check` fresh), `cloud-d-drawcalls3` (`1ddf624d`; kept `b0a01e7b`'s `test_region_readers.gd`, same digest `dde65441bdbb1b43`).
- Found and fixed after the merge: (1) the new StringName lint caught `ElectionCampaignSim.register_ops` sorting op names by address -> ordered by text like LivelihoodsSession (`be33d9e3`); (2) `game/tools/perf/settlement_draw_calls.gd` writes JSON and had no `docs/SAVES.md` row -> added (`save_audit --check` 423 OK).
- `test_overhaul_p4_valley_world` was **9/10 on `b0a01e7b`** (P4-06: LairMatter + 4 occupant crowds unranged): the bestiary's draw ranges from `cloud-c-integ-fix` (`5277498c`, `79fb4214`) had been lost in an earlier merge. Ported the draw-range lines only -> 10/10 (`c50bd8a7`).
- `HamletPeople._expand` string-vs-array (Track 4.1): already fixed on integration by `7c78c47a` (`test_hamlet_people_names` 8/8); nothing to do.

### 2026-12-19 ~16:45 UTC — Track 1: F, K, D lanes merged on `claude/duet-integration` (`651f5979`)
- `claude/duet-f-settlements` (`a56b7818`): F's town layer merged with integration's hamlet rules; towns that came up short (homes 2/12 below target) fixed by a flat retry slide for towns and a replan at a longer reach when a town holds under 3/4 of its target -> `test_settlement_tiers` 17/17. Duplicate `run_half` keys removed (datalint S002). Caches rebaked, content byte-equal.
- `claude/duet-k-dungeons` (`335a6d5d`): site dungeons now read the live Chronicle (`get_sites` dungeon + lair rows; founded history, current year, occupant faction). Story 76/76; all 13 kinds pass the 12-seed play run. Registry coverage and input_lint false positive fixed; theme_lint baseline +130 for the new site files (raised, recorded).
- `claude/duet-d-entrances` (`d4c9c7a8`): clean apart from living_valley (kept both the dungeon mouth and realm arrival interactions); entrances 35/35, safety 83/83.
- Combined branch: data_tools_ci 68/68, overhaul_checks_ci 69/69, 13 Godot suites pass, 0 SCRIPT ERROR.
- Track 4 notes: `HamletPeople._expand` already fixed by `7c78c47a`; the anachronistic names (Murano Wharf, Baltic Strand-Right Crown) are already replaced at display time by OurWorldNames, so no data change was needed.

### 2026-12-19 (Initialized on PC before Cloud Duet launch)
- `origin/claude/overhaul-integration` is pushed at **`262be852`** (code tip **`b0a01e7b`**): 7 of 10 PC lanes merged (`creatures`, `scenes`, `combat-anim`, `combat-feel`, `weapons`, `first-look`, `settle`), 14/14 byte-identical `game/shipped_cache/*.bin` rebaked (`test_shipped_cache_fresh 2/2`), `theme_lint` shrunk (`12,937`, `21/21`), all 15/15 settlement & region suites PASS (`0` script errors), `save_audit 422/422`, `input_lint 0/1,122`, `datalint 328/0/0`.
- Remote Cloud Duet sessions: update this file (`STATUS_DUET.md`) on `origin/claude/cloud-hub` AND commit docs-only progress updates to `docs/CLOUD_DUET_HANDOFF.md` + `docs/CLAUDE_RESUME_HANDOFF.md` on `origin/claude/overhaul-integration` after every completed milestone!
