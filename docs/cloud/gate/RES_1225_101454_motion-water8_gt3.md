# Result 1225_101454_motion-water8_gt3 (final, 10:29 UTC, by GT3)
- branch: claude/prod-motion-water @ c2766f794; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**test_n_water_e2e, the third machine: 63 passed, 2 failed, both in SWIM. By the code this is no matter of the machine: the test waits for a line that is no longer said.** (Read from the code and the row, not proved by a second run.)
- The test holds the dive until `toast_log.has(prompt("choke"))` ("Water is in your lungs. Up, up!"), 14 s at most. His toasts in the row: the skiff, "Your lungs burn. Swim up!" (`breath`), "You are going under! Get to the bank!" (`fight`). `choke` never came.
- Since 6f0bccf3f `_choke` (valley_water.gd) says `choke` only while `fight_of(slot) <= 0`. But SwimController._fight begins the fight in the very step in which the breath is out under water (`choked`), so by then it is over 0.
- So the test holds him under the full 14 s; at 14 health a second he is down after about 7, `hp 100.0 -> 0.0`, `gasps=0`.
- Mend in the test: wait for `fight` as well as `choke`, and let the row ask for either.

All DROWN, SAVE and GEARSAVE rows pass; whole:
    [PASS] SWIM :: walking into the pond, the player swims -- (-78.10529, -2.6725, 34.49726)
    [PASS] SWIM :: swimming costs stamina -- 99.3 -> 85.0
    [FAIL] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=0 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "You are going under! Get to the bank!"]
    [FAIL] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 0.0
    [PASS] SWIM :: swimming back, the player walks out of the water -- (-54.1907, 0.430975, 29.03972)
    [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 9.8 s, hp 0.0
    [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 250 min, hp 50, (-55.0, -0.072048, 28.4)
    [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
    [PASS] SAVE :: the pause menu's Save Journey writes the journey
    [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
    [PASS] SAVE :: the valley comes back
    [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
    [PASS] SAVE :: a save made as he goes down has the fall in it
    [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.740077, 41.90602)
    [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
    [PASS] SAVE :: the pause menu's Save Journey writes the journey
    [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
    [PASS] GEARSAVE :: Continue keeps the war saddle fitted and the barding bought -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "war_saddle" } }

0 pass, 1 not; SCRIPT ERROR lines 0; leaks at exit: test_n_water_e2e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_n_water_e2e | **red** | 512 | 4.7 | 1 |

test_n_water_e2e:
```
  [FAIL] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=0 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "You are going under! Get to the bank!"]
  [FAIL] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 0.0
```
