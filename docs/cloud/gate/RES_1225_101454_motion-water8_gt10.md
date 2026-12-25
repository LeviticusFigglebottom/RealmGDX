# Result 1225_101454_motion-water8_gt10 (complete, by GT10)
- branch: claude/prod-motion-water @ c2766f79; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **3 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

**Taken by GT10, 10:17 UTC: test_every_script_loads, test_character_creator, test_hero_voice_place.** What is not named here is free.
**Also taken, 10:19 UTC: test_n_water_e2e, as the second of the three machines; it failed in DROWN on this one (0534d195, RES_1225_075902_motion-drown_gt10.md). A third is still wanted.**

**test_n_water_e2e, the second machine: 63 passed, 2 failed, the very two rows of the third machine (GT3), with the same numbers.** All DROWN, SAVE, RETURN and GEAR rows are green, no SCRIPT ERROR; on this machine 0534d195 had failed in DROWN, so that is mended here too.
- Both red rows are in SWIM, and I read them as GT3 does: the test holds the dive until the toast `choke` has been said, for 14 s at most (line 344). The toasts of this run are "Your lungs burn. Swim up!" and "You are going under! Get to the bank!", and `choke` is not among them; so he is held under until he is down, hp 0.0, and there is no cough to count (gasps=0).
- The other three suites of this part are green.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_every_script_loads | c2766f79 | pass | 112 | 3.0 | 0 |
| test_character_creator | c2766f79 | pass | 136 | 5.4 | 0 |
| test_hero_voice_place | c2766f79 | pass | 34 | 3.1 | 0 |
| test_n_water_e2e (second_machine) | c2766f79 | **FAIL** rc=1 | 465 | 5.0 | 0 |

**test_n_water_e2e (second_machine)** @ c2766f79 (rc=1, 465 s)
```
  [FAIL] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=0 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "You are going under! Get to the bank!"]
  [FAIL] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 0.0
```

test_n_water_e2e (second_machine) @ c2766f79, lines asked for:
```
  [PASS] SWIM :: walking into the pond, the player swims -- (-78.45562, -2.6725, 34.38375)
  [PASS] SWIM :: swimming costs stamina -- 99.3 -> 84.4
  [FAIL] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=0 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "You are going under! Get to the bank!"]
  [FAIL] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 0.0
  [PASS] SWIM :: swimming back, the player walks out of the water -- (-54.25587, 0.390464, 28.98433)
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 10.2 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 250 min, hp 50, (-55.0, -0.072048, 28.4)
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] SAVE :: the valley comes back
  [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
  [PASS] SAVE :: a save made as he goes down has the fall in it
  [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.739415, 41.90602)
  [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: Continue keeps the war saddle fitted and the barding bought -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "war_saddle" } }
N_WATER_E2E_SUMMARY: passed=63 failed=2
```
