# Cloud Duet Status (Remote Linux Cloud Sessions)

Master in-repo handoff: `docs/CLOUD_DUET_HANDOFF.md` on branch `origin/claude/overhaul-integration` (`262be852`; code tip `b0a01e7b`).

## Now

| Branch | Tip SHA | Base Integration SHA | Status | Linux Gates Verified | PC Action Flags |
| --- | --- | --- | --- | --- | --- |
| `claude/duet-integration` | `c50bd8a7` | `262be852 (b0a01e7b)` | `READY (staging)` | data_tools_ci 68/68, overhaul_checks_ci 69/69 + report OK, shipped_cache_check PASS (14 files byte-equal), save_audit --check OK (423), stringname lint 9/9, test_region_pages/readers 35/sites/far 25/safety 83 PASS, test_draw_call_count 38/38, test_overhaul_p4_valley_world 10/10 (was 9/10 on b0a01e7b), test_defeat_order 3/3, test_register_ops_order 2/2, test_combat_rules 55/55, test_election_campaign_sim 12/12, 0 SCRIPT ERROR | pure GDScript/data/Python; no DLL, no rebake. Holds cloud-d-pagescheck f45d3dcc, cloud-c-determinism ab4efed0 (FORK_DRIFT regenerated), cloud-d-drawcalls3 1ddf624d (kept b0a01e7b's readers test), + election ops StringName order fix, settlement_draw_calls SAVES.md row, P4-06 bestiary draw ranges (port of cloud-c-integ-fix) |

## Log

### 2026-12-19 ~16:30 UTC — Track 1 quick wins staged on `claude/duet-integration` (`c50bd8a7`)
- Linux toolchain bootstrapped from scratch (Godot 4.8-beta5, realm_voxel/chronicle/realm_figure .so, import OK, native smoke OK).
- Merged `cloud-d-pagescheck` (`f45d3dcc`, clean), `cloud-c-determinism` (`ab4efed0`; `docs/FORK_DRIFT.md` regenerated with `fork_drift --write-doc`, `--check` fresh), `cloud-d-drawcalls3` (`1ddf624d`; kept `b0a01e7b`'s `test_region_readers.gd`, same digest `dde65441bdbb1b43`).
- Found and fixed after the merge: (1) the new StringName lint caught `ElectionCampaignSim.register_ops` sorting op names by address -> ordered by text like LivelihoodsSession (`be33d9e3`); (2) `game/tools/perf/settlement_draw_calls.gd` writes JSON and had no `docs/SAVES.md` row -> added (`save_audit --check` 423 OK).
- `test_overhaul_p4_valley_world` was **9/10 on `b0a01e7b`** (P4-06: LairMatter + 4 occupant crowds unranged): the bestiary's draw ranges from `cloud-c-integ-fix` (`5277498c`, `79fb4214`) had been lost in an earlier merge. Ported the draw-range lines only -> 10/10 (`c50bd8a7`).
- `HamletPeople._expand` string-vs-array (Track 4.1): already fixed on integration by `7c78c47a` (`test_hamlet_people_names` 8/8); nothing to do.

### 2026-12-19 (Initialized on PC before Cloud Duet launch)
- `origin/claude/overhaul-integration` is pushed at **`262be852`** (code tip **`b0a01e7b`**): 7 of 10 PC lanes merged (`creatures`, `scenes`, `combat-anim`, `combat-feel`, `weapons`, `first-look`, `settle`), 14/14 byte-identical `game/shipped_cache/*.bin` rebaked (`test_shipped_cache_fresh 2/2`), `theme_lint` shrunk (`12,937`, `21/21`), all 15/15 settlement & region suites PASS (`0` script errors), `save_audit 422/422`, `input_lint 0/1,122`, `datalint 328/0/0`.
- Remote Cloud Duet sessions: update this file (`STATUS_DUET.md`) on `origin/claude/cloud-hub` AND commit docs-only progress updates to `docs/CLOUD_DUET_HANDOFF.md` + `docs/CLAUDE_RESUME_HANDOFF.md` on `origin/claude/overhaul-integration` after every completed milestone!
