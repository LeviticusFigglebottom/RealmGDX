# Result 1225_125223_motion-water12b_gt8 (final, 13:56 UTC, by GT8)
- branch: claude/prod-motion-water@00f62329; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_n_water_e2e | **FAIL** | 1 | 425 | 0 | 2 |
| test_out_of_the_water | guard | 124 | 2703 | 0 | 0 |
| test_swim_and_needs | PASS | 0 | 39 | 0 | 0 |
| test_toast_whole | PASS | 0 | 39 | 0 | 0 |

**test_n_water_e2e** (rc=1, 425 s)
```
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-54.21883, -0.043152, 25.81799)
  [FAIL] DROWN :: and what came meanwhile is read after it -- after 5.5 s: What came meanwhile.
N_WATER_E2E_SUMMARY: passed=67 failed=1
```

**test_out_of_the_water** (rc=124, 2703 s)
```
  [FAIL] OW8 :: steered as a player does, 0 kg: 2 of 54 places keep him over 10 s, the longest 33.7 s
  [FAIL] OW8 :: steered as a player does, 45 kg: 2 of 54 places keep him over 10 s, the longest 60.0 s
(tail)
     IN VAIN (-86.8, 24.5) to (-87.0, 24.4), 0 kg, ten seconds, then another shore: at (-89.8, -2.65, 24.2): he stood on it and slid back
     LOW LEDGE (-65.4, 16.4) to (-73.6, 11.6), 0 kg, dry after ten seconds but no further that way: at (-75.83, -1.2, 10.23), 0.40 over the water
     IN VAIN (-125.9, 165.6) to (-118.2, 166.6), 0 kg, ten seconds, then another shore: at (-118.66, -2.0, 166.41): the edge lies 0.62 over the water, within his reach and yet refused
     IN VAIN (-131.6, 173.9) to (-120.7, 176.8), 0 kg, ten seconds, then another shore: at (-121.03, -1.92, 176.76): a deck over his head
     HELD  (-131.6, 173.9) to (-120.7, 176.8), 0 kg: 60.0 s, 3 leaps, ends at (-134.0, -2.67, 186.0), wall false (0.0, 0.0, 0.0); the bank over the water -0.90 -0.90 -0.40 -0.40 -0.40 -0.40 0.60 0.60 0.60 0.60 1.10 1.25 1.40 1.55 1.71 
     IN VAIN (-127.6, 183.1) to (-121.9, 183.9), 0 kg, ten seconds, then another shore: at (-122.21, -1.68, 183.79): the edge lies 0.87 over the water, within his reach and yet refused
     IN VAIN (-134.9, 190.1) to (-146.1, 188.6), 0 kg, ten seconds, then another shore: at (-145.82, -1.99, 188.58): the edge lies 0.69 over the water, within his reach and yet refused
     IN VAIN (-127.6, 210.4) to (-125.8, 210.4), 0 kg, ten seconds, then another shore: at (-126.16, -1.99, 210.58): the edge lies 0.43 over the water, within his reach and yet refused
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

**test_out_of_the_water: my clock stopped it after 2700 s, no verdict as a whole.** Rows it reached: OW4 to OW8, then lines IN VAIN without a verdict; OW4 and OW7 are green, OW8 has its two known reds (2 of 54 places over 10 s bare, 2 of 54 with 45 kg, the longest 60.0 s; the hub has 1 to 4 of 54 at GT3, GT4 and GT10). The place that holds him 60 s: (-131.6, 173.9) to (-120.7, 176.8), 0 kg, ends at (-134.0, -2.67, 186.0).

