# WE part 8: what a bot noticed

`game/tests/we/bot_we_weather.gd`, from New Journey (old_empire, seed 11, severity 2). It writes down only what is on the screen, what is said near
it, who is out of doors and what the waystone asks. `WE_BOT=week` (autumn, six looks a day), `month` (winter, two a day), `save` (two days and F5/F9).
Not in the CI table: it takes an environment. Its checks: WB1 the sky drawn is the one that acts, WB2 fewer people out in foul weather, WB3 the roads answer
and say why, WB4 F5 and F9 keep the weather, WB6 the season chosen is the one met.

