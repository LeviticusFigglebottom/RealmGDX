# Result 1225_132523_motion-water13b_gt3 (final, 13:36 UTC, by GT3)
- branch: claude/prod-motion-water @ fd694dd2a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**All 69 rows pass, on the machine that had the red row in 00f623297.** SWIM, DROWN and SAVE lines whole:
    [PASS] SWIM :: walking into the pond, the player swims -- (-78.54293, -2.6725, 34.35954)
    [PASS] SWIM :: swimming costs stamina -- 99.3 -> 84.4
    [PASS] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=1 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."]
    [PASS] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 72.7
    [PASS] SWIM :: swimming back, the player walks out of the water -- (-67.10828, -0.851113, 41.57266)
    [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 11.8 s, hp 0.0
    [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 252 min, hp 50, (-54.21883, -0.043152, 25.81799)
    [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
    [PASS] DROWN :: Osric's line stands alone -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
    [PASS] DROWN :: and what came meanwhile is read after it -- after 5.5 s: What came meanwhile.
    [PASS] DROWN :: and the goal stands there again -- shown false, on the card true: Reach the door of the Sunken Flagon before full dark.
    [PASS] SAVE :: the pause menu's Save Journey writes the journey
    [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
    [PASS] SAVE :: the valley comes back
    [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
    [PASS] SAVE :: and does not dry him -- 0.60, saved at 0.60
    [PASS] SAVE :: a save made as he goes down has the fall in it
    [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.740541, 41.90602)
    [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
    [PASS] SAVE :: the pause menu's Save Journey writes the journey
    [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
    [PASS] GEARSAVE :: Continue keeps the war saddle fitted and the barding bought -- { "owned": ["mail_barding", "war_saddle"], "fitted": { "barding": "no_barding", "saddle": "war_saddle" } }

1 pass, 0 not; SCRIPT ERROR lines 0; leaks at exit: test_n_water_e2e

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_n_water_e2e | PASS | 449 | 4.9 | 2 |
