# Why nothing happens in sixty days (30 December)
**Is it reckoned by the year, in a lump? For the named people: no.** Each of them has a week of the year and an hour of the week of their own (`sys_people.cpp` `run_notable_chunk`, `yearly_life`); death, marriage and birth are drawn there. Their 503 deaths in five years, over six worlds, fall on 34 to 141 different days of the year. Nor are they lost before anybody tells: my count took every event, however light, but the secret ones.
**For everybody else: yes, and worse.** The townsfolk are born, die and move out once a year, all on the first day of one month (`intent_demography`, month = the town's hash of 12), as numbers, **with no event at all**. In a year his town's number changed on 0 to 4 days: Galormar by 89 on day 60, Halarmar by 14 on day 74, Elorthas never.

**What is truly missing, five years, a player joined, first seed of each world** (`game/tests/pr/pr_year_probe.gd`):
| World | named people | in his town | weddings | successions | deaths, in his town |
|---|---|---|---|---|---|
| Wide Country | 722 | 29 | 2 | 1 | 13 |
| Old Empire | 277 | 11 | 0 | 0 | 4 |
| Provinces | 412 | 22 | 2 | 2 | 5 |
| Free Cities | 150 | 22 | 0 | 0 | 7 |
| Frontier | 198 | 10 | 1 | 1 | 0 |
| Dark Age | 154 | 7 | 1 | 0 | 3 |

1. **Weddings: six in five years among 1,913 people.** They look for a match only among those they already have a tie with (rulers and heirs also in other houses), who must be named, free, of the other sex, no kin, within fifteen years, and liked. That rule leaves nearly nobody.
2. **Elections: none, ever.** The event has a name (`EK_ELECTION`) and no line of code makes one.
3. **Successions: four in five years.** A ruler dies when he dies. I would not touch that.
(My count of 13:20 had no player joined, so wars were decided monthly there; with one joined there are a few more, none in his own town.)

**What I propose. Everything only while a player is joined, as `live_politics` already does, so a century without him, and with it the goldens, stays bit for bit:**
1. *The townsfolk's year, day by day, in his town alone:* each household on its own day of 360 instead of all on one, with the same chances; a birth, a death, a child who moves out into a house of its own become light events with names. The other towns keep their day. The year's sum stays as it was, only the days differ. This is the largest gain: his town gets a cradle, a burial or a new hearth every few days.
2. *Weddings:* a child who moves out does so with somebody. And the named of his realm may also look among those who live in their own town. Aim: one wedding a month in his town, one a season between houses. This does change who is wed to whom in a played world; not in an unplayed one.
3. *Elections:* where a council or a free city rules, the seat is chosen once a year on the town's day, mostly the same head again; the event is made, and who stood against him has a name.
**Cost:** a new pass of one town's households a day (thousands divided by 360); a save keeps no new field, since the day comes from the household's own hash. **To prove it:** all goldens equal without a player; with one, five years of his town by the old way and the new within 5 in 100 for births and deaths; the save's round trip; PLANTED: the pass for every town, or without a player, and the goldens fall.
**Not known yet:** how many births and deaths that makes in his town; I would count it first. And one trap: whoever joins in the middle of a year must not have the same household reckoned twice, or not at all, in it.
**Your word wanted:** (1), (2), (3), or (1) alone first? I would do (1) alone, then look at the count again. Whose is it: mine, or the Chronicle's lane?

## The count

```
YEARS daggerfall_classic: joined true; 722 named people in the world, 29 in his town of 5163
  the town's number changed on 2 days of 360; the largest: [[74, 14], [277, -1]]
  Married                2 in 5 years, on 2 different days of the year; 0 in his town; 0 in the first sixty days
  MarriagePact           1 in 5 years, on 1 different days of the year; 0 in his town; 0 in the first sixty days
  Birth                  4 in 5 years, on 3 different days of the year; 0 in his town; 0 in the first sixty days
  Death                196 in 5 years, on 141 different days of the year; 13 in his town; 5 in the first sixty days
  Succession             1 in 5 years, on 1 different days of the year; 0 in his town; 0 in the first sixty days
  SuccessionCrisis       0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Election               0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Inheritance            0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  WarDeclared           18 in 5 years, on 10 different days of the year; 0 in his town; 1 in the first sixty days
  Peace                 15 in 5 years, on 9 different days of the year; 1 in his town; 1 in the first sixty days
  Battle                78 in 5 years, on 15 different days of the year; 0 in his town; 3 in the first sixty days
  SiegeLaid             37 in 5 years, on 19 different days of the year; 0 in his town; 2 in the first sixty days
  PlotRevealed           3 in 5 years, on 3 different days of the year; 0 in his town; 0 in the first sixty days
  Annexed                0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
YEARS old_empire: joined true; 277 named people in the world, 11 in his town of 4619
  the town's number changed on 3 days of 360; the largest: [[44, -4], [150, -1], [247, -1]]
  Married                0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  MarriagePact           0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Birth                  0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Death                 79 in 5 years, on 73 different days of the year; 4 in his town; 0 in the first sixty days
  Succession             0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  SuccessionCrisis       0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Election               0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Inheritance            0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  WarDeclared            0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Peace                  0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Battle                 0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  SiegeLaid              0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  PlotRevealed           0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Annexed                0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
YEARS shattered_provinces: joined true; 412 named people in the world, 22 in his town of 2776
  the town's number changed on 4 days of 360; the largest: [[60, 89], [109, -1], [122, -1], [204, -1]]
  Married                2 in 5 years, on 2 different days of the year; 0 in his town; 0 in the first sixty days
  MarriagePact           2 in 5 years, on 2 different days of the year; 0 in his town; 0 in the first sixty days
  Birth                  1 in 5 years, on 1 different days of the year; 0 in his town; 0 in the first sixty days
  Death                115 in 5 years, on 94 different days of the year; 5 in his town; 6 in the first sixty days
  Succession             2 in 5 years, on 2 different days of the year; 0 in his town; 0 in the first sixty days
  SuccessionCrisis       0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Election               0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Inheritance            1 in 5 years, on 1 different days of the year; 0 in his town; 0 in the first sixty days
  WarDeclared            3 in 5 years, on 3 different days of the year; 0 in his town; 0 in the first sixty days
  Peace                  2 in 5 years, on 2 different days of the year; 0 in his town; 0 in the first sixty days
  Battle                 0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  SiegeLaid              7 in 5 years, on 7 different days of the year; 0 in his town; 1 in the first sixty days
  PlotRevealed           0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Annexed                0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
YEARS free_cities: joined true; 150 named people in the world, 22 in his town of 7603
  the town's number changed on 0 days of 360; the largest: []
  Married                0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  MarriagePact           0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Birth                  0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Death                 36 in 5 years, on 34 different days of the year; 7 in his town; 1 in the first sixty days
  Succession             0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  SuccessionCrisis       0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Election               0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Inheritance            0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  WarDeclared            2 in 5 years, on 2 different days of the year; 0 in his town; 0 in the first sixty days
  Peace                  2 in 5 years, on 2 different days of the year; 0 in his town; 0 in the first sixty days
  Battle                 0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  SiegeLaid              0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  PlotRevealed           0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Annexed                0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
YEARS frontier_colonies: joined true; 198 named people in the world, 10 in his town of 2077
  the town's number changed on 1 days of 360; the largest: [[344, 6]]
  Married                1 in 5 years, on 1 different days of the year; 0 in his town; 0 in the first sixty days
  MarriagePact           1 in 5 years, on 1 different days of the year; 0 in his town; 0 in the first sixty days
  Birth                  1 in 5 years, on 1 different days of the year; 0 in his town; 0 in the first sixty days
  Death                 39 in 5 years, on 39 different days of the year; 0 in his town; 1 in the first sixty days
  Succession             1 in 5 years, on 1 different days of the year; 0 in his town; 0 in the first sixty days
  SuccessionCrisis       0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Election               0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Inheritance            0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  WarDeclared            5 in 5 years, on 5 different days of the year; 0 in his town; 1 in the first sixty days
  Peace                  5 in 5 years, on 4 different days of the year; 0 in his town; 0 in the first sixty days
  Battle                25 in 5 years, on 12 different days of the year; 0 in his town; 2 in the first sixty days
  SiegeLaid              4 in 5 years, on 4 different days of the year; 0 in his town; 1 in the first sixty days
  PlotRevealed           0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Annexed                0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
YEARS dark_age: joined true; 154 named people in the world, 7 in his town of 571
  the town's number changed on 1 days of 360; the largest: [[134, -6]]
  Married                1 in 5 years, on 1 different days of the year; 0 in his town; 0 in the first sixty days
  MarriagePact           0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Birth                  0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Death                 38 in 5 years, on 36 different days of the year; 3 in his town; 1 in the first sixty days
  Succession             0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  SuccessionCrisis       0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Election               0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Inheritance            0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  WarDeclared            2 in 5 years, on 2 different days of the year; 0 in his town; 1 in the first sixty days
  Peace                  1 in 5 years, on 1 different days of the year; 0 in his town; 0 in the first sixty days
  Battle                 4 in 5 years, on 4 different days of the year; 0 in his town; 0 in the first sixty days
  SiegeLaid              3 in 5 years, on 3 different days of the year; 0 in his town; 0 in the first sixty days
  PlotRevealed           0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
  Annexed                0 in 5 years, on 0 different days of the year; 0 in his town; 0 in the first sixty days
```
