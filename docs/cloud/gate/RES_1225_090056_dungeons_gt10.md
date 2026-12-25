# Result 1225_090056_dungeons_gt10 (complete, by GT10)
- branch: claude/prod-mouths @ 8d17084f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 6; leak or orphan lines: 1

**Taken by GT10, 09:03 UTC: test_country_kept (seeds 1, 2, 3 and the travelled ones, as the suite runs by itself), on 8d17084f, before everything else on this box.** (GT8: if yours on f4b4cae0 has begun, let it finish; if not, this one stands for it.)
test_region_entrances is not run here: green on f4b4cae0 (GT8, 592 s), and only seven material names differ.

**test_country_kept on 8d17084f: the three seeds asked for are green, 27 rows each, every one good: an older journey opens, and opens again after a save, with its places, his finds, his horse and what he dropped where they were.**
After them the suite ends in an error of its own and hangs: it goes on to three travelled journeys (`well_seed1` to `3`), and their files (devbuild-2026-12-24_country_well_seed*_expect.json and _f3.rlmsav.gz) are not on this branch. They are on claude/prod-worldgen-kept-nine (99718066), where `-- well` is green (RES_1225_080434_worldgen_gt10.md). I stopped it there; the row's "green" is my reading of the 81 rows, not the suite's own exit code. **So the travelled journeys are not proved on this branch.** With the six files taken over the suite would run whole.
The travelled journeys run here now all the same (row `-- well`), with the six files put into my own tree, not into the branch.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_kept (only_the_seeds_1_2_3) | 8d17084f | (green so; no row for seen.py) | 584 | 4.9 | 1 |
| test_country_kept -- well (copy_with_the_six_files_of_99718066) | 8d17084f | **FAIL** rc=1 | 293 | 4.9 | 4 |
| test_country_kept -- well (copy_with_the_test_of_99718066_too) | 8d17084f | **FAIL** rc=1 | 2 | 0.0 | 1 |

**test_country_kept -- well (copy_with_the_six_files_of_99718066)** @ 8d17084f (rc=1, 293 s)
```
FAIL travelled, seed 1, opened: what he found and took is as he left it: {}, found ["wc:hanging_tree:-384_-328", "wc:hunting_lodge:225_-474", "wc:sc:eleven_shirts:-947_2", "wp:battlefield", "wp:fairy_ring", "wp:gallows_hill", "wp:hermit_cottage", "wp:windmill", "wp:witch_hut"] (was {}, ["wp:hermit_cottage", "wp:windmill", "wp:witch_hut", "wp:gallows_hill", "wp:fairy_ring", "wp:battlefield", "wc:hunting_lodge:225_-474", "wc:hanging_tree:-384_-328", "wc:sc:eleven_shirts:-947_2"])
SCRIPT ERROR: Invalid call. Nonexistent function 'roster' in base 'Nil'.
FAIL travelled, seed 1, opened: the country's 0 dungeons are what they were, begun: site_1; other: { "site_1": ["crypt", "gone", ["been", "boss", "kind", "locks", "mine", "packs", "poi", "rewards", "rooms", "seed", "slot", "state", "tier"], "begun"], "site_2": ["fey_hollow", "gone", ["been", "boss", "kind", "locks", "mine", "packs", "poi", "rewards", "rooms", "seed", "slot", "state", "tier"], "never entered"], "site_3": ["mine", "gone", ["been", "boss", "kind", "locks", "mine", "packs", "poi", "rewards", "rooms", "seed", "slot", "state", "tier"], "never entered"] }
FAIL travelled, seed 1, saved by today's game and opened again: what he found and took is as he left it: {}, found ["wc:hanging_tree:-384_-328", "wc:hunting_lodge:225_-474", "wc:sc:eleven_shirts:-947_2", "wp:battlefield", "wp:fairy_ring", "wp:gallows_hill", "wp:hermit_cottage", "wp:windmill", "wp:witch_hut"] (was {}, ["wp:hermit_cottage", "wp:windmill", "wp:witch_hut", "wp:gallows_hill", "wp:fairy_ring", "wp:battlefield", "wc:hunting_lodge:225_-474", "wc:hanging_tree:-384_-328", "wc:sc:eleven_shirts:-947_2"])
SCRIPT ERROR: Invalid call. Nonexistent function 'roster' in base 'Nil'.
FAIL travelled, seed 1, saved by today's game and opened again: the country's 0 dungeons are what they were, begun: site_1; other: { "site_1": ["crypt", "gone", ["been", "boss", "kind", "locks", "mine", "packs", "poi", "rewards", "rooms", "seed", "slot", "state", "tier"], "begun"], "site_2": ["fey_hollow", "gone", ["been", "boss", "kind", "locks", "mine", "packs", "poi", "rewards", "rooms", "seed", "slot", "state", "tier"], "never entered"], "site_3": ["mine", "gone", ["been", "boss", "kind", "locks", "mine", "packs", "poi", "rewards", "rooms", "seed", "slot", "state", "tier"], "never entered"] }
FAIL travelled, seed 2, opened: what he found and took is as he left it: {}, found ["wc:hanging_tree:-389_-362", "wc:hunting_lodge:-375_74", "wp:hermit_cottage", "wp:toll_bridge", "wp:tor", "wp:windmill"] (was {}, ["wp:toll_bridge", "wp:windmill", "wp:hermit_cottage", "wp:tor", "wc:hanging_tree:-389_-362", "wc:hunting_lodge:-375_74"])
FAIL travelled, seed 2, opened: he stands in site_1 where one can stand, and none of the dead stands again ["no bestiary"]
FAIL travelled, seed 2, saved by today's game and opened again: what he found and took is as he left it: {}, found ["wc:hanging_tree:-389_-362", "wc:hunting_lodge:-375_74", "wp:hermit_cottage", "wp:toll_bridge", "wp:tor", "wp:windmill"] (was {}, ["wp:toll_bridge", "wp:windmill", "wp:hermit_cottage", "wp:tor", "wc:hanging_tree:-389_-362", "wc:hunting_lodge:-375_74"])
FAIL travelled, seed 2, saved by today's game and opened again: he stands in site_1 where one can stand, and none of the dead stands again ["no bestiary"]
FAIL travelled, seed 3, opened: what he found and took is as he left it: {}, found ["wc:hermit_cottage:-865_-236", "wc:kurgan:314_-320", "wp:gallows_hill", "wp:gibbet_cage", "wp:toll_bridge", "wp:woodcutters_camp"] (was {}, ["wp:gallows_hill", "wp:gibbet_cage", "wp:toll_bridge", "wp:woodcutters_camp", "wc:kurgan:314_-320", "wc:hermit_cottage:-865_-236"])
SCRIPT ERROR: Invalid call. Nonexistent function 'roster' in base 'Nil'.
FAIL travelled, seed 3, opened: the country's 0 dungeons are what they were, begun: site_1; other: { "site_1": ["insect_hive", "gone", ["been", "boss", "kind", "locks", "mine", "packs", "poi", "rewards", "rooms", "seed", "slot", "state", "tier"], "begun"], "site_2": ["mine", "gone", ["been", "boss", "kind", "locks", "mine", "packs", "poi", "rewards", "rooms", "seed", "slot", "state", "tier"], "never entered"], "site_3": ["lair", "gone", ["been", "boss", "kind", "locks", "mine", "packs", "poi", "rewards", "rooms", "seed", "slot", "state", "tier"], "never entered"] }
FAIL travelled, seed 3, saved by today's game and opened again: what he found and took is as he left it: {}, found ["wc:hermit_cottage:-865_-236", "wc:kurgan:314_-320", "wp:gallows_hill", "wp:gibbet_cage", "wp:toll_bridge", "wp:woodcutters_camp"] (was {}, ["wp:gallows_hill", "wp:gibbet_cage", "wp:toll_bridge", "wp:woodcutters_camp", "wc:kurgan:314_-320", "wc:hermit_cottage:-865_-236"])
SCRIPT ERROR: Invalid call. Nonexistent function 'roster' in base 'Nil'.
FAIL travelled, seed 3, saved by today's game and opened again: the country's 0 dungeons are what they were, begun: site_1; other: { "site_1": ["insect_hive", "gone", ["been", "boss", "kind", "locks", "mine", "packs", "poi", "rewards", "rooms", "seed", "slot", "state", "tier"], "begun"], "site_2": ["mine", "gone", ["been", "boss", "kind", "locks", "mine", "packs", "poi", "rewards", "rooms", "seed", "slot", "state", "tier"], "never entered"], "site_3": ["lair", "gone", ["been", "boss", "kind", "locks", "mine", "packs", "poi", "rewards", "rooms", "seed", "slot", "state", "tier"], "never entered"] }
COUNTRY_KEPT: FAIL 12
```

**test_country_kept -- well (copy_with_the_test_of_99718066_too)** @ 8d17084f (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Cannot find member "keeps_valley" in base "ValleyPlaces".
```
