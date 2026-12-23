# STATUS PR

**2026-12-23, 02:15 UTC. For the lead: 1 and 2 are GREEN and ready for `claude/one` as their own batch: `claude/cloud-pr-rules` at `6f40c4862`** (base `claude/cloud-z-nextfix` cb5c70ed0; no `chronicle/` change).

## The rules batch
**For the player:** the world he picks brings its own rules into the valley, and Continue and Load keep them, his own changed rows included.

- **Rule by rule** (`test_preset_rules_by_rule` 3 of 3): 24 rules of five presets, each read off what lives by it (lairs, companies, weather, spell law, council, quest director, roads) and different from The Old Empire's; the same after Continue in a fresh session. Planted: with the old hand-over every reader is The Old Empire's again.
- **Hand-over and saves** (`test_preset_rules_reach` 7 of 7): the player's row wins; loading one journey over another puts the readers back.
- **A save without the field plays on by the rules it had** and does not get the field when saved again. `test_save_released_formats` 50 of 50.
- **Older suites on this branch, 16 of 16 green:** released formats, failed quick load, journey continuity, magic, quests, combat, menu offer, people, world, society, people save, extended save, ruler save, plots, town vitality, ways to begin. Save audit, theme, voice, raw RNG and config reach lints are clean.
- **One thing changes for The Old Empire too:** its rule says "high" for plots, but the council's model started at medium. New journeys now get what the menu shows.

**Not proved:** saves and loads were made by the session's own calls, not by the F5 and F9 keys. The full list was not run. Some readers (dungeon depth and set pieces, ruin frequency, fast travel) are checked where the rule is resolved, not by walking into a dungeon.
**Not read by anything in the valley while the country is off:** `world.size`, `world.dungeon_density`, `biomes.weights`, `biomes.overlay_rate`, `content.age_bias`. Eighteen further rules are lived by in the history alone.

## Next, on `claude/cloud-pr-differ` (holds the rules batch)
- **The people spoke of the wrong world.** Ruler, realm, safety and laws came from the cast file, the same in all six. Now they come from the living realms, and "What do you make of the rulers here?" can be asked (written long ago, never offered).
- **The notice board** leans to the world's own troubles: of 300 draws 70 are threats in the Dark Age, 28 in The Old Empire.
- `test_town_world` 8 of 8, `test_town_talk` 44 of 44. Older suites there: green so far; `test_journey_continuity` was killed for lack of memory on this box and is run again.

## Under way
| Part | Branch | State |
| --- | --- | --- |
| Six presets and six ways to begin by keys, `PRESETS.md`, blind-test driver | `claude/cloud-pr-look` | the untouched tree is being played |
| Centuries, determinism, opening prices with a ceiling band, government mix, his mark | `claude/cloud-pr-centuries` | economy and government repairs pushed, **not soaked yet** |

**Centuries before any change of mine** (six presets, ten seeds, 300 years, living models): five of six within every band; `frontier_colonies` misses effective realms in seeds 6 and 10, as in Z's run.
**Also found:** Free Cities has no free city, since `politics.government_mix` acts only on the v2 map; `world.river_density` and `world.lake_density` do nothing on New Journey's map.

Nothing here has been seen on a rendered frame.
