# Lane N: a second plot, above Halungard

Order: INBOX_N 2026-12-23 00:00 ET, (1)c. Branch `claude/cloud-n-second-plot`, on `claude/cloud-n-living`. Linux headless; NOT GPU-verified.

## Why Halungard

On the default tree the wide country is off, and `ValleyRoadTravel.roads_shut` keeps every other town of the roster shut: the
waystone, the map and the ferry say so. The one other village a player can stand in is Halungard: F7, the signpost's button, two
hours by the valley road, its own scene (`HamletDemo`). So the land is there, on foot, in that scene.

**One place, one name.** The carts, the news and the prices know the roster's upland town by the Chronicle's name, which differs in
every world. With the country off that town is now called Halungard everywhere a player reads (`ValleyMap.UPLAND_NAME`,
`ChronicleFormat.upland_town`); `recorded_name` keeps the Chronicle's. The scene is still stamped as it was, from its own Chronicle
settlement. What happens to "Halungard" (siege, dearth, lord, prices) is read from the roster's upland town.

## What a player meets

**A traveller.** Once a hand has worked his strip for five days and is not waiting for his wage, a traveller brings word: there is a
stand of pines to be had above Halungard. Who goes up earlier finds the place and is told what is missing: no strip, no hand on it,
a hand taken on yesterday, a hand unpaid.

**The pines (240).** A short walk from the road in, a block and a stack. The reeve, by name, sells. Then three of the village come up:
residents of the scene, members of Chronicle households, with the names and traits their own talk has. One is taken on.

**The work.** The hand fells timber, which no work round Belorgard gives. The wood grows 1.4 measures a day; that and not the axe
bounds a month. By day the hand stands at the stack; E on them opens their page: wage, praise, a sharp word, count the stack, the
bonesetter. These are the hired hands' own rules (`ValleyHands.live_day`, `treat`, `treat_rows`).

**Where it goes**, his one standing order, given up there or by word at the loader's stand:

| | |
| --- | --- |
| stacked | he shoulders eight measures a visit; a stack over eight measures draws thieves |
| sent down | Tessa Merrow's cart goes by Halungard every other run and brings up to ten; men on the road take their third |
| sold up there | at Halungard's board and glut, out of the village's small purse; the hand keeps a tenth and takes the wage out of the till |

The buyer at the market cross now takes timber. He can sell what he carries up, too.

**Word comes a day late**, by a traveller, and not at all through a siege. The loader tells the last of it.

**What can go wrong.** A host about the place takes half the stack and the till and may hurt the hand; a timid one shuts the door. A new
lord takes a fifth, and nothing leaves until the deed is sealed again (30). In a dearth the hand's house wants four measures of grain
within twelve days, and does not forget either way. Unpaid, the hand is gone by the sixteenth day. With no hand and no visit the
reeve warns after thirty days and lets the pines go after forty-five. He never owes anything: the price and the stack are all he can lose.

**They come to know him.** A stranger, a face, a friend, one of theirs: by visits, by wishes granted (somebody, by name, wants
timber for a roof or grain for a christening), by bread in a dearth. Where he is a friend, neighbours hide half of what raiders
or thieves would have found.

## Bounds, proof

Bounded by the wood (1.4 measures a day, 30 at most), the stack (24), what a man shoulders (8), the cart's room (10), the village's
purse and the glut of both markets.

| Everything running, copper a day | |
| --- | --- |
| twice an honest day, the bound | 332 |
| lived, days 21 to 30 (`test_n_month_e2e` MO10: own work, stall, two hands, cart, pines; wages off; four hours a visit) | 201 |
| lived, days 36 to 45 (`N_DAYS=45`) | 228 |
| simulated, the best of nine runs of 60 days, added to his own day and stall of 171 (`test_n_upland_unit` BOUND) | 278 |
| the pines alone, their wage paid, mean of three worlds: stacked / sent / sold there | 33 / 27 / 29 |

At first the unit's sum counted the stall twice (his own day of 166 and the stall's 90, while the lived ten days of both together are
171) and read 363. It is corrected with that reason in the test, and MO10 was added to measure the same thing as lived. In the
45-day run MO04 (last ten days against the first ten, at most 1.5) is red at 1.6; the CI runs 30 days, where it holds (1.41).

| Test | What |
| --- | --- |
| `test_n_upland_unit` | rules, card, a day, the road there and home, the save, the Chronicle's own siege, dearth and new lord, the bound; five kinds of planted faults |
| `test_n_upland_e2e` | New Journey: F7, W to the pines, E, refused; told; bought, a hand taken on; F5/F9; word; a second visit; timber sold; Tessa's cart; Continue |
| `N_UPLAND_PLANT=lost` | what was done in Halungard is lost on the road home: UP03 red |
| `test_n_month_e2e` | the month with the pines as well (`N_PINES=0`: without). The road and the card's rules only; the scene is not built there |

The hero's purse is filled by code in the walked test. His being in the pines' way in Halungard is not: he walks there by W.

## Shared files touched

- `launcher.gd` `_carry_vault_road`: his land goes with him to Halungard and comes back (three small places).
- `hamlet_demo.gd`: the place is mounted, its candidates, prompt and use; `upland_out`; a keep-out zone round it.
- `vault_journey.gd` `come_home`: one line. `valley_map.gd`, `chronicle_format.gd`: the name.
- Lane N's own: `valley_hands.gd` (how a hand is treated is static now, one rule for both; no change in behaviour), `valley_land.gd`,
  `valley_land_save.gd`, `valley_share.gd`, `valley_share_save.gd`, and words in `cart_share.json`.
- `docs/SAVES.md`, `registries.json`, the CI list, the mod fixture.

## For the PC to photograph

1. Belorgard at 08:00, a hand on the strip for five days: F7, Halungard. From the road in, the block and the stack 9 to 30 m off:
   do they stand clear of houses and lanes?
2. The card before anything is carried, the sale, and the three who come up (three paragraphs: does it fit at 16:9 and 21:9?).
3. Some days later between 07:00 and 18:00: the hand at the stack, face to him, the logs piled by count.
4. The loader's stand with "Ask after your pines at Halungard".

## Not done

- The pines themselves are not drawn: the place is the foot of them, "up to the scree". The hand has no axe in hand.
- Halungard keeps no save: leave the game there and he goes on from his last save in the valley, the purchase undone.
- The market stall and the fair in Halungard still have a toy purse of their own; the pines' card uses his real one.
- A siege or a dearth is told and felt on the pines; Halungard's streets do not show it.
- With the wide country on, the same land stands in the same scene, while the roster's upland town keeps its Chronicle name.
