# Lane N part "cards": the play review's card and prompt items (INBOX_Z, 2026-12-22 03:00 ET)

Branch `claude/cloud-n-rv-cards`, from `claude/cloud-z-all` `8ad22a4b`. Items 12, 13, 15, 29, 30. None was cured on
the base tree (the new test is 16 passed / 27 failed there, see below). Item 11 (money table) is not touched.

New test: `test_n_cards_e2e` (`game/scenes/valley/n/tests/test_n_cards_e2e.gd`, CI row at the tail of
`tools/ci/run_godot_headless_ci.ps1`, ~3 min). New Journey through the wizard (LifeJourney), then the interact action
and the wait key (N) through `Input.parse_input_event`, and the cards' buttons pressed as a click sends them. The
expected minutes and prompt words are read from `data/ai/land.json` by the test itself, not from the code under test.
Two setup steps are code: the purse is topped up to 40 for the boat hire if New Journey gave less, and the lock-up
sentence is started by `ValleyLaw.start_sentence` (getting arrested by input is X's `test_life_law` LW4-LW5).

## Per item

### 12. People who are asleep keep trading: fixed

- `data/ai/land.json`: every place's `keeper` has `who` ("The buyer", "The farmer", "The miller's boy", "The foreman",
  "The warden") and `hours` `[6, 20]` (the same 06:00-20:00 the bodies stood before, now one number for both); lines
  `keeper_gone` ("%s has gone home; come back after %s.") and `keeper_gone_hint` ("%s is back at %s").
- `ValleyLand.keeper_here(place)` (the sky's hour within the keeper's hours) drives the bodies (`_process`) and the
  trades. A trade is `buy:*`, `rent`, `sow:*` (the farmer sells the seed), `fodder`, `sell:*` (`ValleyLand.is_trade`).
  Outside the hours those buttons are off with the hint "The farmer is back at six", and `_choose` refuses them too.
  The player's own work at the place (till, water, harvest, cast, dig, hunt, feed from his own grain, collect, eat,
  salt) goes on at any hour.
- The buyer's card at night: body "The buyer has gone home; come back after six.", no sale. Her prompt at night:
  "[E] Look over the buyer's empty stand (the buyer is back at six)".
- A card open when its keeper goes home (`ValleyLand._watch_keeper`, every 0.5 s, and after any button whose work runs
  past the hour): the buyer's card closes with the toast "The buyer has gone home; come back after six."; the other
  places' cards stay (the player's own work is on them) but lose their trades, with the keeper's going said on the card.
- Other card keepers with hours in the valley (not N's, not changed):
  - `ValleyPlaces` (`game/world/wild/places/valley_places.gd`, PC lane): the wild places' "day people" are shown
    06:00-19:30 (`on_valley_tick`); whether their cards' trades follow that was not checked here.
  - The deeds' market stalls (`valley_deeds_presenter.gd`): already shut by their keeper's hours
    (`deeds_stall_shut`, `closed_stall_line`).
  - X's fence (`valley_law_life.gd`): already keeps his hours (19:00-05:00, "Look down the alley" by day).
  - N's own needs places have no keeper hours: the Flagon's hatch serves meals at any hour and lets rooms by night only
    (lane N time); Matron Edyth sells remedies and dresses wounds at any hour (she has no body hours in N's data; a
    follow-up if the PC wants her asleep at night).

### 13. A whole day behind one card: fixed (the hours on the buttons)

- `ValleyLand.minutes_of(choice)` is the one number for every land choice that spends time; the work passes it
  (`pass_time(minutes_of(...))` everywhere in `_choose`, `_sow`, `_eat_own`, `_cast`, `_dig`, `_hunt`) and
  `card_spec` puts it on the button (`with_time`: "Turn the soil (1 hour)", "Sow Wheat (4 for the seed, 30 minutes)",
  "Water the strip from the ditch (15 minutes)", "Cast a line (20 minutes)", "Work the face (45 minutes)", "Hunt the
  wood (2 hours)", "Collect 2 eggs and 0 milk (15 minutes)", "Eat a bowl of porridge from your grain (20 minutes)").
  The pen's feed and collect times were bare 15s in code; they are `pen.feed_min` / `pen.collect_min` in the data now.
- Measured in the walked valley by the buttons: rent, turn, sow one strip = 07:02 -> 08:32 (60 + 30 min). The
  review's 09:07 -> 20:49 was not the work's own clock on this tree; the likeliest other hours are the waits for breath
  (turning costs 25 stamina, "You are too winded" asks the player to rest). The button now says what the work costs.

### 15. The buyer's facts list goods not carried: fixed

`ValleyLand.card_spec` "buyer": a fact row (good, price each, glutted) only for a land good with a count in the pack;
nothing carried, no goods rows and "You carry nothing the buyer wants."

### 30. Prompts that are only a name: fixed

- Land: `land.json` places carry `prompt` {own, trade, shut}; `ValleyLand.words_for(slot, place)` picks own work once
  the place is the player's (a rod, a pick, a bow, the strip's lease, animals in the pen), else the keeper's trade while
  he is there, else a look with his hour; `interact_candidates` puts the words on the candidate and `prompt_for` shows
  them: "[E] Rent the strip from the farmer" / "[E] Work your strip", "[E] Buy hens and goats at the pen" / "[E] Tend
  your animals at the pen", "[E] Buy a rod at the mill race" / "[E] Fish the mill race", "[E] Buy a pick from the
  foreman" / "[E] Work the quarry face", "[E] Buy a bow from the warden" / "[E] Hunt the wood", "[E] Sell your produce".
- N's other places checked: family (all verbs already), water ("Board your boat", "Step ashore", "Tie up at the jetty"
  already verbs; the post was "Wade's Boats", now "Hire a boat at Wade's Boats", `data/ai/water_craft.json`),
  needs (well and river already "Drink from ..."; "The Flagon's serving hatch" -> "Order at the Flagon's serving
  hatch", "Matron Edyth, the healer" -> "Ask Matron Edyth, the healer, for a remedy", `valley_needs.gd` `L`),
  homestead (`data/progression/homestead_live.json`: "Land for sale" -> "Ask about the land for sale", "The plan
  board" -> "Choose a house at the plan board", "The building site" -> "See how the building goes", "Your counter" ->
  "Keep your counter", "Your door" -> "Go in at your door").
- The lock-up (lane X): "[E] The lock-up door" -> "[E] Call the guard at the lock-up door".

### 29. Sword and shield in hand at the oars and in the lock-up: fixed

- `LivingValley.set_hands_stowed(asker, on)` with `hands_stowed_by` (asker -> true): while anyone asks,
  `_apply_active_weapon_loadout_to_player` builds no weapon and no shield for the body or the first-person view model,
  `player_actor.weapon` is null and the rig's family is unarmed. The loadout itself is untouched; when the last asker
  lets go the loadout is applied again. Any re-sync while stowed (the gear's `sync`, an equip) keeps the hands empty.
- N's boat: `ValleyWater._seat` asks (`&"boat"`), `_release_rider` lets go (landing, the jetty, a swamping); the
  valley's own teardown does not re-arm.
- X's lock-up: `ValleyLawLife.on_valley_tick` asks (`&"lockup"`) exactly while `ValleyLaw.serving(slot)`.
- Asserted on the held-item state the rig draws from: `rig.held(&"weapon_r")`, `rig.held(&"weapon_l")`,
  `player_actor.weapon`.

## Shared-file edits (function-scoped)

- `game/scenes/valley/living_valley.gd`: new var `hands_stowed_by`, new func `set_hands_stowed`;
  `_apply_active_weapon_loadout_to_player` reads it (4 lines).
- `game/scenes/valley/valley_law_life.gd` (lane X): `interact_prompt` "cell" words; `on_valley_tick` one call to
  `set_hands_stowed(&"lockup", serving)`.
- `data/progression/homestead_live.json` (N's homestead words), `data/ai/water_craft.json` (`prompts.post`).
- `tools/ci/run_godot_headless_ci.ps1`: one row at the tail.
- Tests adapted to the keepers' hours (test code only; written reason: since item 12 a keeper trades only within his
  hours, and both tests traded at night after starting at 18:00): `test_n_land_e2e` `_open_trade` sleeps till morning
  when the keeper of a trade is gone; `test_n_weave_e2e` `_land_open_trade` waits for dawn with the wait key. No check
  was loosened.

## Tests

| Test | Base `8ad22a4b` | This branch |
| --- | --- | --- |
| `test_n_cards_e2e` (new) | 16 passed, 27 failed (every item red: name prompts, no times on till/sow/water, feed/collect without minutes, six goods listed, the buyer's card open at 20:28, the hen and pick sold at night with 15 cp spent, sword and shield at the oars and in the cell, "[E] The lock-up door") | 43 passed, 0 failed |
| `test_n_land_e2e` | (green on base) | 11 red after the fix (trades at night), 45/45 after `_open_trade` |
| `test_n_land_unit` | | 17/17 |
| `test_n_weave_e2e` | 32 passed, 16 failed (base tree, same test: the strip's card misses the key, the house never finishes, FAMILY/SHOP/SAVE follow) | 44-45 passed / 3-4 failed in two runs, 37/14 in a third: the land part is green; the house build stalls on stone/iron the forge's once-a-day shift cannot pay for (pre-existing, not cards) |
| `test_n_weave_unit` | | 34/34 |
| `test_n_water_e2e` | | 53/53 |
| `test_n_water_rules` | | 35/35 |

Planted faults (CD_PLANT, in the test on live state): the name-only prompt (`prompt_for` on a candidate without words)
fails CD01's rule; the old facts (every land good) list goods the pack lacks; a keeper with no hours leaves the night's
hen on sale. And the whole test run on the unfixed tree (above) is the red run of each check.

Lints: `input_lint --strict-raw` 0, `theme_lint check` 0/0 (baseline 12978), `datalint` 0/0/0, `l10n_lint` 0/0.

## What the PC should photograph

1. The produce buyer at Belorgard's market cross, 10:00, with one fish in the pack: the HUD "[E] Sell your produce";
   E: the card's facts show Meat & Fish only.
2. The same at 19:55 with the card open: at 20:00 the card closes, the toast "The buyer has gone home; come back after
   six.", the buyer's body gone. At 21:00 the HUD "[E] Look over the buyer's empty stand (the buyer is back at six)".
3. The goat pen gate at 21:00: "Buy a hen (15)" greyed, hint "The farmer is back at six".
4. The rented strip by day after renting: "Turn the soil (1 hour)", then "Sow Wheat (4 for the seed, 30 minutes)".
5. Wade's Boats jetty: hire, board at the jetty head: the rower at the oars with empty hands (third person, side on);
   tie up at the jetty: sword and shield back.
6. The lock-up behind the road watch's checkpoint while serving: empty hands in the cell, the prompt "[E] Call the
   guard at the lock-up door".
