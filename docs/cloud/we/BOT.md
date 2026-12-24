# WE part 8: what a bot noticed

`game/tests/we/bot_we_weather.gd`, from New Journey (old_empire, seed 11, severity 2). It writes down only what is on the screen, what is said near
it, who is out of doors and what the waystone asks. `WE_BOT=week` (autumn, six looks a day), `month` (winter, two a day), `save` (two days and F5/F9).
Not in the CI table: it takes an environment. Its checks: WB1 the sky drawn is the one that acts, WB2 fewer people out in foul weather, WB3 the roads answer
and say why, WB4 F5 and F9 keep the weather, WB6 the season chosen is the one met,
WB5 no orphans.

Run on `54d0e1d70` and later (Linux, headless): week 7/7, month 7/7, save 7/7 checks. Planted (`WE_BOT_PLANT=off`, the knob at 0): WB2 and WB3 fail, as they must.

## The stormy week (autumn)
- Day 2, morning, rain: thirteen in the streets where fifteen stand on a clear one. "Belorgard keeps Harvest Home today."
- Day 6, dawn, storm, 3 degrees: six out where ten are; at nine seven where fifteen are. By noon it is fog and all sixteen are back.
- Roads after the rain: Wilimere 7.5 hours where 7.0 would do, Uloholt 10.5 for 9.5, "The roads are deep in mud".
- At the same hours 14.0 people out in foul weather, 17.0 in fair.

## The winter month
- Snow on day 2 (3 degrees below). Day 4: "The timber caravan returning to Zanigard is held up near Zanigard by snow on the road: 1 day late."
  Day 6 it comes, "late by 1 day because of snow on the road"; timber "still climbs, 29 coppers (it was 28 coppers)". Day 7 the same for Belorgard's stone.
- Uloholt between 12.5 and 16.5 hours away, Wilimere 9.5 to 12.5, by what lies on the road that day.
- 12.9 people out in foul weather, 15.5 in fair.

## What he found wrong (all mended)
- He chose winter and it was 28 degrees: the starting season was never kept, for any of the four, in `claude/one` too.
- He rose into a storm that had blown for hours and the town was still standing in it, and walked in before his eyes.
- "Rain, 1.9 below zero."

## What he did not notice
- No remark on the weather reached him: he looks half a second after each leap of the clock, and people speak in passing. `test_we_sight_journey` J4 hears it.
- No pass was shut on this seed's three roads; `test_we_roads_e2e` has one.
- Prices in winter he saw only through the caravans' news.

# A stormy week in the open country

`game/tests/we/bot_we_country.gd` (old_empire, seed 15, severity 2, autumn; `WE_BOT_SEASON` for another). Each morning he is set down in another land (that way is not walked), then goes by
his own W in the morning, at noon and at dusk, and reads the screen. Not in the CI table: about ten minutes. Its checks KB1 to KB7 stand in its head; `WE_BOT_PLANT=mute` takes the words off
the screen, and KB3 must fail.

## What he noticed
- Six lands, five kinds of weather: pine upland, mixed forest, deepwood, birch hills, meadow, heather moor.
- "White fog lies over the heather moor ahead." "The birds have gone to ground, and the cloud piles up. Thunder by evening." And by dusk it stormed.
- "The ground is deep in mud. It holds your boots: you go slower until you find made road."
- The birch hills were dry while the deepwood beside them lay under water: each land had its own days.

## What he found wrong (mended)
- Set down in the birch hills he read "It is raining here", though fog had been seen over them the evening before, and forty minutes later there was fog: the last land's front had come with
  him through the air. Who is set down far off now meets the land's own weather at once (`RegionWeatherCarry.set_down`); who walks over a border still brings his front.
