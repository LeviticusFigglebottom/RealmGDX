# First look: the first minutes of a new journey

Lane `claude/prod-first-look`. Frames are from the real New Journey flow, windowed, through
`tools/visual_audit/first_look.gd`. Sheets: `before_and_after.png` (round one), `before_and_after_2.jpg` (round two).

## What changed, round two

1. **Every talk shows the speaker** (`dialogue/talk_lens.gd`, one lens for the inn, the valley and the hamlet). Face and
   shoulders stand over the panel, hat included, near eye level and lit. The lens tries places round the speaker until
   nothing stands between; the speaker turns to it and puts down what their hands are doing. The listener, their weapon
   and first-person hands are not drawn. Compass, bars and banners step aside.
2. **Falls** (`falls_mist.gdshader`, `voxel_craft.gd` prop `falls_rock`). Soft drifting mist without rings; nine mossed
   boulders break the fall's edges.
3. **Dusk words follow the light**: "Amber Dusk" from 17:30, "Blue Dusk" from 19:15, "Starlit Night" from 20:54.
4. **Flames** (`voxel_fire.gdshader`, `voxel_flame.gd`). One shape for bowls, braziers, torches, forge, candles and
   hearths: yellow at the root, orange to red at a moving tip. The valley's fires are one draw call.
5. **Arrival**. The hero starts 3.8 m further up the lane, past the dark grass bank. Tufts soften the kerbs.
6. **Words**. A line told by the inn's story card is not pinned beside it. "Truly, truly. Mind, that's worth a penny".
7. **Saving in the Flagon**. A save made inside wrote the inn's own world, and Continue opened a stranger's square at
   night without the quest. It now writes the journey, with the purse, satchel and deeds from inside; Continue stands at
   the Flagon's door. Quick-load inside restores the room, if it was saved on this visit.
8. **Far mountain** (`voxel_overworld.gd`, far ring). The rows of dashes were the sides of its 4 m steps, lit as walls.
   They are lit as the slope now. The player's own lens ends at 400 m, so only picture tools see this mountain.

## What changed, round one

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
| test_first_look | 9/9 |
| test_followups, test_m2_ux_and_knobs, test_m2_fixes | all pass; 121 of 121 places round the inn's regulars give a clear portrait |
| test_opening_g32_scene_gate | 28/28 |
| test_inn_purse (IP06 now also holds an indoor save to the journey's file) | 10/10 |
| test_flagon_door, test_wave8_inn_activities | 12/12, 36/36 |
| test_ws3_talk, test_ws3_hamlet_talk_live | 19/19, 5/5 |
| test_world_grammar, test_valley_ground, test_landmarks_dry, test_valley_grounding | 49/49, 16/16, 55/55, 7/7 |
| test_first_ten_minutes, test_orientation_line, test_orientation_live | 9/9, 25/25, 16/16 |
| test_hud_layout, test_ui_safe_zone | 124/124, 382/382 |
| test_valley_polish, test_valley_mounts | 21/21, 97/97 |
| test_day_clock, test_weather_climate_integrated | 22/22, 1120/1120 |
| test_tavern_interior, test_actor_fade_and_stick, test_ws9b_casters, test_zero_raw_rng | 60/60, 45/45, 27/27, 12/12 |
| Ground confetti, 4 windows, `--strict` | 0 singles, 0 tiny, 0 bumps |
| Lints: input `--strict-raw --scan game`, raw RNG, mouse capture | 0 hits each |
| data_tools_ci.sh | 1 fail: `docs/FORK_DRIFT.md` is stale (refreshed at integration, not by lanes) |
| test_grand_full_game_e2e | 43/44: G35 expects 126 actions, the data has 127 (not this lane's) |

The ground, orientation, first ten minutes, weather, tavern, fade, casters, RNG and grand audit rows ran before the last
merge of integration and the last camera and far mountain edits; the others after it.

Tests whose meaning changed: test_followups F1 and the M2 camera checks ask for the speaker's face and shoulders over the
panel, where they asked for both heads; the listener is not drawn, so their head no longer counts as in the way.
test_day_clock expects "Blue Dusk" at 19:30 and 20:00. test_inn_captions_prose expects "Truly, truly. Mind, ...". No stored golden file was changed.

Draw calls in the arrival shot: at most 240 (blade; limit 350).

## Frames (`frames/`)

| Frame | What it shows |
|---|---|
| 01, 02, 03 | The arrival at 4.5 s; 02 (staff) and 03 (the choice, bow) are from round one |
| 04, 05 | The falls at 09:00 and 20:00 |
| 06, 07 | The barrow's mouth and the stable at 20:00, "Blue Dusk". The hero's head hides the stable's lantern |
| 08, 09, 10 | The yard, the Flagon's door, the first view inside; from round one |
| 11 | Marta's first talk. Her skin shows pale and dark stripes: that is her figure, not the light |
| 12 | All 26 speakers. In the inn, Old Wendel's tankard stands before the corner of his beard |
| 13, 14 | Continue from a save made on the lane, and from one made inside the Flagon |
| 15 | The far mountain at 10:00 through a 1600 m lens |

The "before" frames on the second sheet were stored with 256 colours, which adds banding of its own. The mountain's
"before" is the people lane's picture, from another camera.

## Not done, not verified

- Wendel's tankard (frame 12): the test's places are clear, the place the capture tool talks from is not.
- Cost in milliseconds of the new flames, mist and camera search was not measured; CPU and GPU were shared.
- The talk lens was not tried in split screen.
