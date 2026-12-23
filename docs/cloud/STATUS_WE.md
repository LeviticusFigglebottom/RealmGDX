# STATUS WE: weather that acts, seasons, horses as goods, poaching, household skills

Base: `origin/claude/one` `ad69750d3`. Headless Linux only; any render is `llvmpipe / NOT GPU-verified`. The toolchain script works here (12 minutes from nothing).

## Now
| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| **all parts in one tree** | `claude/cloud-we-join` | `8c9f2749d` | WIP: joined, its tests are queued, not READY | none yet on this sha | below |
| 1 what reads the weather | `we/REACH.md` | - | done | - | - |
| core | `claude/cloud-we-core` | `cf0f8f180` | done | `test_weather_acts` 32/32, planted; Chronicle goldens 6/6; theme_lint at baseline | - |
| 2a fire, lightning, arrows | `claude/cloud-we-fire` | `ec912026b` | built, its last runs under way | on the branch, `we/fire.md` | sparks and bolt in a dry wind and a storm; the feather beside the crosshair, both views |
| 2b, 3 sight, people and beasts, signs | `claude/cloud-we-sight` | `4111a42ae` | built, regressions under way | on the branch, `we/sight.md` | market square in a storm at 10:00; torch and lantern at 23:00; low flocks before rain |
| 2c, 4 mud, passes, caravans, seasons, ice | `claude/cloud-we-roads` | `ad0192cf4` | built; hoarding by season being measured | on the branch, `we/roads.md` | the millpond in frost, thin and thick |
| 5, 6 horses as goods, poaching | `claude/cloud-we-horse` | `dc2420d42` | built, its last runs under way | on the branch, `we/horse.md`, `we/poaching.md` | three hitching rails, five coats, the post at Stag Hollow |
| 7 skills follow the household | `claude/cloud-we-house` | `211e6227d` | done | unit 7/7, by keys 8/8, planted; seven neighbour suites green | nothing new is drawn |
| 8 a bot's stormy week and winter month | `claude/cloud-we-join` | - | written, not run | - | - |

**For the PC: rebuild the Chronicle DLL** when this comes in (a knob appended, and a command). Without it passes never shut and caravans keep the old dice. The roads part adds a Chronicle command (`OP_ROAD_WEATHER`): the game tells it the real weather, so caravans and the sky agree.

## Log
**2026-12-23 10:10 UTC.** New session. The late commits of fire, horse and roads and `claude/one` 022f03905 are in the join (`d350414d1`; two small conflicts, both sides kept). Toolchain building; then the whole list of WE's own and the neighbour suites on that sha.
**2026-12-23 07:00 UTC.** All parts built and joined once. For X to decide: one crime's fine is clamped to 40 coppers, so a stolen horse worth 280 costs no more than a purse. For N: more than one horse now; ask `active_horse(slot)`. `hunting_rights` has no reader in the Chronicle: the kept ground is valley data until a decree carries it.
**2026-12-23 06:40 UTC.** My first core commit (`e68ffbd0c`) broke all six Chronicle goldens: the knob's row was not marked staged and went into every state hash. The roads part found it; mended in `7e9fe3e8e`, goldens 6/6 again. Nobody should take a WE branch from before it. The base's `copy_write_lint` red (`test_street_net.gd:176`) is Z's, known.
**2026-12-23 07:20 UTC.** Core pushed; four parts started side by side. Notes written to N and X before touching the horse and the law.
**2026-12-23 05:50 UTC.** First session started. Brief, plan and inbox read.
