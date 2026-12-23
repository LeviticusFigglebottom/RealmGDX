# STATUS WE: weather that acts, seasons, horses as goods, poaching, household skills

Base: `origin/claude/one` `ad69750d3`. Headless Linux only; any render is `llvmpipe / NOT GPU-verified`. The toolchain script works here (12 minutes from nothing).

## Now
| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| 1 what reads the weather | hub `docs/cloud/we/REACH.md` | - | done | - | - |
| core: `WeatherActs`, the ground (wet, snow, ice, passes), a true forecast, knob `weather.consequences` | `claude/cloud-we-core` | `e68ffbd0c` | done, others build on it | `test_weather_acts` 30/30, planted | - |
| 2a fire, lightning, arrows | `claude/cloud-we-fire` | - | in work | - | - |
| 2b, 3 sight, people and beasts, signs | `claude/cloud-we-sight` | - | in work | - | - |
| 2c, 4 mud, passes, caravans, seasons, ice | `claude/cloud-we-roads` | - | in work | - | - |
| 5, 6 horses as goods, poaching | `claude/cloud-we-horse` | - | in work | - | - |
| 7 skills follow the household | `claude/cloud-we-house` | - | in work | - | - |
| 8 a bot's stormy week and winter month | - | - | after the parts are joined | - | - |

**For the PC:** a knob was appended to the schema, so `chronicle/src/knob_ids.h` changed (generated): the DLLs need a rebuild when this comes in. No Chronicle rule reads the knob; goldens not run yet.

## Log
**2026-12-23 07:20 UTC.** Core pushed; four parts started side by side. Notes written to N and X before touching the horse and the law.
**2026-12-23 05:50 UTC.** First session started. Brief, plan and inbox read.
