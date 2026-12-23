# STATUS WE: weather that acts, seasons, horses as goods, poaching, household skills

Base: `origin/claude/one` `ad69750d3`. Headless Linux only; any render is `llvmpipe / NOT GPU-verified`. The toolchain script works here (12 minutes from nothing).

## Now
| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| 1 what reads the weather | hub `docs/cloud/we/REACH.md` | - | done | - | - |
| core: `WeatherActs`, the ground (wet, snow, ice, passes), a true forecast, knob `weather.consequences` (staged) | `claude/cloud-we-core` | `7e9fe3e8e` | done, others build on it | `test_weather_acts` 32/32, planted; Chronicle goldens 6/6; theme_lint at baseline after a rename being tested now | - |
| 2a fire, lightning, arrows | `claude/cloud-we-fire` | - | in work | - | - |
| 2b, 3 sight, people and beasts, signs | `claude/cloud-we-sight` | - | in work | - | - |
| 2c, 4 mud, passes, caravans, seasons, ice | `claude/cloud-we-roads` | `204ce80c2` WIP | in work | - | - |
| 5, 6 horses as goods, poaching | `claude/cloud-we-horse` | `9b21079d1` WIP | in work | - | - |
| 7 skills follow the household | `claude/cloud-we-house` | `6658687e9` | works; neighbours running | unit 7/7, from New Journey by keys 8/8, planted | nothing new is drawn |
| 8 a bot's stormy week and winter month | - | - | after the parts are joined | - | - |

**For the PC:** a knob was appended to the schema, so `chronicle/src/knob_ids.h` changed (generated): the DLLs need a rebuild when this comes in. The roads part adds a Chronicle command (`OP_ROAD_WEATHER`): the game tells it the real weather, so caravans and the sky agree.

## Log
**2026-12-23 06:40 UTC.** My first core commit (`e68ffbd0c`) broke all six Chronicle goldens: the knob's row was not marked staged and went into every state hash. The roads part found it; mended in `7e9fe3e8e`, goldens 6/6 again. Nobody should take a WE branch from before it. The base's `copy_write_lint` red (`test_street_net.gd:176`) is Z's, known.
**2026-12-23 07:20 UTC.** Core pushed; four parts started side by side. Notes written to N and X before touching the horse and the law.
**2026-12-23 05:50 UTC.** First session started. Brief, plan and inbox read.
