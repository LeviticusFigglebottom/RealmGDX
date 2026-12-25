# Result 1225_081228_motion-drown2_gt9 (complete, by GT9)
- branch: claude/prod-motion-water @ 0534d195; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 8; leak or orphan lines: 2

**Taken by GT9, 08:16 UTC: test_n_water_e2e with DROWN_TRACE=1.** A first start without the variable was stopped by me at once and is not in the table.

**The drowning itself is right:** held under he has lost his air after 7 s, is down after 12.2 s, and wakes by the post for 38 coppers (all three DROWN rows green, trace below, uncut). **What is red begins after the load:** first SAVE "a save made as he goes down has the fall in it"; from there he cannot board the boat from the bank, and no card can be built any more (`present` and `dismiss` on Nil in valley_water.gd:454, valley_mounts.gd:1361 and 1411, valley_saddle.gd:243). That looks like one state: after the load the key and the cards do not belong to a standing hero. Not looked into further.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_n_water_e2e (DROWN_TRACE=1) | 0534d195 | **FAIL** rc=1 | 429 | 5.1 | 8 |

**test_n_water_e2e (DROWN_TRACE=1)** @ 0534d195 (rc=1, 429 s)
```
  [FAIL] SAVE :: a save made as he goes down has the fall in it
  [FAIL] RETURN :: the boat is boarded again from the bank
  [FAIL] RETURN :: rowed back to the jetty head -- 60.0 s
  [FAIL] RETURN :: the prompt offers to tie up
  [FAIL] RETURN :: interact ties her up and steps onto the jetty
  [FAIL] RETURN :: the card offers the return -- { "id": "return", "text": "Return the hired skiff", "hint": "Tie her up at the jetty head first.", "enabled": false }
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
  [FAIL] RETURN :: the deposit comes back and the skiff is his again -- 486 -> 486
  [FAIL] GEAR :: interact at the rail opens Harrow's Stable
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
  [FAIL] GEAR :: the gear card opens
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'Nil'.
```

test_n_water_e2e (DROWN_TRACE=1) @ 0534d195, lines asked for:
```
  [PASS] START :: New Journey launches -- settlement=Galormar seed=1
  [PASS] START :: the Living Valley is ready
  [PASS] JETTY :: the boatwright's post stands on dry walkable ground by the jetty -- (-55.0, -0.107107, 28.4)
  [PASS] JETTY :: the prompt names Wade's Boats -- [@interact] Hire a boat at Wade's Boats
  [PASS] JETTY :: interact at the post opens the boatwright's card
  [PASS] HIRE :: the card offers a hire, a sale and leave -- [{ "id": "hire", "text": "Hire a skiff (6 copper, 20 deposit)", "hint": "Moored back at this jetty, the deposit is returned. Your purse holds 150 copper.", "enabled": true }, { "id": "buy", "text": "Buy a skiff (90 copper)", "hint": "Yours for the journey; she stays where you leave her. Your purse holds 150 copper.", "enabled": true }, { "id": "leave", "text": "Leave", "hint": "", "enabled": true }]
  [PASS] HIRE :: hiring takes the fee and the deposit from the one purse -- 150 -> 124
  [PASS] HIRE :: a skiff is tied at the jetty head
  [PASS] HIRE :: she floats -- (-71.3, -1.727096, 30.25)
  [PASS] BOARD :: on the jetty head the prompt offers to board -- [@interact] Board your boat
  [PASS] BOARD :: interact boards her: carried in the rower's seat -- (-71.3, -1.546653, 30.25)
  [PASS] ROW :: the forward key rows her south across the pond -- (-71.3, -1.796004, 30.25) -> (-68.00669, -1.782857, 41.90602) rowed 12.4 m in 9.0 s
  [PASS] ROW :: a bank stops her: she is still on water -- (-68.00669, -1.782857, 41.90602)
  [PASS] ROW :: the rower rides along
  [PASS] LAND :: the prompt offers to step ashore -- [@interact] Step ashore
  [PASS] LAND :: interact steps ashore onto dry, walkable ground -- (-66.75669, -0.838532, 41.90602)
  [PASS] LAND :: she stays where she was left -- (-68.00669, -1.740513, 41.90602)
  [PASS] SWIM :: walking into the pond, the player swims -- (-78.10389, -2.6725, 34.40523)
  [PASS] SWIM :: swimming costs stamina -- 99.3 -> 84.4
  [PASS] SWIM :: held under, the swimmer is warned, chokes while his head is down, and coughs when it is up -- gasps=1 toasts=["There\'s your skiff, tied at the jetty head. Bring her back to the jetty and you\'ll have your deposit again.", "Your lungs burn. Swim up!", "Water is in your lungs. Up, up!", "Your head breaks the surface and you cough up half the pond."]
  [PASS] SWIM :: up in time he has lost health and is on his way -- hp 100.0 -> 78.8
  [PASS] SWIM :: swimming back, the player walks out of the water -- (-67.68013, -1.874297, 41.30447)
    drown 0.5 s: (-80.0, -3.29, 30.0), water -1.60, ground -4.50, air 97.0666666666667 under true, hp 78.8, swims true climbs false crouched false
    drown 1.0 s: (-80.0, -4.14, 30.0), water -1.60, ground -4.50, air 89.0666666666667 under true, hp 78.8, swims true climbs false crouched false
    drown 1.5 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 81.0666666666667 under true, hp 78.8, swims true climbs false crouched false
    drown 2.0 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 73.0666666666668 under true, hp 78.8, swims true climbs false crouched false
    drown 2.5 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 65.0666666666668 under true, hp 78.8, swims true climbs false crouched false
    drown 3.0 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 57.0666666666668 under true, hp 78.8, swims true climbs false crouched false
    drown 3.5 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 49.0666666666668 under true, hp 78.8, swims true climbs false crouched false
    drown 4.0 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 41.0666666666669 under true, hp 78.8, swims true climbs false crouched false
    drown 4.5 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 33.0666666666669 under true, hp 78.8, swims true climbs false crouched false
    drown 5.0 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 25.0666666666669 under true, hp 78.8, swims true climbs false crouched false
    drown 5.5 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 17.066666666667 under true, hp 78.8, swims true climbs false crouched false
    drown 6.0 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 9.06666666666694 under true, hp 78.8, swims true climbs false crouched false
    drown 6.5 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 1.06666666666694 under true, hp 78.8, swims true climbs false crouched false
    drown 7.0 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 0.0 under true, hp 72.7, swims true climbs false crouched false
    drown 7.5 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 0.0 under true, hp 66.6, swims true climbs false crouched false
    drown 8.0 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 0.0 under true, hp 57.5, swims true climbs false crouched false
    drown 8.5 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 0.0 under true, hp 51.5, swims true climbs false crouched false
    drown 9.0 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 0.0 under true, hp 45.4, swims true climbs false crouched false
    drown 9.5 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 0.0 under true, hp 36.3, swims true climbs false crouched false
    drown 10.0 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 0.0 under true, hp 30.2, swims true climbs false crouched false
    drown 10.5 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 0.0 under true, hp 24.2, swims true climbs false crouched false
    drown 11.0 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 0.0 under true, hp 15.1, swims true climbs false crouched false
    drown 11.5 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 0.0 under true, hp 9.0, swims true climbs false crouched false
    drown 12.0 s: (-80.0, -4.49, 30.0), water -1.60, ground -4.50, air 0.0 under true, hp 2.9, swims true climbs false crouched false
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 12.2 s, hp 0.0
  [PASS] DROWN :: Osric Wade had him out: he wakes by the post, three hours on, for the price it says -- Osric Wade saw you go under and had you out with a boathook. He sat by you until you could breathe, and he asks 38 coppers for the wet night. | 38 of 524, 191 min, (-55.0, -0.064274, 28.4)
  [PASS] DROWN :: a purse with nothing in it pays nothing, a full one never more than the most
  [PASS] SAVE :: the pause menu's Save Journey writes the journey
  [PASS] SAVE :: Continue on the title loads the journey -- quick.rlmsav
  [PASS] SAVE :: the valley comes back
  [PASS] SAVE :: a load does not heal him -- 0.42, saved at 0.42
  [FAIL] SAVE :: a save made as he goes down has the fall in it
  [PASS] SAVE :: the boat lies where she was left -- (-68.00669, -1.74, 41.90602) vs (-68.00669, -1.740513, 41.90602)
  [PASS] SAVE :: the hire and its deposit are kept -- { 0: { "boat_id": 1, "deposit_cp": 20 } }
  [FAIL] RETURN :: the boat is boarded again from the bank
  [FAIL] RETURN :: rowed back to the jetty head -- 60.0 s
  [FAIL] RETURN :: the prompt offers to tie up
  [FAIL] RETURN :: interact ties her up and steps onto the jetty
  [FAIL] RETURN :: the card offers the return -- { "id": "return", "text": "Return the hired skiff", "hint": "Tie her up at the jetty head first.", "enabled": false }
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
          GDScript backtrace (most recent call first):
              [0] _present_card (res://scenes/valley/n/valley_water.gd:454)
              [1] _on_card_choice (res://scenes/valley/n/valley_water.gd:475)
              [2] _water (res://scenes/valley/n/tests/test_n_water_e2e.gd:415)
              [3] _press_interact (res://scenes/valley/n/tests/test_n_water_e2e.gd:117)
              [4] _frames (res://scenes/valley/n/tests/test_n_water_e2e.gd:53)
  [FAIL] RETURN :: the deposit comes back and the skiff is his again -- 486 -> 486
  [PASS] GEAR :: the saddle node is built with the valley
  [FAIL] GEAR :: interact at the rail opens Harrow's Stable
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
          GDScript backtrace (most recent call first):
              [0] _present_card (res://scenes/valley/valley_mounts.gd:1361)
              [1] _on_card_choice (res://scenes/valley/valley_mounts.gd:1421)
              [2] _saddle (res://scenes/valley/n/tests/test_n_water_e2e.gd:433)
              [3] _press_interact (res://scenes/valley/n/tests/test_n_water_e2e.gd:117)
              [4] _frames (res://scenes/valley/n/tests/test_n_water_e2e.gd:53)
  [PASS] GEAR :: the horse is bought
  [PASS] GEAR :: owning a horse, the stable's card offers tack and gear -- ["saddle", "horse_sale", "horse_bags:bramble", "talk", "gear", "leave"]
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
          GDScript backtrace (most recent call first):
              [0] _on_card_choice (res://scenes/valley/valley_mounts.gd:1411)
              [1] _saddle (res://scenes/valley/n/tests/test_n_water_e2e.gd:440)
              [2] _press_interact (res://scenes/valley/n/tests/test_n_water_e2e.gd:117)
              [3] _frames (res://scenes/valley/n/tests/test_n_water_e2e.gd:53)
  [FAIL] GEAR :: the gear card opens
  [PASS] GEAR :: it offers the war saddle, the curb bridle and barding -- ["fit:riding_saddle", "buy:war_saddle", "fit:snaffle_bridle", "buy:curb_bridle", "fit:no_barding", "buy:quilted_caparison", "buy:mail_barding", "leave"]
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
          GDScript backtrace (most recent call first):
              [0] _present_card (res://scenes/valley/n/valley_saddle.gd:243)
              [1] _on_card_choice (res://scenes/valley/n/valley_saddle.gd:262)
              [2] _saddle (res://scenes/valley/n/tests/test_n_water_e2e.gd:446)
              [3] _frames (res://scenes/valley/n/tests/test_n_water_e2e.gd:53)
  [PASS] GEAR :: the war saddle is bought and fitted -- 350 -> 290
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
          GDScript backtrace (most recent call first):
              [0] _present_card (res://scenes/valley/n/valley_saddle.gd:243)
              [1] _on_card_choice (res://scenes/valley/n/valley_saddle.gd:262)
              [2] _saddle (res://scenes/valley/n/tests/test_n_water_e2e.gd:450)
              [3] _frames (res://scenes/valley/n/tests/test_n_water_e2e.gd:53)
SCRIPT ERROR: Invalid call. Nonexistent function 'present' in base 'Nil'.
          GDScript backtrace (most recent call first):
              [0] _present_card (res://scenes/valley/n/valley_saddle.gd:243)
              [1] _on_card_choice (res://scenes/valley/n/valley_saddle.gd:262)
              [2] _saddle (res://scenes/valley/n/tests/test_n_water_e2e.gd:454)
              [3] _frames (res://scenes/valley/n/tests/test_n_water_e2e.gd:53)
  [PASS] GEAR :: barding slows her and costs her stamina; taken off, she is herself -- mail 0.90/1.25
SCRIPT ERROR: Invalid call. Nonexistent function 'dismiss' in base 'Nil'.
          GDScript backtrace (most recent call first):
              [0] _on_card_choice (res://scenes/valley/n/valley_saddle.gd:259)
              [1] _saddle (res://scenes/valley/n/tests/test_n_water_e2e.gd:457)
              [2] _frames (res://scenes/valley/n/tests/test_n_water_e2e.gd:53)
SCRIPT ERROR: Invalid call. Nonexistent function 'is_open' in base 'Nil'.
          GDScript backtrace (most recent call first):
              [0] _saddle (res://scenes/valley/n/tests/test_n_water_e2e.gd:460)
              [1] _frames (res://scenes/valley/n/tests/test_n_water_e2e.gd:53)
  [PASS] ORPHANS :: teardown leaves no orphan nodes -- orphans=0
```
