# The first hour of the seven existing lives, by keys alone (WIP, stopped by the lead's order, 1 January)

`game/tests/life/test_seven_lives_by_keys.gd -- life=noble|ruler|merchant|craft|guard|priest|beggar [seed=N] [plant=leap|mark]`, hands in `game/tests/life/keys_walker.gd`, one thin file a life in the runner's list.
Played on `claude/cloud-sk-after` 662c16fbd1, Old Empire, seed 3, headless, `--fixed-fps 60`. From the title by the pointer; then keys, mouse motion for the camera, rows by their numbers. Nothing sets him anywhere, the clock is left alone.

| Life | 1 title to life | 2 wakes, told who he is | 3 called, one matter | 4 yes | 5 line and mark | 6 gets there | 7 does it | 8 comes back, a word of it |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Noble | ok | ok, own house | ok, 3 s / 4 s, Hilde | ok | ok | ok, 16 s, 72 m | ok, The Ledger done at 50 s | **RED** |
| Ruler | ok | ok, own house | ok, 3 / 4 s, Gisla | ok | ok | ok, 13 s, 59 m | ok, three people; then the line says "tomorrow" (74 s) | **RED** |
| Merchant | ok | ok, his shop | ok, 3 / 4 s, Delia | ok | **RED**, no mark for 127 s | ok, 6 s, 27 m | ok, iron bought and handed in, 167 s | **RED** |
| Craftsman | ok | ok, his shop | ok, 3 / 4 s, Delia | ok | **RED**, no mark for 125 s | ok, 6 s, 29 m | ok, the same, 178 s | **RED** |
| Guard | ok | ok, the yard | ok, 3 / 4 s, Delia | ok | ok | ok, 7 s, 32 m | ok, west round done and paid, 104 to 145 s | **RED** |
| Priest | ok | ok, the shrine | ok, 3 / 4 s, Delia | ok | ok | ok, 28 s, 132 m | ok, The Ledger done at 64 s | **RED** |
| Beggar | ok | ok, the granary | ok, 3 / 4 s, Delia | ok | ok | ok, 7 s, 29 m | ok, three people; then "tomorrow" (67 s) | **RED** |

"3 / 4 s": called at 3.3 s, told at 4.5 s after waking, without a step. He answers at once and runs; no time for reading is in it. No SCRIPT ERROR in any of them. In step 5 the line is held against the mark only where it names somebody of the town (the guard); for the others the key at the mark named the one the line named.
The guard's, the merchant's, the craftsman's, the ruler's and the priest's rows are from a somewhat older state of the walker than what is committed (see "Half done").

## Faults of the game
1. **Nobody who sent him says a word when he comes back, in all seven** (lane X). His matter is done, and she says what she said at dawn ("There's bread for 16 days"). Her first words may even say nobody has taken it up. `game/scenes/valley/x/valley_own_life.gd:397` (`_came_of_it` gives "" as soon as he has said yes) and `data/quests/talks/own_life_again.json` (only `{said_1}`). Still so in `cloud-x-morning` 8ecc35ef5b, by reading. Any life, seed 3.
2. **"Buy 2 bars of iron at a market stall, by day": no mark, and no hour** (QUESTS for line and mark, MQ for the words). He wakes at six, it is light, the stalls stand there, the key says "Look over the stall", and nothing says that they are kept from about eight; the mark came at 7.8 h. `game/quests/quest_goal.gd:225` gives no mark and counts on the line to say when; `data/themes/fantasy/quests/town_work.json:7` says "by day". Merchant or craft, seed 3.
3. **The ruler's counsellor is in two places** (MQ with X). Gisla of Belordor wakes him, and the story she sends him into names her as the officer waiting on the east highroad. `game/world/stories/story_engine.gd:726` (`cast_line` knows nothing of the caller), role `officer` in `data/stories/lines/petition.json`. Ruler, seed 3.
4. **The ruler is told "An answer has come from the capital"**: he is the realm that answered (X, `data/themes/fantasy/lives/own_life.json`, `lives.ruler.fits.story`; or MQ, petition's `requires`). Ruler, seed 3.
5. **His treasury is 11,358 on New Journey's card and 29 on his first morning** (U, `game/core/crown_picker.gd:120`, against `game/world/ownlife/own_life_facts.gd`, "treasury"). Read in the Chronicle too: 28.8. Where it went is not traced. Ruler, seed 3.
6. Small: "A caravan of Belorgard bound for Belorgard is held up near Belorgard" (U, the told trouble; ruler). An artisan with a smith's apron is given a bakery (X, `own_life.json` `lives.craft.shop`). Two goodbyes in one list (X; gone in `cloud-x-morning` by its title). The people he may choose first are old: guard 69, noble 79, craftsman 84, and his waker 79.

## Where the walker stuck
Only between the jetty and the mill (guard, west round): at (-91.9, 1.8, 15.6), (-90.0, -2.7, 53.2), (-55.0, 0.4, 27.0), each time with nothing solid before him; the pond lies between. That is the walker, not shown to be the game: once he swam and drowned there, since then he keeps dry-shod and arrives by detours. No other life stuck. No page opened by itself on any way.

## Planted
- `plant=leap` (set four metres on, once): SL9 red, "4.0 m at 16 s". In every run the watch is also fed a step and a leap (SL9a).
- `plant=mark` (mark read 25 m aside): SL5 red, "the line names Torwald Reed, 25 m from the mark".

## Half done, and the very next step
- The last change was played by the noble and the beggar (both 10 of 11, step 8 red), **never on the guard's way, for which it was made**: the walker keeps to the whole way round he has seen, looks twice as far, and presses nothing while more than 6 m from the mark (the guard had hired a boat at the jetty). Next step: `life=guard`, seed 3; he should go from jetty to mill without a STUCK line.
- Then one run each of ruler, merchant, craft and priest on the committed state, and seed 11 for guard, noble, craft, beggar (queued, none ran).
- Never run: the seven thin files themselves, the runner's list, the tools' checks (test_list_guard, lints), any seed but 3, any world but Old Empire, the refusal, F5 and F9.

## What the run does not see
No window, no picture, no sound. He knows what is solid round him without turning his head, and where his caller and the stalls stand. He picks the first fitting row, one way through each talk. The story lines end the hour at "tomorrow"; what comes the day after was not played.
