# Result 1225_125223_motion-water12b_gt8 (part, 1 to come, 13:21 UTC, by GT8)
- branch: claude/prod-motion-water@00f62329; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_n_water_e2e | **FAIL** | 1 | 425 | 0 | 2 |
| test_swim_and_needs | PASS | 0 | 39 | 0 | 0 |
| test_toast_whole | PASS | 0 | 39 | 0 | 0 |

**test_n_water_e2e** (rc=1, 425 s)
```
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-54.21883, -0.043152, 25.81799)
  [FAIL] DROWN :: and what came meanwhile is read after it -- after 5.5 s: What came meanwhile.
N_WATER_E2E_SUMMARY: passed=67 failed=1
```

**test_swim_and_needs** (rc=0, 39 s)
```
SWIM_AND_NEEDS_TESTS: passed=36 failed=0 digest=c3a61e48e49d631683963f422d8370ce6caad79fe066249aec8ca166b03c5762
```

**test_toast_whole** (rc=0, 39 s)
```
SUMMARY: 5/5 PASS, 0 FAIL
```

**Taken by GT8, 12:58 UTC: test_n_water_e2e, test_toast_whole, test_out_of_the_water, test_swim_and_needs.** What is not named here is not mine.

**test_n_water_e2e 67/68; the one red is the same on GT3, GT5 and here:** `and what came meanwhile is read after it`. The words did come after 5.5 s, inside the 2 to 40 s; what is missing is the other half of the row: at that moment the goal panel is not visible though a goal is set. One cough here too (gasps=1). The run began at 13:10 a second time, because the box was restarted under the first.

SWIM, DROWN and SAVE lines:
```
  [PASS] JETTY :: the prompt names Wade's Boats -- [@interact] Hire a boat at Wade's Boats
  [PASS] SWIM :: walking into the pond, the player swims -- (-78.04477, -2.6725, 34.42144)
  [PASS] SWIM :: swimming costs stamina -- 99.3 -> 85.0
  [PASS] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=1 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."]
  [PASS] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 69.7
  [PASS] SWIM :: swimming back, the player walks out of the water -- (-67.17831, -0.824235, 41.46844)
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 11.5 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-54.21883, -0.043152, 25.81799)
    at Wade's feet: 2.70 m from the post, 2.00 m from him, turned 0 degrees off him, wet 1.00
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] DROWN :: Osric's line stands alone -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [FAIL] DROWN :: and what came meanwhile is read after it -- after 5.5 s: What came meanwhile.
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] SAVE :: the valley comes back
  [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
  [PASS] SAVE :: and does not dry him -- 0.60, saved at 0.60
  [PASS] SAVE :: a save made as he goes down has the fall in it
  [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.740335, 41.90602)
  [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: Continue keeps the war saddle fitted and the barding bought -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "war_saddle" } }
```

