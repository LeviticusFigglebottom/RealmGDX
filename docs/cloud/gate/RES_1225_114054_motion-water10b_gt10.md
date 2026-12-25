# Result 1225_114054_motion-water10b_gt10 (complete, by GT10)
- branch: claude/prod-motion-water @ 82c0bee8; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 11:43 UTC: test_n_water_e2e, test_swim_pose, test_climb_out.** What is not named here is free.

**test_climb_out is not run on 82c0bee8: superseded by b380b019 (1225_122943_motion-water11b).** test_swim_pose is green.

**test_n_water_e2e on this machine is not green on 82c0bee8 (the note of motion-water11 has it green on three; this is one of them): one row of SWIM, `gasps=2` where the test wants 1.** Everything he is told is right this time ("Your lungs burn", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."), health 100 to 72.7, and every DROWN and SAVE row is green. The count is read a second after the first cough (line 362), and in that second a second one is counted here; by that, his head goes under and comes up again within it. A guess from the code, not traced. That part of the test is the same on b380b019, where this machine runs it next (motion-water11c). A `>= 1`, or no second cough within a second or two in the game, would settle it.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_water_e2e | 82c0bee8 | **FAIL** rc=1 | 443 | 5.2 | 0 |
| test_swim_pose | 82c0bee8 | pass | 197 | 3.2 | 0 |

**test_n_water_e2e** @ 82c0bee8 (rc=1, 443 s)
```
  [FAIL] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=2 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."]
```

test_n_water_e2e @ 82c0bee8, lines asked for:
```
  [PASS] SWIM :: walking into the pond, the player swims -- (-78.01365, -2.6725, 34.4947)
  [PASS] SWIM :: swimming costs stamina -- 100.0 -> 85.7
  [FAIL] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=2 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."]
  [PASS] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 72.7
  [PASS] SWIM :: swimming back, the player walks out of the water -- (-67.68114, -1.875355, 41.3051)
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 11.5 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-54.21883, -0.043152, 25.81799)
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] SAVE :: the valley comes back
  [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
  [PASS] SAVE :: a save made as he goes down has the fall in it
  [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.740294, 41.90602)
  [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: Continue keeps the war saddle fitted and the barding bought -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "war_saddle" } }
N_WATER_E2E_SUMMARY: passed=64 failed=1
```

test_swim_pose @ 82c0bee8, lines asked for:
```
  [PASS] SP12 :: the head's joint over the water, lowest and highest: fresh 0.03 0.07, tired -0.09 0.03
  [PASS] SP12 :: planted, rested again he is not taken for tired (0.03)
  [PASS] SP13 :: the water has him, 0 kg: two seconds later he is 0.48 m deeper, face down 82 degrees
  [PASS] SP13 :: the water has him, 45 kg: two seconds later he is 2.69 m deeper, face down 86 degrees
  [PASS] SP14 :: out of wind: gone after 12.5 s; each time from ["3.4", "5.4", "7.8", "10.6"] s, his head's joint up to ["0.03", "0.04", "0.03", "0.02"] and down to ["-0.10", "-0.20", "-0.35", "-0.46"]; then down to -4.59
  [PASS] SP14 :: out of wind, in mail: gone after 6.9 s; each time from ["0.9", "3.1", "5.9"] s, his head's joint up to ["0.00", "-0.01", "-0.03"] and down to ["-0.17", "-0.33", "-0.17"]; then down to -4.72
  [PASS] SP14 :: planted, with wind left: he swims on (0.00)
  [PASS] SP15 :: out of air under water he fights his way up and is over it (0.15 at most)
  [PASS] SP16 :: a sword and shield, leather, plate: [0.0, 0.21022410381343, 0.40536004644211, 0.90470301942505] of a load
```
