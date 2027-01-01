# How ten peoples live their year (WIP, 1 January)

Words and wares: `data/themes/fantasy/cultures/_seasons.json` (`peoples.<people>.<season>`). Reader: `game/scenes/valley/we/we_people_seasons.gd`.
**WIP: not proved in Godot.** See the last section.

own = a row of its own that the game reads; borrowed = it plays, with a word or thing all share; missing = nothing. The five of today are the first five.

## Before (read from the files, no row per cell was counted by a tool)
| | steppe riders | wellfolk | canopy kin | hedgefolk | forgefolk | the five of today | where |
|---|---|---|---|---|---|---|---|
| eats, by season | missing | missing | missing | missing | missing | missing | food is by people and not by season: `towns/kinds/*.json` culture, `towns/table.json` |
| wears, by season | missing | missing | missing | missing | missing | missing | `tailor.json` culture, `garb.json`: no season. Only prices turn (`weather_acts.json` season) |
| fears, by season | missing | missing | missing | missing | missing | missing | `smalltalk.season` in `dialogue/smalltalk.json` has ten lines for all, and nobody reads them |
| says of the weather | borrowed | borrowed | borrowed | borrowed | borrowed | borrowed | `realm/weather_words.json`, `smalltalk.weather`: one voice, with wheat and rooks in it |
| feasts, by season | own in 3, missing in autumn | own in 2, missing in spring; the winter one is silent | own in 3, missing in winter | own in 2, missing in summer and winter | own in 2; summer's and winter's are silent | own but hearthfolk summer, imperial autumn (missing); imperial summer, clanfolk autumn, fenfolk spring (silent) | `data/cultures/*.json` holidays, read by TownRhythm |
| the season's fair | borrowed in autumn | borrowed in spring, winter | borrowed in winter | borrowed in summer, winter | borrowed in summer, winter | borrowed in 8 of 20 | `towns/fair.json` seasons, read by TownFair |

Silent: a vigil, fast or masquerade is in the calendar, and the town says nothing of it (`towns/rhythm.json` feast.activities).

## Written now, for all ten and all four seasons
| cell | key in `_seasons.json` | who reads it |
|---|---|---|
| eats | `eats`, and `dish` | a line after the weather's answer in any talk (WeWeatherLife.talk_choice); the dish is sold that season at the cookshop, tavern and inn (TownModel.rows_of) |
| wears | `wears`, and `wear` | the same talk; the garment is sold at the tailor and the general shop |
| fears | `fears` | the same talk |
| feasts | `feasts`, and `fair` | the same talk, by the names of the people's own holidays; TownFair.season_name |
| the weather | `weather` (rain, storm, fog, snow, heat; sand for three) | the same talk, before the season's lines, while that weather stands or is coming |

Own after this: all 160 lines (10 x 4 x 4) and 50 of the sky. The fair of hearthfolk's summer keeps the name all share.

## Gaps left, worst first
1. **Nobody is seen in other clothes in winter.** `garb.json` and FigureGarb know no season, for any of the ten. PEOPLE.
2. **Seven seasons have no holiday:** hearthfolk summer, imperial autumn, steppe riders autumn, wellfolk spring, canopy kin winter, hedgefolk summer and winter. The people say so, and hold a fair. W.
3. **Vigils, fasts and masquerades change nothing in a town** (Dry Month, Hollowmass, Dike Night, the Falling Stars, Wyrm's Day, the Night of Embers, Lemuria, Census Day). They are spoken of now. W, with the town's rhythm.
4. **What stands on an inn's table has no season** (`towns/table.json`). INTERFACE and W.
5. **One table of season prices for all ten** (`weather_acts.json` season). WE with W: it touches trade between towns.
6. **Passing remarks, calls and droughts are one voice for all** (`weather_words.json` signs, calls, drought). WE.
7. `smalltalk.season` and `smalltalk.festival` are written and read by nobody (place.festival is always "none"). Whoever keeps the dialogue.
8. The prehistoric theme has no rows; its file is empty on purpose, so that it does not speak of pies. WE.

## Not proved
Nothing here is proved. `test_we_peoples_seasons` was run once on fa05b59280 and is red, 1/3: the base (afa7445b05) has conflict marks in `game/ui/road_choice_panel.gd`,
so scripts do not compile and the table is read as empty. Its one PASS is empty too. Run it again on a base with cloud-sk-after 070e4a28fa.
`test_town_fair` was cut off with no result; two of its comparisons now ask TownFair.season_name instead of the shared list. The other tests of the changed files have not run.
