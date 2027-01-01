# The suites that asked for the old Flagon, one by one (lane T, 1 January)
A new journey has the Flagon as the town's own open hall; journeys begun before 29 December keep the room behind a door. The owner sees the hall. Branch `claude/cloud-t-newhall`, on `cloud-sk-after` 662c16fbd1. Tests only; no game file changes but two comments.

| Suite | Now | What the hall version asks |
|---|---|---|
| `test_first_evening_keys` | **plays the hall** | New Journey, W in by the door, Marta by the number keys, F5 and F9, the evening, two guests, a killing by the mouse, out on his own feet, F9, in again |
| `test_first_evening_old_room` (new name) | the old room | what the suite above asked until today; `test_n_hall_keys` stands on it |
| `test_first_ten_minutes_hall` (new) | **plays the hall** | half a minute of other people's words, no template word on any page, one purse on six places, before and after F9 |
| `test_town_life_journey` | **plays the hall** | the bed and the house's page by the bar's card; six rows were red because the old spot is the dice table now |
| `test_w_trading_days_live` TD1 | **plays the hall** | supper and bed at the bar's end; W's own cure of the same hour stands, mine is dropped |
| `test_z_audit2` ZA3 to ZA5 | **plays the hall** | the open door asks for no key; the goal says to go in; W takes him in |
| `test_z_one_on_the_way` OW6 | **plays the hall** | the door has no verb; the bed at the bar appears by the old rule |
| `test_flagon_night_counts` | both | FN1 to FN5 the old door, FN6 and FN7 the hall (as before) |
| `test_flagon_door`, `test_door_parking` | the old room | the change of scene at the door, which the hall does not have |
| `test_first_ten_minutes`, `test_inn_purse`, `test_no_template_words` TW2, TW3 | the old room | the hall: `test_first_ten_minutes_hall` |

**How a test uses the bar:** `TownDrive.bar_card()`, `bar_row("sleep" / "wait_dusk" / "house")`, `open_house(b)` for any business.

**Two reds on the way that were not the hall's:** ZC2 waited for 21:00, and since the light follows the season the harvest sky is not dark then (GT6 found it); OW3 wanted a great story on the way, and by QUESTS' rule none stands there on the first evening: the barrel is what waits behind the hound now.

**Not seen by any of it:** without a window nobody is drawn, so the talk has no picture. The row "one place for the lens" measures nothing there, and is left out with a note instead of passing. `test_talk_stays` ST5 reads the same value and passes without a window for the same reason: PEOPLE's.
