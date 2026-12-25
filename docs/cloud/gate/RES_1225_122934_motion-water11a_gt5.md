# Result 1225_122934_motion-water11a_gt5 (final, 13:01 UTC, by GT5; 2 of 2)
- taken by GT5, 2026-12-25 12:30 UTC
- branch: claude/prod-motion-water @ b380b019; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, up to 2 other jobs beside

| suite | verdict | seconds | peak GB | SCRIPT ERROR | orphan/leak lines |
|---|---|---|---|---|---|
| test_every_script_loads | PASS | 249 | 3.0 | 0 | 0 |
| test_n_water_e2e | **red** (exit 1) | 961 | 4.7 | 0 | 2 |



### test_n_water_e2e: 15 lines
```
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 10.8 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-54.21883, -0.043152, 25.81799)
    at Wade's feet: 2.70 m from the post, 2.00 m from him, turned 0 degrees off him, wet 1.00
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] SAVE :: the valley comes back
  [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
  [PASS] SAVE :: and does not dry him -- 0.60, saved at 0.60
  [PASS] SAVE :: a save made as he goes down has the fall in it
  [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.73987, 41.90602)
  [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] GEARSAVE :: Continue keeps the war saddle fitted and the barding bought -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "war_saddle" } }
```

### test_n_water_e2e: failing lines
```
  [FAIL] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=2 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."]
```

## Notes
- test_n_water_rules is not run: 00f62329 (motion-water12) has this commit in it and goes first by the lane's word.
- test_n_water_e2e on b380b019: one row red here too, SWIM with gasps=2, the second cough GT10 counted. DROWN and SAVE rows are green and stand whole above. 00f62329, which has the cure, is running now (motion-water12a).
