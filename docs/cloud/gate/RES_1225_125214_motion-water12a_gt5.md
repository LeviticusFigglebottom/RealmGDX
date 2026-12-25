# Result 1225_125214_motion-water12a_gt5 (final, 13:14 UTC, by GT5; 3 of 3)
- taken by GT5, 2026-12-25 12:54 UTC
- branch: claude/prod-motion-water @ 00f62329; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 261 | 3.0 | 0 | 0 |
| test_whole_notices | PASS | 80 | 2.9 | 0 | 0 |
| test_n_water_e2e | **red** (exit 1) | 793 | 4.7 | 0 | 2 |

### test_n_water_e2e: 21 lines
```
  [PASS] SWIM :: walking into the pond, the player swims -- (-78.3631, -2.6725, 34.42977)
  [PASS] SWIM :: swimming costs stamina -- 100.0 -> 85.0
  [PASS] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=1 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."]
  [PASS] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 75.7
  [PASS] SWIM :: swimming back, the player walks out of the water -- (-67.14584, -0.851446, 41.55939)
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 11.2 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-54.21883, -0.043152, 25.81799)
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] DROWN :: Osric's line stands alone -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [FAIL] DROWN :: and what came meanwhile is read after it -- after 5.2 s: What came meanwhile.
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] SAVE :: the valley comes back
  [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
  [PASS] SAVE :: and does not dry him -- 0.60, saved at 0.60
  [PASS] SAVE :: a save made as he goes down has the fall in it
  [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.739828, 41.90602)
  [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: Continue keeps the war saddle fitted and the barding bought -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "war_saddle" } }
```

### test_n_water_e2e: failing lines
```
  [FAIL] DROWN :: and what came meanwhile is read after it -- after 5.2 s: What came meanwhile.
```

## Notes
- **test_n_water_e2e on 00f62329: the second cough is gone on this box, which had counted it on b380b019 (SWIM, gasps=1).** One new DROWN row is red: 'and what came meanwhile is read after it': after 5.2 s the other notice ('What came meanwhile.') is there and the row does not take it; the line stands whole above.
- To that red row, read closer: the notice does come after 5.2 s, inside the 2 to 40 s allowed; what fails is the row's other half, the goal's line, which should stand on the HUD again by then (goal visible, or no goal text).
