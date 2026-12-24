# Result 1224_011500_cloud-x-join4 (part, 1 to come, by GT6)
- branch: claude/cloud-x-join4 @ 41145e8b; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **14 pass, 11 red, 1 to come**; SCRIPT ERROR lines: 24; leak or orphan lines: 26

2 name(s) not on the branch, not run.

Taken by GT6, 24 December 01:14 UTC, since GT7 has more than 500 rows of next5 before it; it comes after key-looks and chart-survey-b.

- **test_first_ten_minutes TM06:** Marta, the tie partner, says no tie line; Harl and the purse are fine. GT7 had it green on next5 09fcc1d0. It runs on the base next6 2f63e23b now, as the row "base_next6".
- **test_ws8_dungeon_occupants W3** (the spider's web) is an old red, on every tree (GT7's handoff), if no other row is named below.
- **test_n_family_e2e:** 23 of 43. Its first reds (the suitor not found on later days, the hound, dice, barrel) are the ones Z lists as known on next5, with N; whether CHILD, DEATH and SAVE fall there too, the run on the base next6 2f63e23b will say (row "base_next6").
- **test_valley_mounts PERF**, where it is the only red row: a timing that flips with load, a number and no verdict.
- **test_w_watch_comes WF2, WF3:** after the granary's fire 0 of 8 speak of it; the town's reasons hold only "plenty" and its fire is empty. Green on the playtest line 5ab9c11b (GT3). Runs on the base next6 now (row "base_next6").
- **Names:** test_people_save is on no commit; test_ws5b_people_save, the nearest, runs in its place. test_town_rhythm is not on this commit either.
- **test_sk_magic_law ML5** runs on the base next6 too (row "base_next6").
  Cause: the row wants exactly one message on the screen (`toasts.size() == 1`). The licence warning came once, as it should; "Isolde of Quenunmund is asking for you: outside the Flagon." came beside it. The law itself held.
- **Base, test_n_family_e2e:** the same reds on next6 2f63e23b, row for row, CHILD, DEATH and SAVE among them ("the last card names parent and heir" is a row of X's own, red with the rest). **Not X's; for N and Z.**
- **Base, test_first_ten_minutes:** 10 of 10 on next6, so TM06 looks like X's; it runs once more on 41145e8b before that is said for sure (row "again").
- **Base, test_w_watch_comes:** red on next6 2f63e23b too, WF2 and WF3 with it. **Not X's; for Z and W: next6 lost the town's talk of the granary's fire.**
- **Base, test_sk_magic_law:** green on next6; ML5 may be the coincidence of two messages, so it runs once more on 41145e8b (row "again").
- **test_n_fights_e2e:** one red row, CAMP: walking up the path the HUD offers nothing (its line is empty) at the outlaws' camp; every other row is green. It runs on the base next6 too.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_z_e_rule | 41145e8b | pass | 369 | 3.8 | 0 |
| test_z_belorgard_fit | 41145e8b | pass | 1004 | 3.7 | 0 |
| test_first_ten_minutes | 41145e8b | **FAIL** rc=1 | 526 | 4.7 | 0 |
| test_delve_e2e | 41145e8b | pass | 279 | 4.7 | 0 |
| test_ws8_dungeon_occupants | 41145e8b | **FAIL** rc=1 | 102 | 3.1 | 0 |
| test_n_family_e2e | 41145e8b | **FAIL** rc=20 | 520 | 4.7 | 12 |
| test_n_weave_e2e | 41145e8b | pass | 315 | 4.3 | 0 |
| test_vault_journey | 41145e8b | pass | 311 | 5.7 | 0 |
| test_rumours_journey | 41145e8b | pass | 213 | 4.0 | 0 |
| test_valley_mounts | 41145e8b | **FAIL** rc=1 | 255 | 4.2 | 0 |
| test_sk_magic_law | 41145e8b | **FAIL** rc=1 | 383 | 4.3 | 0 |
| test_we_poaching_e2e | 41145e8b | pass | 171 | 4.0 | 0 |
| test_we_horse_e2e | 41145e8b | pass | 189 | 4.1 | 0 |
| test_w_watch_comes | 41145e8b | **FAIL** rc=2 | 132 | 3.8 | 0 |
| test_w_feared_roads | 41145e8b | pass | 34 | 2.5 | 0 |
| test_people_save | 41145e8b | **NOT RUN** | 0 |  | 0 |
| test_town_rhythm | 41145e8b | **NOT RUN** | 0 |  | 0 |
| test_z_stations_kept | 41145e8b | pass | 32 | 2.5 | 0 |
| test_inn_awareness_eye | 41145e8b | pass | 62 | 4.4 | 0 |
| test_n_fights_e2e | 41145e8b | **FAIL** rc=1 | 1633 | 4.2 | 0 |
| test_first_ten_minutes (base_next6) | 2f63e23b | pass | 474 | 5.4 | 0 |
| test_n_family_e2e (base_next6) | 2f63e23b | **FAIL** rc=19 | 479 | 5.3 | 12 |
| test_w_watch_comes (base_next6) | 2f63e23b | **FAIL** rc=3 | 134 | 3.7 | 0 |
| test_ws5b_people_save | 41145e8b | pass | 40 | 2.5 | 0 |
| test_sk_magic_law (base_next6) | 2f63e23b | pass | 313 | 4.2 | 0 |
| test_first_ten_minutes (again) | 41145e8b | **FAIL** rc=-15 | 191 | 5.0 | 0 |
| test_sk_magic_law (again) | 41145e8b | **FAIL** rc=-15 | 182 | 3.8 | 0 |

**test_first_ten_minutes** @ 41145e8b (rc=1, 526 s)
```
  [FAIL] [TM06] scripted talk: the tie partner (tie line), Harl (request hook), Tobble's purse (a witnessed Theft) -- Marta: "" | Harl: "I was going to ask the next honest face. You'll do." | thefts=1 witnesses=6
  FAILURE: [TM06] scripted talk: the tie partner (tie line), Harl (request hook), Tobble's purse (a witnessed Theft) -- Marta: "" | Harl: "I was going to ask the next honest face. You'll do." | thefts=1 witnesses=6
```

**test_ws8_dungeon_occupants** @ 41145e8b (rc=1, 102 s)
```
  [FAIL] [W3] The giant spider spins live MatterSim mon_web at its quarry (cells blamed on it) -- web 0 -> 0, blame_slot=13 cells=0, events=0, tick 0.18 ms over 40 frames
SUMMARY: 10/11 PASS, 1 FAIL (71227 ms)
```

**test_n_family_e2e** @ 41145e8b (rc=20, 520 s)
```
  [FAIL] COURT :: approval reaches the proposal over days -- approval=64 days=8
  [FAIL] COURT :: the suitor can be found to propose
  [FAIL] PET :: the interact key opens the stray's card
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
  [FAIL] PET :: the hound is taken home (the sim's pet)
  [FAIL] DICE :: the table is prompted
  [FAIL] DICE :: the interact key opens the table's card
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
  [FAIL] PERFORM :: the interact key at the barrel opens its card
  [FAIL] PERFORM :: tips by crowd and skill land in the purse -- tips=0 crowd=9
  [FAIL] PERFORM :: once a day
  [FAIL] CHILD :: a child is born over the nights -- nights=6
  [FAIL] DEATH :: standing in the bandit camp the player falls
  [FAIL] DEATH :: the heir takes up the road (generation 2) -- Rowan Wainwright
  [FAIL] DEATH :: the parent is in the lineage, dead
  [FAIL] DEATH :: the purse passes on less the tax -- tax=-1 purse 140 -> 140
  [FAIL] DEATH :: the heir stands at home on their feet
  [FAIL] DEATH :: a notice remembers the parent
  [FAIL] DEATH :: the last card names parent and heir
  [FAIL] DEATH :: a resident remarks on the parent -- Dain Holloway: "Well, you tried."
  [FAIL] SAVE :: Continue offers the journey -- no valid save available
  [FAIL] SAVE :: the valley comes back
```

**test_valley_mounts** @ 41145e8b (rc=1, 255 s)
```
  [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 104.4 us, idle 5.7 us, live average 124.1 us
SUMMARY 111/112
```

**test_sk_magic_law** @ 41145e8b (rc=1, 383 s)
```
FAIL ML5 the first Flame seen is a warning in words  [{ "what": "warned", "form": "bolt", "crime": "unlicensed", "regime": "licensed", "witnesses": [72057594037927938, 72057594037927948], "rec": {  } } said ["Isolde of Quenunmund is asking for you: outside the Flagon.", "Orin: \"You need a licence to cast that in town. The assize sells them. Next time I call the watch.\""]]
sk_magic_law: 13 checks, 1 failed
```

**test_w_watch_comes** @ 41145e8b (rc=2, 132 s)
```
  [FAIL] [WF2] the same evening the town speaks of the fire  -- 0 of 8; ""; reasons ["plenty"], fire 
  [FAIL] [WF3] two days on it is past, and still spoken of  -- 0 of 8; ""
```

**test_people_save** @ 41145e8b (rc=-2, 0 s)
```
no such suite on this commit
```

**test_town_rhythm** @ 41145e8b (rc=-2, 0 s)
```
no such suite on this commit
```

**test_n_fights_e2e** @ 41145e8b (rc=1, 1633 s)
```
  [FAIL] CAMP :: walking up the path the HUD offers the camp ("Creep up on the outlaws' camp") -- HUD ''
  [PASS] ERRORS :: 0 SCRIPT ERROR in the run -- []
```

**test_n_family_e2e (base_next6)** @ 2f63e23b (rc=19, 479 s)
```
  [FAIL] COURT :: approval reaches the proposal over days -- approval=64 days=8
  [FAIL] COURT :: the suitor can be found to propose
  [FAIL] PET :: the interact key opens the stray's card
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
  [FAIL] PET :: the hound is taken home (the sim's pet)
  [FAIL] DICE :: the table is prompted
  [FAIL] DICE :: the interact key opens the table's card
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
  [FAIL] PERFORM :: the interact key at the barrel opens its card
  [FAIL] PERFORM :: tips by crowd and skill land in the purse -- tips=0 crowd=9
  [FAIL] PERFORM :: once a day
  [FAIL] CHILD :: a child is born over the nights -- nights=6
  [FAIL] DEATH :: standing in the bandit camp the player falls
  [FAIL] DEATH :: the heir takes up the road (generation 2) -- Rowan Wainwright
  [FAIL] DEATH :: the parent is in the lineage, dead
  [FAIL] DEATH :: the purse passes on less the tax -- tax=-1 purse 140 -> 140
  [FAIL] DEATH :: the heir stands at home on their feet
  [FAIL] DEATH :: a notice remembers the parent
  [FAIL] DEATH :: a resident remarks on the parent -- Dain Holloway: "Well, you tried."
  [FAIL] SAVE :: Continue offers the journey -- no valid save available
  [FAIL] SAVE :: the valley comes back
```

**test_w_watch_comes (base_next6)** @ 2f63e23b (rc=3, 134 s)
```
  [FAIL] [WF2] the same evening the town speaks of the fire  -- 0 of 8; ""; reasons ["plenty"], fire 
  [FAIL] [WF4] nobody praises the harvest, and he is named for it only by who knows it was he  -- 0 name him, 0 know
  [FAIL] [WF3] two days on it is past, and still spoken of  -- 0 of 8; ""
```

**test_first_ten_minutes (again)** @ 41145e8b (rc=-15, 191 s)
```
... last lines:

==========================================================================
REALMGDX -- SLICE WS2 THE FIRST TEN MINUTES FROM NEW JOURNEY
==========================================================================
  [PASS] [TM01] New Journey arrives in the valley at 15:00 on the OPENING date, with the background's tie in the valley -- y  5 m07, 2 days before Harvest Home; preset sellsword, tie debt_owed with marta_quillfeather
  [PASS] [TM01] the wait until dusk brings the valley to 18:00 -- 18:00
Critters: 14 rats, 9 bug haunts, 10 webs, 74 moth lights, 2 roosts, 7 fly clouds
InnEvening: region collision for 36 of 56 chunks near the spawn and the regulars in 79 ms; the rest in the background
InnEvening: ready in 14683 ms { &"generate": 7763, &"region": 4090, &"world_mesh": 1325, &"set": 586, &"people": 919, &"total": 14683 }
  run A: inn seen on host frame 0, the people hold let go on host frame 4, the first ten minutes start on host frame 19 (stream lockstep=true, late=0, main-thread builds=0)
  [PASS] [TM02] the Flagon's door takes the player in; the inn runs the director's ARRIVAL mode for the wizard's preset -- preset=sellsword tie=debt_owed partner=Marta inn 18:00 hook="You drank on credit here last winter. Marta has not forgotten."
  [PASS] [TM03] 30 s of sim from the door: >= 2 quirk barks -- bark events=9, from quirk notables=9, distinct quirk speakers=["Brannoc", "Harl", "Mags", "Marta", "Odile", "Pip", "Tobble", "Wendel"], sim 30.0 s
```

**test_sk_magic_law (again)** @ 41145e8b (rc=-15, 182 s)
```
... last lines:
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

PASS ML0 the town holds each school as its culture does  [{ "heat": "licensed", "cold": "licensed", "charge": "licensed", "water": "free", "earth": "free", "rot": "banned", "sanctity": "free" } at 15:00]
PASS ML1 the writing table says how each school is held  ['By licence: Flame, Frost, Storm. Banned: Rot.' [{ "k": "Flame", "v": "by licence, wherever it can hurt someone" }, { "k": "Frost", "v": "by licence, wherever it can hurt someone" }, { "k": "Storm", "v": "by licence, wherever it can hurt someone" }, { "k": "Tide", "v": "free to all" }, { "k": "Stone", "v": "free to all" }, { "k": "Rot", "v": "banned, and a crime in any shape" }, { "k": "Sanctity", "v": "free to all" }, { "k": "Casting licence", "v": "you hold none" }]]
PASS ML2 Tide before eyes costs nothing  [eyes 2 { "what": "lawful", "form": "bolt", "crime": "", "regime": "free", "witnesses": [], "rec": {  } }]
PASS ML3 Flame nobody sees costs nothing  [{ "what": "unseen", "form": "bolt", "crime": "unlicensed", "regime": "licensed", "witnesses": [], "rec": {  } } at (-0.0, 2.547657, 57.0), nearest 44 m, said []]
PASS ML4 the training yard is open ground  [eyes 1 { "what": "practice", "form": "bolt", "crime": "unlicensed", "regime": "licensed", "witnesses": [], "rec": {  } }]
```
