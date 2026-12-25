# Result 1225_061500_words-join9_gt10 (complete, by GT10)
- branch: claude/cloud-t-join @ 1270ef55; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 4; leak or orphan lines: 3

GT9 named test_life_companions, test_w_manor_dues_live and test_w_lord_live first (06:16:38): theirs. Not on this commit under these names: test_ws7_road_encounters (the nearest: test_road_encounters_integrated), test_n_errands (the nearest: test_errands_walked).
**Taken by GT10, 06:17 UTC: test_errands, test_we_poaching_e2e, test_country_elders.** What is not named here is free.
Not on this commit under these names: test_n_errands.
**Also taken: , for the name test_n_errands.**

**test_we_poaching_e2e, 13 of 21, and it is no fault of this join: the same eight rows are red on the country's tree, with REALM_REGION=0 as well. Now with its cause, read in the code (not played):**
- Y's hunt (2f9a662b, `WildHunt`) gave Stag Hollow live beasts, so the card has no "stalk" any more: valley_places.gd `_ground_choice` answers `stalk` with nothing for a ground whose beasts have bodies ("never offered: the beasts are out there"). The test still kills by that choice. No kill, so no deed: SEEN, HUSH, FOUND, HUNGER and the four SCRIPT ERRORs (`_deeds[0]` of an empty list) all follow from it. The two KNOW rows want the old words "Hunt ..." and the poaching hint, which only the `stalk` choice carried.
- **In the game, by the code: poaching lives for the hollow's three red stags** (stag_hart, stag_buck, stag_yearling: `ValleyHuntingLaw._watch_the_herd` sees one fall to him and calls `on_kill`). **It does not for the other deer** the hunt sets down for the same ground, up to five, 46 to 80 m from it: those are WildlifeHerds' beasts, which nothing of the forester's law looks at; dressing them asks only the realm's forest law. And the card no longer says that it is poaching; the post and the line on coming in still do. (The first version of this note, 07:31 UTC, said that no deer shot there was poaching any more; that was wrong.)
- The test should shoot one of the stags instead of choosing `stalk`; whether the other deer are Ser Aldric's too is WE's and Y's to say.

**08:40 UTC, given back and free, not begun here: the suites this part was to end with** (w_country_run_live, errands_walked; written without test_ so that the claim tools read them as open).

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_errands | 1270ef55 | pass | 52 | 3.1 | 0 |
| test_we_poaching_e2e | 1270ef55 | **FAIL** rc=8 | 145 | 4.2 | 4 |
| test_country_elders | 1270ef55 | pass | 263 | 4.7 | 0 |

**test_we_poaching_e2e** @ 1270ef55 (rc=8, 145 s)
```
  [FAIL] KNOW :: the words on the key say whose deer -- [@interact] Read the tracks in Stag Hollow (Ser Aldric of Belorgard's deer)
  [FAIL] KNOW :: before the shot the card says it is poaching -- They lead to the beasts. The rest is up to you and your bow.
  [FAIL] SEEN :: a kill before his eyes is a Poach deed with a witness -- {  }
  [FAIL] SEEN :: it stands on the town's own sheet, by its name -- 0 
  [FAIL] HUSH :: planted: not for coin he has not
  [FAIL] HUSH :: for coin he took him for somebody else -- 200
  [FAIL] FOUND :: with nobody by, no charge -- The post says these deer are Ser Aldric of Belorgard's. Without a licence, one of them is a crime on your head.
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
SCRIPT ERROR: Invalid access to property or key 'seq' on a base object of type 'Nil'.
  [FAIL] HUNGER :: the forester sees it in a hungry month too
SCRIPT ERROR: Out of bounds get index '0' (on base: 'Array')
SCRIPT ERROR: Invalid access to property or key 'seq' on a base object of type 'Nil'.
SUMMARY 13/21
```
