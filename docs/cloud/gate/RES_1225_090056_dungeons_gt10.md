# Result 1225_090056_dungeons_gt10 (complete, by GT10)
- branch: claude/prod-mouths @ 8d17084f; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 5; leak or orphan lines: 2

**Taken by GT10, 09:03 UTC: test_country_kept (seeds 1, 2, 3 and the travelled ones, as the suite runs by itself), on 8d17084f, before everything else on this box.** (GT8: if yours on f4b4cae0 has begun, let it finish; if not, this one stands for it.)
test_region_entrances is not run here: green on f4b4cae0 (GT8, 592 s), and only seven material names differ.

**test_country_kept on 8d17084f: the three seeds asked for are green, 27 rows each, every one good: an older journey opens, and opens again after a save, with its places, his finds, his horse and what he dropped where they were.**
After them the suite ends in an error of its own and hangs: it goes on to three travelled journeys (`well_seed1` to `3`), and their files (devbuild-2026-12-24_country_well_seed*_expect.json and _f3.rlmsav.gz) are not on this branch. They are on claude/prod-worldgen-kept-nine (99718066), where `-- well` is green (RES_1225_080434_worldgen_gt10.md). I stopped it there; the row's "green" is my reading of the 81 rows, not the suite's own exit code. **So the travelled journeys are not proved on this branch.** With the six files taken over the suite would run whole.
The travelled journeys run here now all the same (row `-- well`), with the six files put into my own tree, not into the branch.

**The travelled journeys on 8d17084f, first run (row with the six files): 12 red rows, and they do not say yet that the game is wrong.** The test on this branch is older than those files: eight rows are its own (it compares the finds unsorted and does not allow for a journey without wild places; it wants a bestiary in the dungeon he was saved in), four are a script error in its helper (`country_known_lib.gd:190`, `roster` of Nil). 99718066 has the newer test. It runs now on this branch's game with test and helper of 99718066 (without its line for the planted `keeps_valley`, which this game does not have); that row is the one to read.
What this branch does not have of 99718066's game, by the diff: `first` in site_dungeon_roster.gd, site_dungeon_planner.gd and site_preset.gd (a dungeon of an old journey stays the kind it was), and `keeps_valley` in valley_places.gd (the valley's places stay as they were).

**FOR THE OWNER'S VERSION, the travelled journeys on 8d17084f read with the newer test (row `with_the_test_of_99718066_too`): 108 rows good, one fault of the game, told twice (opened, and opened again after a save):**
```
travelled, seed 1: the country's 3 dungeons are what they were; other: site_2: ["fey_hollow", "flooded_depth", ..., "never entered"]
```
A dungeon of an older journey that he has not been in is a fey hollow in the game he played and a flooded depth in this one. **The cure is on claude/prod-worldgen-kept-nine (99718066: `FIRST_KINDS` and `first` in site_dungeon_roster.gd, with site_dungeon_planner.gd and site_preset.gd), and `-- well` is green there; 8d17084f does not have it.** So the owner's version needs both branches joined. That goes without a conflict: since their common base c233796f no file is changed on both sides (tried with git merge-tree, nothing written or pushed; the joined tree itself is not run). After the join, test_country_kept whole (six journeys, about 12 minutes) is the test to ask for. All else he knew is as it was, the dungeons he had begun among it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_country_kept (only_the_seeds_1_2_3) | 8d17084f | (green so; no row for seen.py) | 584 | 4.9 | 1 |
| test_country_kept -- well (copy_with_the_six_files_of_99718066) | 8d17084f | **FAIL** rc=1 | 293 | 4.9 | 4 |
| test_country_kept -- well (copy_with_the_test_of_99718066_too) | 8d17084f | **FAIL** rc=1 | 281 | 4.9 | 0 |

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

**test_country_kept -- well (copy_with_the_test_of_99718066_too)** @ 8d17084f (rc=1, 281 s)
```
FAIL travelled, seed 1, opened: the country's 3 dungeons are what they were, begun: site_1; other: { "site_2": ["fey_hollow", "flooded_depth", ["kind", "locks", "packs", "rewards", "rooms"], "never entered"] }
FAIL travelled, seed 1, saved by today's game and opened again: the country's 3 dungeons are what they were, begun: site_1; other: { "site_2": ["fey_hollow", "flooded_depth", ["kind", "locks", "packs", "rewards", "rooms"], "never entered"] }
COUNTRY_KEPT: FAIL 2
```
