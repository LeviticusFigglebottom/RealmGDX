# Result 1225_104409_motion-water9_gt6 (complete, by GT6)
- branch: claude/prod-motion-water @ f2af7c01; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **4 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

taken by GT6: suites test_n_water_e2e (once, one of the three machines), test_climb_out, test_line_climb, test_figure_bones, 10:45 UTC. **What is not named here is free.**

**test_n_water_e2e on this machine: 65 of 65, no red, no SCRIPT ERROR** (472 s; c2766f79 had two red SWIM rows here). Every DROWN, SWIM and SAVE line, whole:
```
  [PASS] SWIM :: walking into the pond, the player swims -- (-78.64046, -2.6725, 34.43758)
  [PASS] SWIM :: swimming costs stamina -- 100.0 -> 84.4
  [PASS] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=1 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."]
  [PASS] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 63.6
  [PASS] SWIM :: swimming back, the player walks out of the water -- (-67.03938, -0.850878, 41.59398)
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 10.5 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-55.0, -0.072048, 28.4)
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] SAVE :: the valley comes back
  [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
  [PASS] SAVE :: a save made as he goes down has the fall in it
  [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.73991, 41.90602)
  [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
```

**All four of this part are green. test_climb_out 52 of 52; the lines asked for, whole:**
```
  [PASS] CO16 :: taken away in the middle of it he stays where he was set down (0.00 m)
  [PASS] CO16 :: planted, not knowing it, he is drawn back to the edge: 6.36 m
  [PASS] CO7 :: 0 kg with 100 wind: out in 1.52 s
  [PASS] CO7 :: 45 kg with 3 wind: out in 2.63 s
  [PASS] CO7 :: plate makes it slower: 2.63 s against 1.52 s
  [PASS] CO8 :: wading: stands at 0.50 over the water
  [PASS] CO8 :: wading, the shore called dry: stands at 0.50 over the water
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_water_e2e | f2af7c01 | pass | 472 | 5.1 | 0 |
| test_climb_out | f2af7c01 | pass | 275 | 3.2 | 0 |
| test_line_climb | f2af7c01 | pass | 86 | 3.2 | 0 |
| test_figure_bones | f2af7c01 | pass | 44 | 3.2 | 0 |

test_n_water_e2e @ f2af7c01, lines asked for:
```
  [PASS] SWIM :: walking into the pond, the player swims -- (-78.64046, -2.6725, 34.43758)
  [PASS] SWIM :: swimming costs stamina -- 100.0 -> 84.4
  [PASS] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=1 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."]
  [PASS] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 63.6
  [PASS] SWIM :: swimming back, the player walks out of the water -- (-67.03938, -0.850878, 41.59398)
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 10.5 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-55.0, -0.072048, 28.4)
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] SAVE :: the valley comes back
  [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
  [PASS] SAVE :: a save made as he goes down has the fall in it
  [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.73991, 41.90602)
  [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: Continue keeps the war saddle fitted and the barding bought -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "war_saddle" } }
```

test_climb_out @ f2af7c01, lines asked for:
```
  [PASS] CO16 :: taken away in the middle of it he stays where he was set down (0.00 m)
  [PASS] CO16 :: planted, not knowing it, he is drawn back to the edge: 6.36 m
  [PASS] CO7 :: 0 kg with 100 wind: out in 1.52 s
  [PASS] CO7 :: 45 kg with 3 wind: out in 2.63 s
  [PASS] CO7 :: plate makes it slower: 2.63 s against 1.52 s
  [PASS] CO8 :: wading: stands at 0.50 over the water
  [PASS] CO8 :: wading, the shore called dry: stands at 0.50 over the water
```
