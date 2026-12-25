# Result 1225_132512_motion-water13a_gt10 (complete, by GT10)
- branch: claude/prod-motion-water @ fd694dd2; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **1 pass, 0 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**Taken by GT10, 13:26 UTC: test_n_water_e2e, one of the three machines.** An import comes first; the drowning's rows will be copied whole.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_water_e2e | fd694dd2 | pass | 426 | 5.1 | 0 |

test_n_water_e2e @ fd694dd2, lines asked for:
```
  [PASS] JETTY :: interact at the post opens the boatwright's card
  [PASS] HIRE :: the card offers a hire, a sale and leave -- [{ "id": "hire", "text": "Hire a skiff (6 copper, 20 deposit)", "hint": "Moored back at this jetty, the deposit is returned. Your purse holds 150 copper.", "enabled": true }, { "id": "buy", "text": "Buy a skiff (90 copper)", "hint": "Yours for the journey; she stays where you leave her. Your purse holds 150 copper.", "enabled": true }, { "id": "leave", "text": "Leave", "hint": "", "enabled": true }]
  [PASS] SWIM :: walking into the pond, the player swims -- (-78.47131, -2.6725, 34.34789)
  [PASS] SWIM :: swimming costs stamina -- 99.3 -> 84.4
  [PASS] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=1 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."]
  [PASS] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 69.7
  [PASS] SWIM :: swimming back, the player walks out of the water -- (-67.6553, -0.851363, 41.38817)
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 11.5 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-54.21883, -0.043152, 25.81799)
    at Wade's feet: 2.70 m from the post, 2.00 m from him, turned 0 degrees off him, wet 1.00
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] DROWN :: Osric's line stands alone -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] DROWN :: and what came meanwhile is read after it -- after 5.5 s: What came meanwhile.
  [PASS] DROWN :: and the goal stands there again -- shown false, on the card true: Reach the door of the Sunken Flagon before full dark.
  [PASS] RETURN :: the card offers the return -- { "id": "return", "text": "Return the hired skiff", "hint": "Your purse holds 524 copper.", "enabled": true }
  [PASS] GEAR :: owning a horse, the stable's card offers tack and gear -- ["saddle", "horse_sale", "horse_bags:bramble", "talk", "gear", "leave"]
  [PASS] GEAR :: the gear card opens
N_WATER_E2E_SUMMARY: passed=69 failed=0
```
