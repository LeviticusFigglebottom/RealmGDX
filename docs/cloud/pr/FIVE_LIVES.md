# Five lives, by keys: who can live of what

Cloud PR, 1 January 2027. Played headless from New Journey by `game/tests/pr/pr_month.gd` on batch 14's sources, each life by a script: it does its day's work, says yes to whoever asks, sleeps at the inn. It fights badly (walks up, strikes, never parries), wears what he came in, and has never looked for better. Nobody saw a picture. Script errors: none in any.

| Life | World, seed | Days | Purse | A day, without what he bought for a home | From | Lost to |
|---|---|---|---|---|---|---|
| Worker | Old Empire 1 | 60 | 150 to 4261 | 77 | fish, game, stone, the forge | the bed (7 a night) |
| Worker | Free Cities 2 | 21 | 150 to 221 | 33 | the same | the bed (12), errands that cost (136), a home's things (613) |
| Trader | Old Empire 1 | 21 | 150 to 77 | -4 | iron and timber to the next town: two to four coppers apiece | half a day for each way |
| Fighter | Dark Age 10 | 21 | 150 to 72 | -4 | the serjeant's wage, ten a day; the forge | the bed (12), the road (128 taken from him) |
| Fighter | Old Empire 1 | 12 | 150 to 193 | 4 | the same wage; the forge | the bed (7) |

The worker's sixty days have their own page, `WORKER_60_DAYS.md`.

## What it shows
1. **Only honest work feeds a beginner.** The worker of the Old Empire earns about twenty times what a trader or a fighter does, and those two live of the forge in truth. The slice plan asks that no life beats honest work by more than about twice; here the others do not reach it at all. **For W.** The trader began with 150 coppers and could carry five or six pieces; a fighter who fights well was not tried.
2. **The serjeant promises a bed, and there is none.** "A bed, a wage and a place in the line", says he (`data/themes/fantasy/realm/service_words.json`, `body`). No code gives one: the soldier pays twelve coppers at the inn out of a wage of ten. Either the realm pays his bed at the inn of its own towns (the price runs through `ValleySurfaces.room_rate` and its `room_terms`), or he should not say it. **For W or X**, whose the price of the bed is.
3. **A fight alone at night is lost.** In the Dark Age nine of 26 were, each against several; each leaves a wound that lowers his best health until the healer sees to it, and he never went. That is meant so; whether he is told plainly enough to go to the healer, nobody has asked.
4. **In all five the seven great lines follow one on the other** (day 3 to day 21, or to 32). MQ has cured it since (`cloud-mq-large`, a week's rest after each).

Not played: a worker in the Dark Age, a trader outside the Old Empire, any life with a horse, a house let, or a second pair of hands.
