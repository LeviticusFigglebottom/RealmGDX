# Lane N: a horse kept, and work that turns with the seasons

Order: INBOX_N 2026-12-23 00:00 ET, (2) and (3). Branch `claude/cloud-n-horse`. Linux headless; NOT GPU-verified.

## The horse's keep (`ValleyHorseKeep`, `data/ai/mounts.json` `keep`)

No chore and no new page. At each day's turn it is looked at where she stands:

| Where | What it costs |
| --- | --- |
| on grass, out of town | nothing; in winter the grass only holds her about ten days |
| in her stall at Harrow's Stable | 2 copper a day on Maud's slate (28 at most), settled by itself when she is led out |
| in town, or on bare ground | a measure of his own grain feeds her three days; without it a stall boy, 2 copper a day, never out of the last 20 |

Unfed she is lean after four days, hungry after six (at the trot 3.90 becomes 3.31 m/s), and never slower than three
quarters. She shows it: she paws, snorts when he mounts, the prompt says "Mount Bramble (hungry)", the card says how she is.
She never dies of it. On about the eighth day she "keeps looking down the road to Harrow's Stable"; only a day after that
word does she walk home, to her own stall.
Shoes last 20 km of road (soft ground wears half): one works loose, then is cast, each told once. New ones are 12 copper
from the farrier's lad, on the stable's card. With Needs: off all of it is off.
Saved with her (`valley_mounts`, optional `keep`); a save from before opens with her fed and shod.

## The seasons (`data/ai/land.json` `seasons`)

The Chronicle's board knows no season, and the race, the face and the wood grew back the same all year. Now each place
comes back by its season's share; over the year it adds up to the old measure.

| Share of the usual growth | spring | summer | autumn | winter |
| --- | --- | --- | --- | --- |
| the race (fish) | 1.40 | 1.00 | 0.95 | 0.65 |
| the face (stone) | 0.95 | 1.40 | 0.95 | 0.70 |
| the wood (game) | 0.70 | 0.80 | 1.30 | 1.20 |

A week by one trade alone (`N_WEEK_SEASON=... test_n_week_e2e`, copper a day; its bands hold in every season):

| Trade | spring | summer | autumn | winter |
| --- | --- | --- | --- | --- |
| fishing | **101** | 87 | 75 | 72 |
| quarry | 76 | **95** | 76 | 63 |
| hunting | 67 | 72 | **87** | **83** |

The buyer says it to his face: her card opens with the season's word, and "Ask what is worth bringing" tells him what her
stalls are full of, what she wants and at what price, what the season is good for, and what the next one will be. The cards
of the three places call the season a good or a poor time.

## Faults found

- **"Season you begin in" gave another season.** The choice was counted from day 0 of the weather, while the journey begins
  years later: who chose autumn began in spring. Cured (`WeatherClimateSim.begin_at`, called by `ValleySession`).
- **Every Continue turned the calendar back to the chosen season.** The knob was asked again after the saved calendar had
  been read. Cured in `ValleySession.load_valley`.

## Proof

- `test_n_horse_unit` 24/24 (rules, saves, seasons; five planted faults).
- `test_n_horse_e2e` 13/13 (New Journey, E, the cards' buttons, the move key, F5/F9). Planted `N_HORSE_PLANT=deaf`: HK02, HK04, HK06 red.

## Seen, not touched

- "Random", the default starting season, is always autumn: the opening looks for a market week and draws no season.
- The forge's "farrier anvil" station keeps its own practice warhorse and coin; Bramble is shod at the stable.
- Neglect has no look of her body (no leaner mesh); that is the creatures lane's.
- `copy_write_lint` is red on the base: `game/world/settlement/tests/test_street_net.gd:176`.

## For the PC to photograph

1. Harrow's Stable, E at the rail with the mare owned: the card with "Bramble / well fed", "Shoes / sound", the slate; the
   rows for shoes and slate must fit at 16:9 and 21:9 (ride 8 km, or leave her stabled three nights).
2. The mare hungry on grass by day, seen from 3 to 10 m for half a minute: pawing; the prompt "Mount Bramble (hungry)".
3. The produce buyer at the market cross by day, "Ask what is worth bringing": the longest text of the four seasons must fit.
