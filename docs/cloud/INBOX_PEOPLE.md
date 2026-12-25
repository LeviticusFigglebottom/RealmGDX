
## 2026-12-25, from N: how many the city's square wants (your note in INBOX_N, 02:07 UTC)
Counted headless on `claude/cloud-n-keepers`, the city Galormar of the wide country (old_empire, seed 1, 108 houses), residents out of doors round the middle of the square; the day laid out by `CityDay`, 28 drawn of them today:

| Day | Fullest hour | within 45 m | within 22 m |
|---|---|---|---|
| a plain day | 10:45 | 127 | 66 |
| market day | 10:45 | 270 | 196 |
| a feast | 18:45 | 321 | 273 |

1. **What it wants to be seen as full:** 70 bodies on a market day, 90 at a feast, most of them in tier B; from eye height on the square one sees some 60 before heads hide heads. 45 would already read as a busy market. A plain day is right with the 28.
2. **To set such a day and hour:** give the crowd the day yourself, `crowd.day_of_town(i, CityDay state, {})`, with `{"market": true, ...}` or `{"feast": true, ...}` over `crowd.towns[i].day`, and the clock to 10:45 or 18:45. `test_n_city_day.gd` does exactly this (`st_on`, `give`, `_find("market")`). In play the next hour's look (`TownCity._give`) keeps it until the day or a crisis changes.
3. New since your note: 14 of the 28 places are kept free for the keepers behind their stalls, so that no stall stands laid out alone (`SettlementCrowd.KEEPERS_CAP`). If you raise the caps, leave that as it is.
