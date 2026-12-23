# Lane N reach: `player.needs` (hunger, thirst, fatigue, warmth, disease, remedies)

Part `needs`, branch `claude/cloud-n-needs`. Proof: `game/scenes/valley/n/tests/test_n_needs_e2e.gd` (New Journey,
then player commands only) and `test_n_needs_unit.gd`.

## Modes: off / light / full

The schema knob is `player.needs` (`data/config/schema.json:3635`), options `off`, `wet_cold`, `full`, default
`wet_cold`, tier advanced, reach live. The lane brief's **light is `wet_cold`**: warmth and wetness only (NeedsSim:
rain, swimming, the hearth, the weather's temperature; the HUD's "Chilled"/"Soaked"). No new option was added, so no
schema, knob-id, doc or save change was needed; `ValleySession.set_player_needs_mode` (`valley_session.gd:362`)
already maps any value other than `off`/`full` (so `light` too) to `wet_cold`. Old saves are untouched.

Note for the lead: the brief says "off by default"; the schema default is `wet_cold` (warmth only, which existed
before this part). Nothing added here runs unless the journey chose `full`, so the default journey (and `off`)
behaves exactly as before. Changing the default is a design call, not made here.

## The player's path (before this part)

| Step | Where | State |
|---|---|---|
| Title -> New Journey -> world rules | `schema_config.gd:250` `is_offered` (reach live, tier advanced: the "advanced" filter of the rules page) | reachable: "Needs: Off / Wet cold / Full" |
| launch -> valley | `main_menu.gd` `launch_new_world` puts it in `session_config.overrides`; `valley_session.gd:734` reads `player.needs` | reachable |
| wet/cold every frame | `living_valley.gd:1645` NeedsSim.tick_slot (hearth, rain, water, weather) | live (HUD "Chilled"/"Soaked") |
| full needs drain | `living_valley.gd` ticked FullNeedsDiseaseSim at `dt/60` hours per real second (not the game clock; no exertion, no weather) | panel-ish: numbers moved, nothing read them |
| effects | `stamina_regen_mult` etc. computed, read by nothing in the valley | missing |
| eat / drink / sleep / remedy | sim ops existed (`needs_consume`, `needs_rest`, `cure_disease`, `valley_sim_command_router.gd:562-582`), no place offered them; "Rest at the Tavern" did not rest the full needs | missing |
| disease sources | river water, sick residents, outbreaks: none in the valley | missing |
| switch at run time | dev console `livelihoods needs <off|wet_cold|full>` (`world_hud_orchestrator.gd:3406`) | panel only |

## What is reachable now (needs = full)

New node `ValleyNeeds` (`game/scenes/valley/n/valley_needs.gd`), built from `ValleyEconomyBinding.after_world_ready`
(`valley_economy_binding.gd:340`).

- **Drain on the game clock**: `_on_clock_advanced` (`valley_needs.gd:304`) counts every move of the LivingClock
  (its hourly steps at 30 real minutes a day, a night's sleep, time inside the Flagon); `drain_to_now` (:311) drains
  them in game hours (steps of at most 2 h) with the exertion averaged since the last move: idle 0.7, walking 1,
  sprinting or fighting 2, swimming 2.2. Warmth: the weather's temperature (with its day/night swing), rain, water
  and the hearth, as NeedsSim already does each frame (the clock drain does not step cold a second time:
  `wet_cold_dt_sec = 0`, unit gate NU07). Moves of the Chronicle by others are ignored, as LivingClock ignores them.
- **Felt, never cruel** (`_apply_effects`, :390): the hero's stamina regenerates at the needs' pace, clamped to
  0.5..1.25 of the hero's own rate. Nothing here downs or kills; hunger, thirst and fatigue cap at 100 (gate NE12:
  three days without food, famished, alive, standing). The sim's `exhausted_downed` flag stays unread on purpose.
- **Readout** (`hud_parts`, :419): one line in the HUD's existing condition label, only when a need matters:
  Hungry/Famished (hunger >= 45/70), Thirsty/Parched (thirst >= 45/70), Weary/Exhausted (fatigue >= 50/75), and the
  name of a disease once its symptoms show. Toasts: thirst at 70, a disease's first symptoms; the sim's own notices
  (hunger, fatigue, disease) go to the NoticeFeed.
- **The village well** (landmark `village_well`, (-8.5, 6.5) by Belorgard's green): `[E] Drink from the well`,
  clean water, free.
- **The river at the cove** (anchor `cove_shore`, about (-6.5, 17)), or anywhere while wading:
  `[E] Drink from the river (the water is not clean)`; FullNeedsDiseaseSim may give Swamp Ague (0.65 x virulence).
- **The Flagon's serving hatch** (3.2 m to the side of the tavern's door, outside it): `[E] The Flagon's serving
  hatch` opens a card: "A hot meal and a mug of ale (8 copper)" (hunger -70, thirst -40, a 6-hour stew buff) or
  "Take a room and sleep till morning" (LivingValley.action_rest_tavern: the room is rented, the clock runs to
  first light, then `after_sleep` drains the night as sleep and rests: fatigue to 0, warm and dry).
  The old "Rest at the Tavern" path rests the full needs too (one hook, `living_valley.gd:2444`).
- **The hearth** (`SWIM_HEARTH_VOX`): warms and dries, as before.
- **Matron Edyth Barrow, the healer** (the step of her cottage `cottage_nw`, about (-22.5, 11.5) west of the green, or Edyth herself
  wherever she is out and about): `[E] Matron Edyth, the healer` opens a card with the remedy for each disease you
  show (Willow-Bark Tonic 6, Hearth-Broth Tincture 6, Yarrow Poultice 5, Silverleaf Draught 10) and the broad
  purge (18); paying cures it through the `cure_disease` op. No remedy is sold to the well.
- **Belorgard's fever** (`NeedsOutbreak`, `game/scenes/valley/n/needs_outbreak.gd`): 1 or 2 days into the journey
  (from the seed) up to 2 adult residents fall sick with Camp Pox; notice "A spotted fever is going round
  Belorgard..."; a sick resident out of doors coughs a line at a player within 3 m and may pass it on (0.45 at the
  next clock move); the Silverleaf Draught and the purge cost 1.5x while it lasts; each resident is well again 2-3
  days after the start (notice), and the outbreak ends within 4 days, once per journey, no deaths.
- **Saves**: the player's needs and diseases were already in LivelihoodsSession's export
  (`valley_state.livelihoods_json`); the fever is the new `valley_needs` adapter (TRVL, mixed; shared section),
  `valley_needs_save.gd`, registered at `valley_session.gd:674`, staged at `:2864`. Gate NE11.

## needs = off (and the default, wet_cold)

`ValleyNeeds.active()` is false: `_process` returns on its first line, the clock handler adds nothing, no prompt,
no candidate, no readout, the hero's stamina regen is never touched, no outbreak is planned, and the save's
`valley_needs` section is only `{schema_version: 1}`. Gate NE13 (a second New Journey with Needs: Off, 30 game hours:
needs digest unchanged, 0 minutes drained, regen 24.00 -> 24.00, no prompt at the well, outbreak "none").

## Still missing / open

- Own bed: wired on `claude/cloud-n-all`: `ValleyHomestead.sleep_at_home` (own bed or camping on the plot) calls `ValleyNeeds.after_sleep`.
- Inside the Flagon (inn scene): no needs prompts there; time spent inside is drained on return (clock move).
- Campfires away from the hearth, clothing insulation, cleanliness/washing places: not offered.
- `light` is not a separate option in New Journey (it is "Wet cold"); renaming the option label is a menu call.
- Observed, outside this part: crossing midnight on the living clock moves the Chronicle a further day
  (`ValleySession._on_p5_day` -> `advance_world_days` -> `m13_session.advance_ticks(n_days * 1440, chronicle)`,
  `valley_session.gd` ~1952); this part drains only the clock's own minutes, so it is not doubled here.

## For the PC to photograph (needs = full, New Journey -> world rules -> advanced -> Needs: Full)

1. Belorgard's green at noon after ~12 game hours: the HUD condition line "Hungry · Thirsty".
2. The village well (-8.5, 6.5), facing it: prompt "Drink from the well".
3. The Flagon's front, 3 m left of the door: prompt and the hatch card (meal / room).
4. Edyth's door, cottage_nw (about (-22.5, 11.5)), with Swamp Ague: the healer's card with remedies.
5. Day 2-3 of the journey, morning: a coughing resident's bark line (the sick are named in the fever notice).
