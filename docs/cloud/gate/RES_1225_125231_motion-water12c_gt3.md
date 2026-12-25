# Result 1225_125231_motion-water12c_gt3 (final, by GT3; the repeat of test_defeat_frame alone was not made)

**test_defeat_frame ran and was red by one row, a measure of time beside another game (below); the repeat alone on the box was started and stopped twice, and is free.** A line here at 20:32 UTC of 25 December said it had never finished: wrong.

- branch: claude/prod-motion-water @ 00f623297; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside


**test_n_water_e2e: 67 of 68, the red one is the second new DROWN row, and it is not the machine:** GT8 has the same (after 5.2 s there, 5.5 s here). The time is as wanted and the line is there; so what fails must be the row's other half, the goal panel, which is not visible at that moment though there is a goal. **A copy that prints it says why: the game is right, the row too strict.** At that moment and for ten seconds after: goal text "Reach the door of the Sunken Flagon before full dark.", `_goal_on_card` TRUE, alone 0.00, no overlay, no dialogue, nothing suppressed. The guided road's card is open and says the same step, so the panel is put away on purpose (`_sync_ambient_visibility`). The row should take `_goal_on_card` as well as `goal.visible`.

**test_defeat_frame: 18 of 19**, `DF3 no frame of the defeat or the wake over 100 ms [longest, best of up to 3: cpu 148 ms, clock 150 ms ...]`: a measure of time, taken beside another game; it runs once more alone, as `alone`.

SWIM, DROWN and SAVE lines whole:
    [PASS] SWIM :: walking into the pond, the player swims -- (-78.55898, -2.6725, 34.42669)
    [PASS] SWIM :: swimming costs stamina -- 100.0 -> 85.0
    [PASS] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=1 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."]
    [PASS] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 66.6
    [PASS] SWIM :: swimming back, the player walks out of the water -- (-67.10503, -0.851264, 41.57323)
    [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 11.2 s, hp 0.0
    [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-54.21883, -0.043152, 25.81799)
    [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
    [PASS] DROWN :: Osric's line stands alone -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
    [FAIL] DROWN :: and what came meanwhile is read after it -- after 5.5 s: What came meanwhile.
    [PASS] SAVE :: the pause menu's Save Journey writes the journey
    [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
    [PASS] SAVE :: the valley comes back
    [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
    [PASS] SAVE :: and does not dry him -- 0.60, saved at 0.60
    [PASS] SAVE :: a save made as he goes down has the fall in it
    [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.740129, 41.90602)
    [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
    [PASS] SAVE :: the pause menu's Save Journey writes the journey
    [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
    [PASS] GEARSAVE :: Continue keeps the war saddle fitted and the barding bought -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "war_saddle" } }

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: test_defeat_frame, test_n_water_e2e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_defeat_frame | **red** | 301 | 4.5 | 1 |
| test_n_water_e2e | **red** | 503 | 4.9 | 1 |

test_defeat_frame:
```
FAIL DF3 no frame of the defeat or the wake over 100 ms  [longest, best of up to 3: cpu 148 ms, clock 150 ms, an hour's step 0.1 ms]
```

test_n_water_e2e:
```
  [FAIL] DROWN :: and what came meanwhile is read after it -- after 5.5 s: What came meanwhile.
```
