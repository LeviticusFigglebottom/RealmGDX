# STATUS GT (cloud test runner)

## Now
| part | branch | commit | state | gates | PC must look at |
|---|---|---|---|---|---|
| toolchain | claude/cloud-u-all | 0a3c534d | ready (11 min cold build) | - | - |
| REQ_1222_072325_lead | claude/cloud-u-all | 0a3c534d | answered: all PASS | test_rig, test_m6_integrated, data_tools | - |

## Log
- 2026-12-22 07:40 UTC: GT session started (4 cores, 15 GB). No earlier STATUS_GT. Toolchain build started from 0a3c534d; picked REQ_1222_072325_lead.
- heartbeat 2026-12-22 07:40 UTC
- 2026-12-22 07:47 UTC: RES_1222_072325_lead pushed (test_rig PASS 123 s, test_m6_integrated PASS 25 s, data_tools 70/70 237 s, 0 SCRIPT ERROR, 0 orphans). Note for requesters: full-profile suites (e.g. test_m6_integrated) need --profile full in the runner; GT handles that.
