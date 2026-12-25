# Result 1225_100021_motion-water7_gt6 (complete, by GT6)
- branch: claude/prod-motion-water @ 3a0f3bfa; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 1; leak or orphan lines: 2

taken by GT6, 10:03 UTC: test_n_water_e2e **once, as the second machine** (GT4 runs it once and has the other three). A third is still wanted.

**test_n_water_e2e does not load on 3a0f3bfa, on any machine:** line 185 uses `_JourneyKnobs`, which this file does not declare (new in this commit). Cure: `const _JourneyKnobs := preload("res://core/journey_knobs.gd")` at its head, as rig_actor.gd:29 has it. So the red row (2 s) says nothing about the drowning. I run it here with only that line added (row "knobs_preloaded"), as the second machine.

**With the line added, on this machine (4 cores, 13.4 GB, two games beside it): wholly green, 65 rows, 0 red, 603 s.** What fails elsewhere after the load does not fail here. The DROWN, SAVE and SWIM rows, whole:
```
  [PASS] SWIM :: walking into the pond, the player swims -- (-78.35087, -2.6725, 34.3862)
  [PASS] SWIM :: swimming costs stamina -- 99.3 -> 84.4
  [PASS] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=1 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "You are going under! Get to the bank!", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."]
  [PASS] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 63.6
  [PASS] SWIM :: swimming back, the player walks out of the water -- (-67.45806, -0.851685, 41.45201)
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 11.0 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-55.0, -0.072048, 28.4)
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He sat by you until you could breathe, and would take nothing for it.
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] SAVE :: the valley comes back
  [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
  [PASS] SAVE :: a save made as he goes down has the fall in it
  [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.740347, 41.90602)
  [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
```
c2766f79 replaces this sha; the run on it is in RES_1225_101454_motion-water8_gt6.md.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_water_e2e | 3a0f3bfa | **FAIL** rc=1 | 2 | 0.0 | 1 |
| gt6_n_water_e2e (knobs_preloaded) | 3a0f3bfa | pass | 603 | 5.1 | 0 |

**test_n_water_e2e** @ 3a0f3bfa (rc=1, 2 s)
```
SCRIPT ERROR: Parse Error: Identifier "_JourneyKnobs" not declared in the current scope.
```

test_n_water_e2e @ 3a0f3bfa, lines asked for:
```
SCRIPT ERROR: Parse Error: Identifier "_JourneyKnobs" not declared in the current scope.
```

gt6_n_water_e2e (knobs_preloaded) @ 3a0f3bfa, lines asked for:
```
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 11.0 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-55.0, -0.072048, 28.4)
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He sat by you until you could breathe, and would take nothing for it.
```
