# M2 owner playtest: "One Evening at the Inn" (10 minutes)

**Launch:** double-click `Play_M2.bat` in the repo root. The first load generates the dungeon (about 10 s). Later loads use `user://dungeon_cache.bin` (about 4 s).
**Scene:** `game/scenes/inn/inn_evening.tscn`. Press **F1** in the game for the controls.
**Automated proof of the gates (39 checks):** run
`godot --headless --fixed-fps 60 --path game --script res://scenes/inn/tests/gate_run.gd`
(results go to `game/scenes/inn/tests/gate_run_result.txt`). This playtest is about feel, which the script cannot judge.

## Controls

| Key | Action |
|---|---|
| WASD, Shift, Space, C | Move, sprint, jump, crouch |
| Mouse | Look |
| V | Switch between first and third person |
| LMB | Attack: tap for light, hold for heavy |
| RMB | Block |
| Alt | Dodge |
| F | Shove |
| Q | Swap blade and axe |
| R or 1/2/3 | Stance |
| Y (hold) | Yield |
| X | Sit |
| E | Talk to the person under the crosshair, or open a door |
| T | Lift that person's purse, or Marta's strongbox takings |
| 4 / 5 / 6 | Select Flame / Tide / Storm |
| G | Cast the selected spell as a bolt |
| H | Cast the selected spell as a touch |
| N | Rest until tomorrow evening |
| Esc | Pause and settings |

In a conversation, use 1–9 to pick a line and Esc to leave.

## The script (about 10 minutes, in this order)

1. **Arrival (0:00–1:00).**
   - You start in the tunnel outside the Sunken Flagon's door, at dusk.
   - The top-left corner shows your **opening hook** in blue: your personal tie to one regular, then the dusk line. It stays pinned for about 45 s. The room's tells and barks scroll underneath it.
   - Turn around (180°). The **gibbet** hangs in the middle of the view down the tunnel, with its cage and bones. This is the dark POI. Its remains follow your gore setting: *off* is an empty cage, *low* is bones, *full* adds rotted rags and stains.
   - Walk in.
   - *Q1: Does the place feel inhabited at once?*
2. **Tell two apart (1:00–1:30).**
   - Stand inside the door and look around for 30 seconds. Do not talk to anyone.
   - Each regular has a visible tell (Brannoc rattles dice, Wendel whittles, Odile glances round, Pip sings) and idle barks over their heads.
   - **Gate question G1:** *Within 30 seconds, could you tell two of them apart and say one thing about each?*
3. **Talk (1:30–3:00).**
   - Press **E** on Marta at the bar, then on your tie partner from the hook.
   - Try two topics each.
   - *Q2: Do they sound like different people? Does the tie feel personal?*
4. **Settings (3:00–3:30).**
   - Press **Esc**.
   - Switch the combat style to *directional* and back.
   - Set gore to *full*. The gibbet's variant changes at once. Gore is your own setting: it shapes blood on hits, the gibbet and your own dialogue, not the other players'.
   - Change the mouse sensitivity.
   - Switch the camera to *third person* and back (V does the same in the game).
   - Resume.
5. **Soak then shock (3:30–4:30).**
   - Press **5** (Tide) and **G** at a seated regular, twice. The log says *"Your water jet soaks Tobble to the skin."* A splash of Tide is not an attack, so they stay seated.
   - Press **6** (Storm) and **G** at the same one. The log says *"Your lightning strikes Tobble. Soaked, the charge runs right through."*
   - Compare with a lightning bolt on a dry one.
     - **What the wet one takes:** about 6 times the *shock* (gate run: 30 vs 4.7).
     - **What the dry one takes:** heat and burn from the bolt instead.
     - **So in hp:** the soaked one loses about 1.5 times as much (gate run: 34 hp against 23). Almost all of it comes from the charge; the soaked one still takes a little heat and burn (gate run: about 1 heat and 3 burn).
   - Lightning is an attack.
     - The one you hit convulses for about 2 s.
     - Then they either come for you (the bold, the hot-headed and the watch) or back away (the timid).
     - Friends of theirs nearby may join in.
   - **Gate question G2:** *Did soak-then-shock work, and did it read on screen?*
6. **Swinging (4:30–6:00).**
   - Fight whoever came for you, or shove Harl. Use light and heavy attacks, block, dodge, and a stance change.
   - Yield (**Y**) if you are losing.
   - **Gate question G5:** *Is swinging fun? List what felt wrong.*
7. **Burn the strongroom door (6:00–7:30).**
   - Go up the stairs to the balcony.
   - Guest room 3 (the brass "3") is Marta's strongroom, with a boarded door.
   - Press **4** (Flame). Stand right at the door, since kindle is a touch spell with about 1.5 m reach from your hand. Press **H** (kindle) on the door, low down, until it catches. That usually takes one to three kindles.
   - **Then step back** along the balcony, 3 m or more. A burning door is hot. Standing in front of it costs about 15 hp each time you go up to it, and your clothes can catch and burn for 3 hp a second. If you stay there you will go down.
   - Watch it smoke and burn through (about 30 s).
   - Once the room has seen the fire for 20 s (`sim.fire_response_delay_s`), Marta raises the alarm.
     - The bold regulars run to the water butt by the bar, up the stair and onto the balcony, and throw buckets on the fire.
     - The timid ones head for the inn door.
   - When the gap is open (the log says so), wait for the flames to die down. Then walk through and press **T** on the strongbox.
   - **Gate question G3:** *Did burning the door open the way? Is burning fun?*
8. **A deed and the next day (7:30–9:30).**
   - In front of witnesses, lift Wendel's purse (**T**).
   - Press **N** to rest until tomorrow evening. The rest runs at `time.rest_compression` (120×), so a full day passes in about 15 s. You cannot move while you rest.
   - Talk to Mags. She brings up what you did, and Wendel will too.
   - Stay until after 21:00. Rusk, the watch, comes in and walks up to you about it: pay, go quietly, or resist.
   - **Gate question G4:** *Did one deed change what someone said the next day?*
9. **Wrap-up (9:30–10:00).**
   - *Q3: What would you change first?*
   - *Q4: Is swinging and burning fun enough to build on (GAME_PLAN M2: 2–3 iterations budgeted)?*

## Things that are known to be rough

- NPCs have no navmesh yet.
  - They walk in straight lines, and they step out to the inn door when they get wedged on benches.
  - Firefighters take the stair by two fixed waypoints, at its foot and its top.
- When you walk into a seated regular, you are kept a step away from them, so the camera never ends up inside their body.
- Tobble's seat is the first thing you see from the door. The view is busy but not blocked.
- A fire left alone spreads through the inn's timber. The MatterSim step rises to 15–25 ms per tick at about 500 awake bricks, and the frame rate drops.
- There is no audio for combat hits beyond placeholder thuds.
- Remote players are not wired to a network. The two-slot proof is in the gate run (G5).
