# First look: the first minutes of a new journey

Lane `claude/prod-first-look`. Frames are from the real New Journey flow, windowed, through
`tools/visual_audit/first_look.gd`. `before_and_after.png` is the one sheet to open first.

## What changed

1. **Arrival** (`scenes/valley/valley_arrival.gd`). A new journey opens on the south lane with the hero seen from behind,
   the village ahead and the Flagon's lamp lit. The lens settles for 5 s; any key or a push of the look ends it. The card
   and stray prompts wait until it is over.
2. **Dusk** (`world/weather/atmosphere_rig.gd`). The sun goes east, south, west; 18:00 is golden, then blue, with stars
   and lit windows. Clear mornings are clear.
3. **First choice** (`ui/road_choice_panel.gd`). A proper panel with two large answers, keys 1, 2, Enter and Esc.
4. **Waterfall** (`world/grammar/falls_sheet.gdshader`, `voxel_overworld.gd`). One curved sheet over three ledges with
   foam, mist and spray, in place of hanging slabs.
5. **Sunken Barrow** (`voxel_craft.gd`, `valley_site_plan.gd`). A portal of great stones with a capstone, fire bowls,
   candles and a level forecourt. Nothing floats. Banks beside graded roads have turf, earth and rock.
6. **The walk**. `smithy_yard` is at the forge. The Flagon and the stable have working lamps. Fences no longer hang on
   cliffs, the hay fork is a fork, figures at the lens are hidden, and chimney smoke is a soft ribbon.
7. **Into the Flagon** (`scenes/inn/`). The hero enters with the door frame round the whole room. Stage directions read as
   prose ("Wendel whittles curled pine shavings.") or are not shown; only speech floats, and a floating line cut by
   the edge of the screen is hidden.
8. **First conversation** (`dialogue/ui/dialogue_panel.gd`). The name fills its plaque, the list ends on a whole row with
   "3 more below", and the panel sits low so that both speakers are in view, with a soft light on them.
9. **Continue and notices**. "Galormar (old_empire)" reads "Galormar". A resumed journey turns the lens to the nearest open
   view. Discovery notices and the chronicle's "Because:" lines are in plain words.

## Gates

| Check | Result |
|---|---|
| test_first_look (new, FL01 to FL09) | 9/9 |
| test_world_grammar | 49/49 |
| test_valley_ground | 16/16 |
| test_landmarks_dry | 55/55 |
| test_first_ten_minutes | 9/9 |
| test_orientation_line, test_orientation_live | 25/25, 16/16 |
| test_hud_layout, test_ui_safe_zone | 124/124, 382/382 |
| test_valley_polish, test_valley_mounts | 21/21, 97/97 |
| test_flagon_door, test_inn_purse, inn activities | 12/12, 10/10, 36/36 |
| test_ws3_talk, test_ws3_hamlet_talk_live | 19/19, 5/5 |
| test_weather_climate_integrated | 1120/1120 |
| Ground confetti, 4 windows, `--strict` | 0 singles, 0 tiny, 0 bumps |
| Lints: player singleton, input `--strict-raw --scan game`, raw RNG | 0 hits each |
| data_tools_ci.sh | 54/55: `docs/FORK_DRIFT.md` is stale (refreshed at integration, not by lanes) |
| test_followups | 8/9: F3 fails when Harl stands in the test's line of sight; 3 of 3 with the old inn entry too |
| test_m2_fixes | 1 fail: a player dropped on seated Brannoc's head; on record in `docs/slice/ws9b` |
| test_live_play_fixes_b | 9/10: Belorgard architecture draw calls (570 > 180); on record in `docs/prod/ui` |

No stored golden file was changed.

Draw calls in the arrival shot: at most 270 (staff and blade, two seeds; limit 350).

## Frames (`frames/`)

| Frame | What it shows |
|---|---|
| 01, 02 | The arrival at 4.5 s, blade and staff (another seed) |
| 03 | The choice with the second answer lit, bow |
| 04, 05 | The falls by day and at night. The right edge is still a hard line against the cliff |
| 06 | The barrow's mouth at night |
| 07 | The stable's lantern at 20:00. The hero's head hides the lantern itself |
| 08 | The yard by day. The guided walk of the tool ends against a cart, and the card covers part of the view |
| 09 | The Flagon's door |
| 10 | The first view inside |
| 11 | Marta's first talk. Her head is large and near the lens; the bar leaves the camera little room |

The "before" frames on the sheet are from the Lead's audit (`lead_a1`) and `docs/prod/ui/frames`.

## Not done, not verified

- Continue: the open view is proven by FL09 in the running valley (a hero saved beside the Flagon's wall), not by a windowed
  frame of a real save.
- Cost in milliseconds of the new load work was not measured; CPU and GPU were shared with other lanes.
- The inn shows the opening line twice, at the top left and on the story card.
- The village name banner says "Amber Dusk" at 20:00, when the sky is already blue.
