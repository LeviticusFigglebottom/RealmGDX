# Lane N repair: time and sleep (QA audit 1 item 8)

Branch `claude/cloud-n-fix-time`, based on `claude/cloud-z-all` `7e1c3003`. Test: `test_n_time_e2e`
(`game/scenes/valley/n/tests/test_n_time_e2e.gd`), played by keys from New Journey as QA's drivers play.

## What the players met (QA, `docs/cloud/qa/play/PLAY_1.md`)

| QA saw | Cause | Now |
| --- | --- | --- |
| No wait in the walked valley (`rest_wait` handled only in `inn_evening.gd`) | the valley had no handler | `ValleyRest` (`game/scenes/valley/n/valley_rest.gd`) takes `rest_wait` (N): a card "Pass the time" with an hour, then the next of midday, dusk and first light (each at most 12 h). Refused in a fight and below ground. Waiting rests nobody: needs keep draining. The controls help lists it in the valley |
| "[E] Rest at the Tavern" slept without asking, 2 of 4 sleeps by day, and a room at 07:00 after a full night | `legacy_key_action` &"rest" called `action_rest_tavern` at once, any hour | E there opens the Flagon's card. By night (18:00 to 06:00) it offers the room at the inn's rate until 07:00; by day it lets no room and offers to sit an hour or until dusk. Nothing happens before a click. A sleep ends at 07:00, so a night holds one sleep |
| A sleep at 23:54 woke at 07:00 two days later (+1866 min) | `ValleyOrientation.sleep_until_morning` added the sky's minute to the Chronicle's day start; the Chronicle steps in whole hours and may already stand in the next day while the sky reads 23:54 | the sleep counts from the minute the player sees (`ValleyOrientation.visible_minute`: the Chronicle's tick set to the sky's minute, the nearer way round, the same reading QA's driver uses) |
| Downed: "Hours have passed" and the clock moved 4 minutes | `ValleyDefeat.apply` moved the Chronicle by the hours but not the sky | the valley passes the hours through `ValleyOrientation.pass_minutes` (sky and Chronicle together) |
| (round 2) F9 does not restore the sky clock | the rig kept the hour of the moment F9 was pressed; the loaded Chronicle tick moved it on modulo a day | `action_quick_load` calls `ValleyOrientation.sky_to_chronicle`: the sky shows the loaded minute, nothing owed on the clock |
| (round 2) three paid nights left the fighter at hp 31 | `ValleySurfaces._complete_sleep` mended the purse's record of hp, not the body's vitals | `ValleyOrientation.after_rest` (every bed: the Flagon, a house, the homestead) mends the body's hp and stamina |

One way to pass time on purpose: `ValleyOrientation.pass_minutes(valley, minutes)` (sleep, waiting, a defeat's hours,
the land's work via `ValleyLand.pass_time`). One rule for beds: `ValleyOrientation.may_sleep` (18:00 to 06:00), asked
by the Flagon's card, lane N's homestead bed and camp on the plot (`ValleyHomestead.sleep_at_home`, card choices
disabled by day with a hint), the Flagon's serving hatch's "room" (lane N needs, disabled by day) and lane X's house bed
(`ValleyHomesLife.rest`; `test_life_property` PR13 now waits for dusk with the wait key before each night). Lane X's
faction hall bunk (`ValleyFactionHall.sleep_until`) still has its own sleep and no night rule: left to lane X. The party's camp already had its own
night window (`ValleyCompanionLife.camp_check`). `LivingValley.action_rest_tavern` stays the act after the question
(tests and tools that call it by code are unchanged).

## Shared files edited (function-scoped)

- `game/scenes/valley/valley_orientation.gd`: `sleep_until_morning` rewritten; `after_rest` mends the body; new
  `may_sleep`, `visible_minute`, `pass_minutes`, `sky_to_chronicle`, constants `SLEEP_FROM_HOUR`, `SLEEP_UNTIL_HOUR`.
- `game/scenes/valley/living_valley.gd`: the interact fallback's `&"rest"` branch asks (`ValleyRest.ask_inn`);
  `_wake_from_defeat` passes the valley to `ValleyDefeat.apply`; `action_quick_load` calls `sky_to_chronicle`.
- Tests adjusted for the question and the night rule (test code only; each pressed E at the Flagon or camped on the
  plot at any hour and expected a night): `test_orientation_live` OQ04 clicks the Flagon card's "sleep";
  `test_n_home_e2e`, `test_n_weave_e2e` and `test_life_property` PR13 wait for dusk with the wait key before a bed;
  W's `test_w_court_live`, `test_w_lord_live`, `test_w_travel_live` `_rest_at_inn` answer the Flagon's card (by day
  "until dusk", then "sleep").
- `game/scenes/valley/valley_defeat.gd` `apply`: a valley as `clock` passes the hours through `pass_minutes`
  (a clock object still works as before).
- `game/scenes/valley/valley_economy_binding.gd` `after_world_ready`: one line builds `ValleyRest`.
- `game/scenes/valley/valley_homes_life.gd` `rest` (lane X): the night check, word `not_night` in
  `data/progression/valley_homes.json`.
- `game/ui/hud/controls_help.gd` `entries_for` (PC lane, one row): "Wait, pass the time" in the valley.
- Lane N: `valley_land.gd` `pass_time` (now calls `pass_minutes`), `valley_homestead.gd` (`_night`, `sleep_at_home`,
  card choices), words in `data/ai/valley_weave.json` `rest` and `data/progression/homestead_live.json`.

No save change (the clock and the purse save themselves). No `chronicle/` change.

## What the PC should look at

- Flagon forecourt, 10:00: E on "Rest at the Tavern": the card says the rooms are let from dusk, two "sit" choices.
- Same place, 20:00: the card offers the room until 07:00 at the rate; click it: wake at 07:00, the sky at dawn.
- Anywhere on the green, N: the "Pass the time" card; "Wait until dusk": the sky turns to evening at once (no lag
  of the residents behind the sky is expected beyond ValleyClock's ~0.5 s, AI lane).
- The controls help (F1) in the valley: the new row fits the panel at 1280x720.

## Test results

`test_n_time_e2e` 13/13 on this branch. On `cloud-z-all` `7e1c3003` (the test copied in, no fix) 11 of 13 fail by
the player's steps: TM01 no card on N; TM03 E at 07:00 slept +764 min and took 12 copper; TM08 a sleep at 23:40 after
the Chronicle moved alone woke +1880 min (07:00 two days on, QA's +1866); TM09 the defeat's 2 h moved the sky 2 min;
TM12 hp 25 -> 25 after a paid night; TM11 fails there for want of a wait. TM_PLANT: the old arithmetic on TM08's
state lands a day late, so TM08 catches it.
