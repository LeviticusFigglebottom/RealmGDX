# WE part ROADS: mud, snow, passes, seasons, ice

Branch `claude/cloud-we-roads`. One source: `WeatherActs`. **`chronicle/` changed: the PC must rebuild the Chronicle DLL.**
Without the rebuild the game runs as before (every call asks `has_method` first): passes never shut, caravans keep the dice.

## What a player meets
- **Under foot (the walked valley, any open ground).** After a day or two of rain the unpaved ground holds him: 12 % slower at
  the worst, 25 % in deep snow; his horse 22 % / 20 %, the carts on the road 45 % / 50 %. On laid stone and planks a fifth of
  that, under a roof none. Foes he fights stand in the same mud. The first time (and again after some days) one line says why.
  Steps sound in the mud and in snow; hoofs raise no dust from a wet road.
- **A trip (waystone card, the map's page, the ledger's atlas).** The hours are the weather's, and the line says it: "The roads
  are deep in mud: 1.5 hours, where 1.0 would do in dry weather." Trips between towns need the wide country (`REALM_REGION=1`); as shipped
  the wardens still turn him back, so there he meets passes only through the caravans, the news and the prices.
- **Passes.** Where the straight way crosses a mountain, or 256 m and more of high moor on end, snow makes it hard (slower,
  a little more danger) and then shuts it. A shut way goes round by a low town if one lies near enough and says so; else the
  card shows it greyed with the reason and offers a guide: a price, half the pace, and one crossing in seven is lost (six
  hours more, and he comes in chilled). All of it stands on the card before he pays.
- **Caravans, news, prices.** The game tells the Chronicle what really lies on the roads round him. No caravan there sets out over a shut
  pass; one on the road waits; mud, snow and storms delay them by their own weight. The news says "mud on the road", "snow
  on the pass". Far from any player the season's dice stay, since nobody sees that sky. Prices are moved by nothing but the
  goods that do not arrive.
- **Hosts.** Slower by the same ground; a siege in it makes less headway, and in snow the besieger loses more men.
- **Seasons in the hand.** Firewood, meat, cloth and warm clothes are dear in winter, apples very dear in winter and
  spring, grain cheap after harvest; the same at buying and selling, at home and at every other settlement's stalls (each has a market of its own, which had no season at first: the waystone told 45 and the stall paid 47). The turn of a season is told. The warmth shown on each garment now
  counts: clothes keep off the cold. Feasts keep the calendar's season (a journey begun in winter had spring's) and are told on
  the morning; the seat at the table was there already.
- **Ice on the millpond.** Weeks of frost make a floor he can walk on; it groans while it is young. Thin ice is there to be seen, cracks
  for two and a half seconds with a warning, and goes: cold water, never death by itself; the hole stays open three hours. A
  horse still has water before her, and a boat is frozen fast. The mill race and the river never freeze.

- **The season he chose.** "Season you begin in" was reckoned on the calendar's first day and the clock then moved to the opening day: a chosen
  winter opened at 28 degrees. All four seasons missed. Now it holds for the day he begins on (`test_we_start_season` 11/11, planted). Older journeys keep theirs.

## The Chronicle change
`OP_ROAD_WEATHER`, `RWTH` chunk (its reader keeps the command's own bounds: a crafted save is refused, planted), `CaravanHazard` 5-8 (docs/SIM_CONTRACT.md 20.13). On the final change `tools/ci/chronicle_ci.sh` ran whole:
**goldens 6/6 OK, long goldens 18/18 OK** (100 years, seeds 1-3), threads, save and replay, all standalone tests: ALL PORTABLE GATES
PASS. (A later rename of one field, `haul_loss`, is spelling only.) Before that every golden was broken by the lane's new knob
row, which was not `staged`; core has the fix.

## No hoard
The best a store brings over a year is measured in `test_we_roads_unit` (H): every good, cheapest season to dearest, ten measures a day up to 40,
stores without end and nothing spoiling (kinder than the game). Market goods pay 75 % of the board (90 % with the best trade perks), each
unit moves the price, and the market's purse gets 160 a day. Best found: nothing at 75 %, 0.5 coppers a day at 90 % (honest mixed work: 166). Things on the keeper's stall have no glut, so there
his buying price stops short: a thing laid by never sells for more than 0.90 of what it cost at its cheapest (apples would
have paid 1.72 times at the asking price's season, never 3.75: he asks 1.2 and pays 0.55). Winter firewood came down from 1.25 to 1.2.

## Neighbour suites to run where the parts are joined (queued here, not run by this part unless named under Tests)
`scenes/valley/tests/test_valley_mounts.gd`, `mounts/tests/test_horse_ride.gd`, `mounts/tests/test_horse_river.gd`,
`tests/w_travel/test_w_travel_live.gd`, `tests/w_travel/test_arrival_truth.gd`, `tests/w_travel/test_w_fix_luxury_live.gd`,
`scenes/valley/tests/test_ws7_economy.gd`, `scenes/valley/tests/test_ws5c_one_purse.gd`,
`items/tests/test_items_valley_live.gd`, `items/tests/test_item_loop.gd`, `world/townlife/tests/test_town_sizes.gd`,
`scenes/valley/n/tests/test_n_land_unit.gd`, `test_n_land_e2e.gd`, `test_n_needs_unit.gd`, `test_n_needs_e2e.gd`, `test_n_water_e2e.gd` (same folder).

## What the PC must look at (nothing here was drawn: headless only)
- The millpond from the jetty and the bank, winter, noon and dusk, after a week of snow: the ice's colour and shine, its edge
  against the running river (a circle of 17 m round (-80, 28)), and how it looks thin. When it breaks the whole sheet goes
  from under him and stays drawn while the hole is open: no hole is modelled.
- Its creak is the glass and wood cues pitched down; no ice sound of its own exists.
- Snow and mud under foot: no tracks are left, only the sound and the pace.
- The waystone card with a shut pass and a guide (seed 15, old_empire, `REALM_REGION=1`, winter): four lines of hint may be long.

## Shared files touched
`living_valley.gd` (two nodes made, the step's surface, the map's rows, `insulation`), `valley_session.gd` (`plan_settlement_travel` got `by`, `_road_km`),
`valley_road_travel.gd`, `valley_economy_news.gd`, `valley_mounts.gd`, `n/valley_land.gd`, `n/valley_water.gd`, `n/valley_needs.gd`,
`rig_actor.gd` and `horse_body.gd` (`ground_pace`), `road_traffic.gd`, `roadside_traveller_view.gd`, `needs_sim.gd` (`chill`),
`item_trade.gd`, `town_rhythm.gd` (`year_shift`), `map_screen.gd`, `atlas_travel_model.gd`, `weather_acts.json` (rows `pass`, `caravan`, `ice`, `season`), `road_travel_live.json` (words).

## Numbers someone may want to change (`data/world/weather_acts.json`)
Shares of a day a caravan loses (`caravan.share` 0.5); the guide (40 + 2 a kilometre, 0.15 lost, 6 hours); the season table; warmth (0.07 a point,
at most 0.6); thin ice's 2.5 s. **Core's own snow keeps the passes of the meadow country shut 80 to 86 of 90 winter days** (six
seeds, two years each), and the pond's ice bears a man 10 to 22 days a winter: long, for trade that has no low road.
The high ground rule itself (256 m of moor on end) is in `World::over_mountain`: 5 to 27 % of the ways between towns, by seed.

## All the ice there is (24 December)
Two ices lay in the joined country: the pond's, by the weather (WE), and in a land of deep winter the slab and thin shelf laid out on the home river (look, `VoxelOverworld._ice_at`), with a line and a sound of its own, and a shelf that was
drawn and let him fall through without a word. Now one rule answers for all of it, `ValleyWeIce.kind_at`: "sound", "thin" or "".
- **It bears:** the same line once a day, glass under foot. In a land with a slab of its own the weather lays no second floor on the pond.
- **It is thin** (the shelf at home; the shore ice drawn on the country's slack water): a small floor goes with him, it cracks and says so for `ice.warn_s`, and goes: cold water, a hole of 2.6 m that closes after `ice.hole_min` minutes.
  At the rim, over less than half a metre of water, it goes as well, but he only wets his boots and is told so.
  A swimmer breaks through it from below: nobody is shut in under it. Not saved: after a load the hole is closed, as the pond's is.
- A horse is carried by none of it. Others walk on none of it but the slab.
`tests/we/test_we_ice_lands.gd` (a frozen world, W). Not proved: any frame. The drawn ice of the lands does not follow the weather until look reads its numbers (`land_snow.md`).
