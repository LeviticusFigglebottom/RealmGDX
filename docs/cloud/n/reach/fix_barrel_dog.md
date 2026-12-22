# Lane N repair: the performer's barrel, Patch the hound, E does what the prompt says

Branch `claude/cloud-n-fix-barrel-dog` (from `origin/claude/cloud-z-all`). QA audit 1 items 4 and 3 (lane N's share).
Test: `game/scenes/valley/n/tests/test_n_fix_barrel_dog.gd` (CI: `test_n_fix_barrel_dog`, ~2.5 min).

## What the player did, what was wrong

| | the player | what happened |
|---|---|---|
| barrel | by the Sunken Flagon, E on "Step up on the performer's barrel", "Play a tune" | 20-25 copper at once ("25 copper in tips from a crowd of 18"), no time passed, no effort. A day's work pays less. |
| hound | adopted Patch, opened his card, pressed "Feed Patch (2 copper)" again and again | each press took 2 copper and gave +10 loyalty, even with hunger 0 (60 -> 70 -> 80 -> 100). |
| key | (a) the barrel's prompt showing, E | the Flagon rented a room and slept 13 h: `try_interact` gave the key up when any resident stood nearer by its own rule, which the prompt did not use, so `LivingValley.legacy_key_action` rested. |
| | (b) "[E] Talk to Nell Barrow", E | Patch's card opened: the family's prompt was refreshed every 0.25 s, the key decided fresh, so for up to a quarter second the HUD and the key disagreed (a running hound crosses reach that fast). |

Reproduced from New Journey by keys before the fix (`test_n_fix_barrel_dog` on the unfixed tree, 8 red):
`BARREL :: the set is played out` (clock +0 min), `it costs stamina` (100 -> 100), `tips are bounded` (tips 20, crowd 14),
`DOG :: walking at Patch ... E opens his card` (the hound at heel is out of reach; see open items), and four
`AGREE :: arriving at ... pressing E at once` (HUD '' -> the barrel's / Sooty's / the table's card).

## What now happens

- **Barrel** (`ValleyFamily.perform`, data `stage` in `data/ai/valley_family.json`): a set takes `minutes` (60) of the
  valley's time through `ValleyLand.pass_time` (the living clock, as the land's work moves it) and `stamina` (15) of
  the hero's; too worn out, it says so and does nothing. It pays once a performing night, any act (`per_day` 1;
  the night turns at `night_turns` 06:00, so 23:30 and 00:30 are one night). Tips are bounded by
  `tip_cap`: `tips_base_cp` 2 + `tips_per_skill_cp` 2 a skill level + 1 a `listeners_per_cp` 4 listeners, never over
  `tips_max_cp` 14 (crowd 14 at skill 1: 7 copper). The sim takes the bound as `perform_act`'s optional
  `tip_cap_cp` (0 = none: other callers unchanged). The card's acts say "(an hour)".
- **Hound** (`ValleyFamily.feed_pet`, `pet_hungry`): a pet eats only when hungry (`pets.hungry_at` 10; a new stray
  is 15, a hound gains 22 a day, a cat 16). Not hungry: the toast "Patch sniffs the food and turns away: not
  hungry. You keep your copper.", no charge, nothing changes; the card's Feed row hints "Not hungry". Loyalty grows
  from one meal a valley day (`fed_day` on the pet); a second meal the same day only fills them.
- **The key** (`ValleyFamily.key_target`, `prompt_for`, `try_interact`): the prompt and the key read one decision
  (the family's nearest thing unless the valley's own pick is nearer: `ValleyKeyGate`, the pick the HUD shows when
  ours is not up). The extra "a resident is nearer" rule in `try_interact` is gone. The prompt is synced every
  physics frame, after the player's body has moved (`process_physics_priority` 100), and the key acts only on the
  prompt the HUD shows (`shown_prompt`): if ours is up but now names something else, the press only refreshes it;
  if another system's prompt is up, the key is left to it. No edit in `living_valley.gd` or `valley_key_gate.gd`.

Saved: `fed_day` sits on the pet and `night` on each performance, inside the family's saved `pets` /
`performances` (`FamilyHeirPetsSim.to_dict`, row in `docs/SAVES.md`); an older save's performance carries only
`day`, read as that night.

## The test (`test_n_fix_barrel_dog`)

New Journey through the wizard (`LifeJourney.begin`); keys through `Input.parse_input_event` (E, Esc), the move key
held with the camera turned toward the goal (QA's `walk_keys`/`seek`, copied in), the card's buttons through their
pressed signal (`LifeJourney.press_card`). It only reads state. Every place was reached by keys in the runs here
(the stepping fallback is logged as `STEP` if the keys stick).

- BARREL: HUD names the barrel; E opens its card with the clock unmoved; "act:lute" moves the clock >= 55 min, costs
  >= half the stamina, pays 1..14 copper and no more than `tip_cap`; "act:ballad" the same night pays nothing and
  takes no time.
- DOG: the stray hound by keys, E, "Take Patch home"; Patch reached by keys (turn the camera round: at heel he
  trots past to the new "ahead"; E the moment the HUD says "See to Patch"); fed hungry: -2 copper, loyalty up; fed
  twice more: no copper, no loyalty, the newest toast says not hungry.
- AGREE: six arrivals (barrel, dice table, stray cat; from 5 m and 7 m) by keys, E pressed one drawn frame after
  arriving: the card is the one the HUD named (or no family card when the HUD named something else) and the clock
  does not move.
- ERRORS: 0 SCRIPT ERROR.

Planted faults (each run on the fixed tree, then reverted; see the branch's report for the red lines):

| fault | red check |
|---|---|
| `tip_cap` returns 999 (no bound) | BARREL tips are bounded |
| `perform_allowed` always ok | BARREL another act the same night pays nothing |
| `pet_hungry` always true | DOG fed, Patch turns the food away (1, 2), the newest toast says not hungry |
| no `ValleyLand.pass_time` in `perform` | BARREL an hour on the valley's clock |
| no stamina spend in `perform` | BARREL it costs stamina |
| the prompt synced every 0.25 s again (as before) | AGREE arriving ... the card is the one the HUD named (3 of 6; two presses went to the Flagon's rest: clock +704 and +480 min) |
| `feed_pet` keeps the second meal's loyalty | `test_n_family_unit` MEAL loyalty grows from the first meal only (60 -> 70 -> 80) |

## For the PC to photograph

1. New Journey (defaults): it is 18:00. Walk to the Sunken Flagon; the barrel stands a few steps from its door
   (the lute case and the minstrel's hat beside it). Photograph the HUD "[E] Step up on the performer's barrel".
2. E, "Play a set of tunes (an hour)". Photograph the card's notice / toast "An hour on the barrel: N copper in tips
   from a crowd of M" (N at most 14) and the clock one hour on (about 19:1x); the stamina bar down.
3. Press "Sing ballads (an hour)": greyed, hint "You have played here tonight. Come back tomorrow evening."
4. Kneel by the stray hound (a few steps past the barrel), E, "Take Patch home". Turn the camera round; when "[E] See to
   Patch" shows, E, "Feed Patch (2 copper)" once (purse -2, loyalty 70), then again: photograph the toast "Patch
   sniffs the food and turns away: not hungry. You keep your copper." and the purse unchanged.
5. Run up to the dice table and press E as you arrive: the dice card opens, never a room at the Flagon.

## Open

- A following pet stays `follow_m` (2.2 m) ahead of the player, outside its 1.8 m reach, and runs faster (5.5 m/s)
  than a sprint (5.0): walking at it never reaches it; the player reaches it only as it trots past (turning
  round), or right after adopting. Widening a following pet's reach was tried and dropped: an always-in-reach dog
  then took E from the Flagon's rest (`legacy_key_action` is not in the valley's pick, so `ValleyKeyGate` cannot
  weigh it; `test_n_family_e2e` CHILD went red). A heel/sit behaviour, or the legacy rest in the valley's pick
  (lane Z), would let a pet stand in reach.
- The HUD's prompt panel visibility (`ValleyHUD._sync_ambient_visibility`) is refreshed on its own events, not with
  every prompt change; the test reads `prompt_text()`.
- "Loyalty from one meal a day" (`fed_day`) is not reached by the reach test (a second meal in a day needs a hound
  at hunger >= 65, days unfed); `test_n_family_unit` MEAL checks it with the hunger set up directly.
