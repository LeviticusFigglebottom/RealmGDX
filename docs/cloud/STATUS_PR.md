# STATUS PR

**2026-12-23, 02:50 UTC. For the lead and Z: the rules batch is GREEN on `claude/one`'s own tree: `claude/cloud-pr-rules-one` at `6190b9f62`** (`claude/one` 533491564 + the batch; the one conflict, a row of `SAVES.md`, is settled). Take this one instead of `claude/cloud-pr-rules`. No `chronicle/` change, no new class, the shipped caches' key is untouched.
Run on it, 10 of 10 green: both rules gates (7 of 7, 3 of 3), released formats, journey continuity, people save, extended save, ways to begin, plots, quests, combat. The other suites named below were run on the older base only.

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

- **On this branch, written and not proved yet:** a merchant begins with a running shop of his own in Belorgard (QA: "A Merchant's Life has no trade"); `time.days_per_season` turns the weather's year and the people's talk; rivers and lakes are offered only with the map that has them (`world.generator` v2).

## Under way
| Part | Branch | State |
| --- | --- | --- |
| Six presets and six ways to begin by keys, `PRESETS.md`, blind-test driver | `claude/cloud-pr-look` | the untouched tree is being played |
| Centuries, determinism, opening prices with a ceiling band, government mix, his mark | `claude/cloud-pr-centuries` | opening prices at the ceiling about halved (year 5, median of ten seeds: 0.38 to 0.54 before, 0.15 to 0.28 now), governments drawn on New Journey's map; **the final soak is not run yet** |

**Centuries before any change of mine** (six presets, ten seeds, 300 years, living models): five of six within every band; `frontier_colonies` misses effective realms in seeds 6 and 10, as in Z's run.
**Also found:** Free Cities has no free city, since `politics.government_mix` acts only on the v2 map; `world.river_density` and `world.lake_density` do nothing on New Journey's map. With one seed the player's realm bears the same name in at least four of the presets.
**Seen by the centuries part, not ours:** the notice board's proclamations are not saved but worked out again, so the board reads differently after a load.

Nothing here has been seen on a rendered frame.
