# STATUS PR

**2026-12-23, about 01:30 UTC.** Session started; reading and measuring. Base: `claude/cloud-z-nextfix` cb5c70ed0.

## Found so far
1. **A preset's own rules never reach the walked world** (read in the code; the test is written, not yet run). New Journey hands the valley only the rows the player changed by hand (`get_user_overrides()`), so what the preset itself sets for monsters, magic, companies, road encounters and climate shapes the history but not what the live readers get.
2. **The rules are not in the save** (read in the code). Continue from the title starts without them, the player's own rows included.
3. **Opening prices are the same everywhere** (measured with `chronicle_cli`, living politics and economy). At years 2 to 6, seed 11, 56 to 73% of all prices stand at the ceiling, about four times base, in all six presets. The bands of VISION 4.2 look only at the floor, so the soak does not show it.

## Now
| Part | Branch | State |
| --- | --- | --- |
| Rules reach the world and the save (1, 2) | `claude/cloud-pr-rules` | written and pushed, **not run**: the toolchain is still building |
| Six presets and six ways to begin, played by keys; `PRESETS.md`; blind-test driver | `claude/cloud-pr-look` | started |
| Centuries, determinism, opening prices (3), his mark | `claude/cloud-pr-centuries` | started; the soak of six presets, ten seeds, 300 years is running |

## Not proved
Nothing is proved in the game yet.
