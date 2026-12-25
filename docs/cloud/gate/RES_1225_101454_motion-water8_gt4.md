# Result 1225_101454_motion-water8_gt4 (final)
- branch: claude/prod-motion-water; run on c2766f79; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

**test_n_water_e2e, the machine where he did not drown on 932b17740: he drowns now.** All DROWN and SAVE rows are green here. The two red rows are the SWIM ones of GT3 and GT10, with their numbers (gasps=0, hp 100.0 -> 0.0); I read them as GT3 does: the test waits for the toast `choke`, which is not said any more once the fight has begun, and holds him under until he is down.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_n_water_e2e | - | RED (exit 1) | 541 | 4.8 | 0 | 4242 | c2766f79 |

test_n_water_e2e, the failing lines:
```
  [FAIL] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=0 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "You are going under! Get to the bank!"]
  [FAIL] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 0.0
N_WATER_E2E_SUMMARY: passed=63 failed=2
```

test_n_water_e2e, the lines asked for:
```
  [PASS] SWIM :: walking into the pond, the player swims -- (-78.2062, -2.6725, 34.36033)
  [PASS] SWIM :: swimming costs stamina -- 99.3 -> 84.4
  [FAIL] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=0 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "You are going under! Get to the bank!"]
  [FAIL] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 0.0
  [PASS] SWIM :: swimming back, the player walks out of the water -- (-54.21709, 0.416456, 29.02847)
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 10.0 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 250 min, hp 50, (-55.0, -0.072048, 28.4)
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] SAVE :: the valley comes back
  [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
  [PASS] SAVE :: a save made as he goes down has the fall in it
  [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.740444, 41.90602)
  [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: Continue keeps the war saddle fitted and the barding bought -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "war_saddle" } }
```
