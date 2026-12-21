# STATUS V (cloud lead V: the v2 world map ready to be the default)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| 1. Cold presets keep their people | claude/cloud-v-work | - | investigating | - | - |
| 2. Shattered provinces fire reach | claude/cloud-v-work | - | queued | - | - |
| 3. world_sites_test v2 failures | claude/cloud-v-work | - | investigating | - | - |
| 4. 6/6 on v2 (WORLD_VITALITY) | claude/cloud-v-work | - | baseline soak running | - | - |
| 5. Map: stripes, islands, roads, cultures | - | - | queued | - | - |

## Log

### 2026-12-21
- 20:50 UTC: session start, no earlier STATUS_V. Branch `claude/cloud-v-work` from `origin/claude/duet-stage3` (032c6256).
  `chronicle_cli` builds on Linux. Baseline soak (v2 + living politics + living economy, probes) running.
- `world_sites_test` on stage3 (Linux) prints 0 failures (classic 9/9, v2 9/9). The "10 v2 failures" of
  PC_HANDOFF section 2 do not reproduce with the test as committed; widening to 6 presets x 10 seeds x years 25/100/300
  on v2 + living to find them.
