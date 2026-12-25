# Result 1225_101454_motion-water8_gt6 (complete, by GT6)
- branch: claude/prod-motion-water @ c2766f79; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **2 pass, 3 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 3

taken by GT6: suites test_n_water_e2e (once, as one of the three machines), test_climb_out, test_line_climb, test_n_water_rules, 10:15 UTC. **What is not named here is free.**

**test_climb_out, 47 of 52. Four of the five red rows (CO7 three times, CO8) are one number in the test and nothing in the game:** the common water of its ponds ends at `p.x < 379.0` (test_climb_out.gd:160). The new CO16 builds two ponds more, so all that comes after it lies 40 m further on, past that edge: there he stands in no water ("out in 0.00 s", "stands at -0.70"). The CO8 row that brings its own water is green. Cure: 419.0 there. I run it so (row "water_to_419").
**The fifth is CO16's own plant:** "taken away in the middle of it he stays where he was set down" is green (0.00 m); planted, "not knowing it, he is drawn back to the edge" moves him 0.07 m only, more than 2.0 is wanted. So the row does not show yet that it is the new rule that keeps him.

**Tried with 419.0: CO7 and CO8 are all green** (out in 1.52 s, 2.63 s in plate; wading 0.50 over the water). Left is only CO16's plant.
**test_line_climb and test_n_water_rules are green.**

**test_n_water_e2e on this machine: 63 of 65, the same two SWIM rows with the same numbers as at GT3 and GT10.** On 3a0f3bfa (with its missing preload added) the same box had 65 of 65 half an hour before. So it is not the machine, it came in with c2766f79, and GT3's cause fits (RES_1225_101454_motion-water8_gt3.md): since this sha `_warn(slot, "choke", ...)` is said only while `fight_of(slot) <= 0.0`, and the test waits for it to let go of the key. All DROWN and SAVE rows are green. The DROWN, SAVE and SWIM rows, whole:
```
  [PASS] SWIM :: walking into the pond, the player swims -- (-78.20621, -2.6725, 34.36032)
  [PASS] SWIM :: swimming costs stamina -- 99.3 -> 85.0
  [FAIL] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=0 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "You are going under! Get to the bank!"]
  [FAIL] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 0.0
  [PASS] SWIM :: swimming back, the player walks out of the water -- (-54.19465, 0.430124, 29.04581)
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 10.2 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 250 min, hp 50, (-55.0, -0.072048, 28.4)
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] SAVE :: the valley comes back
  [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
  [PASS] SAVE :: a save made as he goes down has the fall in it
  [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.740029, 41.90602)
  [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
```

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_climb_out | c2766f79 | **FAIL** rc=5 | 269 | 3.1 | 0 |
| test_line_climb | c2766f79 | pass | 84 | 3.1 | 0 |
| test_n_water_rules | c2766f79 | pass | 141 | 4.3 | 0 |
| test_n_water_e2e | c2766f79 | **FAIL** rc=1 | 562 | 5.0 | 0 |
| gt6_climb_out (water_to_419) | c2766f79 | **FAIL** rc=1 | 265 | 3.1 | 0 |

**test_climb_out** @ c2766f79 (rc=5, 269 s)
```
  [FAIL] CO16 :: planted, not knowing it, he is drawn back to the edge: 0.07 m
  [FAIL] CO7 :: 0 kg with 100 wind: out in 0.00 s
  [FAIL] CO7 :: 45 kg with 3 wind: out in 0.00 s
  [FAIL] CO7 :: plate makes it slower: 0.00 s against 0.00 s
  [FAIL] CO8 :: wading: stands at -0.70 over the water
CLIMB OUT: 52 checks, 5 failed
```

test_climb_out @ c2766f79, lines asked for:
```
  [PASS] CO16 :: taken away in the middle of it he stays where he was set down (0.00 m)
  [FAIL] CO16 :: planted, not knowing it, he is drawn back to the edge: 0.07 m
  [FAIL] CO7 :: 0 kg with 100 wind: out in 0.00 s
  [FAIL] CO7 :: 45 kg with 3 wind: out in 0.00 s
  [FAIL] CO7 :: plate makes it slower: 0.00 s against 0.00 s
  [FAIL] CO8 :: wading: stands at -0.70 over the water
```

test_line_climb @ c2766f79, lines asked for:
```
  [PASS] LC11 :: set down elsewhere off the ladder he is there, 6.00 m from it
```

test_n_water_rules @ c2766f79, lines asked for:
```
  [PASS] CHOKE :: a second without breath costs health and does not yet beat him -- hp 26.0
  [PASS] CHOKE :: at no health left the water has beaten him: down, not dead
  [PASS] CHOKE :: rescued: hours, health, wound and purse as after any other fall, told in the water's words -- { "outcome": &"rescued", "victor": &"water", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"minor", "wound_chance": 0.4, "text": "Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.", "wound_text": "There is still water in your chest. It will be a while before you are what you were.", "wake_at": (-55.0, -0.107107, 28.4) }
  [PASS] CHOKE :: rescued: he does not wake in the water -- (-55.0, -0.107107, 28.4)
  [PASS] CHOKE :: rescued: told once, the next fall is its own
  [PASS] CHOKE :: robbed: hours, health, wound and purse as after any other fall, told in the water's words -- { "outcome": &"robbed", "victor": &"water", "hours": 4, "hp": 0.5, "coin_taken": 40, "wound": &"minor", "wound_chance": 0.4, "text": "Somebody had you out of the water, and your purse out of your belt. You wake on the bank, 40 coppers the poorer.", "wound_text": "There is still water in your chest. It will be a while before you are what you were.", "wake_at": (17.33119, 2.251807, 42.96247) }
  [PASS] CHOKE :: robbed: he does not wake in the water -- (17.33119, 2.251807, 42.96247)
  [PASS] CHOKE :: robbed: told once, the next fall is its own
  [PASS] CHOKE :: left: hours, health, wound and purse as after any other fall, told in the water's words -- { "outcome": &"left", "victor": &"water", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"minor", "wound_chance": 0.4, "text": "Nobody saw you go under. The water laid you on the bank, and it is hours later.", "wound_text": "There is still water in your chest. It will be a while before you are what you were.", "wake_at": (17.33119, 2.251807, 42.96247) }
  [PASS] CHOKE :: left: he does not wake in the water -- (17.33119, 2.251807, 42.96247)
  [PASS] CHOKE :: left: told once, the next fall is its own
  [PASS] EDGE :: nothing in the shallows, more with less air, and closing as he goes under
  [PASS] EDGE :: a line the first time in his journey, and not again -- Your arms are heavy. Make for the bank.
```

**test_n_water_e2e** @ c2766f79 (rc=1, 562 s)
```
  [FAIL] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=0 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "You are going under! Get to the bank!"]
  [FAIL] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 0.0
```

test_n_water_e2e @ c2766f79, lines asked for:
```
  [PASS] SWIM :: walking into the pond, the player swims -- (-78.20621, -2.6725, 34.36032)
  [PASS] SWIM :: swimming costs stamina -- 99.3 -> 85.0
  [FAIL] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=0 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "You are going under! Get to the bank!"]
  [FAIL] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 0.0
  [PASS] SWIM :: swimming back, the player walks out of the water -- (-54.19465, 0.430124, 29.04581)
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 10.2 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 250 min, hp 50, (-55.0, -0.072048, 28.4)
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] SAVE :: the valley comes back
  [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
  [PASS] SAVE :: a save made as he goes down has the fall in it
  [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.740029, 41.90602)
  [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: Continue keeps the war saddle fitted and the barding bought -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "war_saddle" } }
```

**gt6_climb_out (water_to_419)** @ c2766f79 (rc=1, 265 s)
```
  [FAIL] CO16 :: planted, not knowing it, he is drawn back to the edge: 0.07 m
CLIMB OUT: 52 checks, 1 failed
```

gt6_climb_out (water_to_419) @ c2766f79, lines asked for:
```
  [PASS] CO16 :: taken away in the middle of it he stays where he was set down (0.00 m)
  [FAIL] CO16 :: planted, not knowing it, he is drawn back to the edge: 0.07 m
  [PASS] CO7 :: 0 kg with 100 wind: out in 1.52 s
  [PASS] CO7 :: 45 kg with 3 wind: out in 2.63 s
  [PASS] CO7 :: plate makes it slower: 2.63 s against 1.52 s
  [PASS] CO8 :: wading: stands at 0.50 over the water
  [PASS] CO8 :: wading, the shore called dry: stands at 0.50 over the water
CLIMB OUT: 52 checks, 1 failed
```
