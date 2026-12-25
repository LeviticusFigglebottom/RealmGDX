# Result 1225_073853_worldgen_gt3 (final, 08:13 UTC, by GT3)
- branch: claude/prod-worldgen-kept-nine @ 83d5fa033; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_country_kept, for the owner's version: seeds 1, 2 and 3 GREEN on 83d5fa033, 27 rows each, opened, saved by today's game and opened again; no red.** Then the box ran out of memory (my scheduling, a build beside it) in the first of the three well travelled journeys; 36 rows of those were green until then, none red. They run once more by themselves (`-- well`, row test_country_kept.well_travelled).

test_region_plan, test_region_lay, test_db_mouths, test_every_script_loads: green.

test_wild_country_nests: green.

**test_country_kept, well travelled (`-- well`): seed 1 green, seed 2 RED in one row (opened, and saved and opened again): "the country's 3 dungeons are what they were": site_2, which he has NEVER entered, is another dungeon now** (tier, rooms, locks, packs and rewards; still a spire). site_1, which he began, is as he left it.

**Cause, from the code and the data: the hand-made dungeon is lost to it.** In the package of 24 December site_2 (poi ruined_tower) was `tower_downward`, laid out by hand: a spire of tier 4, places ruined_tower, and tier 4 is what the save expects. c3a1aa4b4 keeps the KIND of the first country's dungeons: `rows_of` (site_dungeon_roster.gd) sets `rec["kind"] = kind_of(rec, FIRST_KINDS)` for them. Then `_add_all` asks `SitePreset.choose`, and `SitePreset.fit` (site_preset.gd:622) gives 0 to every record whose `kind` is not empty. So no dungeon of a first journey can be a hand-made one any more, and a drawn spire stands there instead. It shows wherever one of the hand-made ones stood in such a journey and nobody has been in it; seeds 1 and 3 had none.

**Mend:** let the choice of the hand-made ones come first, and set the kept kind only where none was chosen: in `rows_of` mark `rec["first"] = true` alone, and in `_add_all`, after `choose`: `if rec.get("first", false) and not laid.has(String(rec.site_id)): rec["kind"] = kind_of(rec, FIRST_KINDS)`. (SiteMouths.heads asks rows_of too, and would want the same.) **It is enough, and shorter still: 997180666 lets `fit` pass a kept kind when `first` is set; with that line all three travelled journeys are green, 110 of 110 (row ..with_the_mend, RES_1225_080434_worldgen_gt3).**

test_dungeon_roster: green.

8 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_country_kept.well_travelled, test_country_kept.well_travelled.with_the_mend, test_wild_country_nests

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_country_kept.seeds_1_2_3 | PASS | 739 | 4.6 | 1 |
| test_country_kept.well_travelled | **red** | 460 | 4.7 | 2 |
| test_country_kept.well_travelled.with_the_mend | PASS | 421 | 4.5 | 0 |
| test_db_mouths | PASS | 275 | 3.1 | 2 |
| test_dungeon_roster | PASS | 681 | 3.4 | 2 |
| test_every_script_loads | PASS | 178 | 3.0 | 2 |
| test_region_lay | PASS | 150 | 3.0 | 2 |
| test_region_plan | PASS | 117 | 2.9 | 2 |
| test_wild_country_nests | PASS | 554 | 4.5 | 2 |

test_country_kept.well_travelled:
```
FAIL travelled, seed 2, opened: the country's 3 dungeons are what they were, begun: site_1; other: { "site_2": ["spire", "spire", ["locks", "packs", "rewards", "rooms", "tier"], "never entered"] }
FAIL travelled, seed 2, saved by today's game and opened again: the country's 3 dungeons are what they were, begun: site_1; other: { "site_2": ["spire", "spire", ["locks", "packs", "rewards", "rooms", "tier"], "never entered"] }
COUNTRY_KEPT: FAIL 2
```
