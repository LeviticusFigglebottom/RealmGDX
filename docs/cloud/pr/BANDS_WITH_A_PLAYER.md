# Do the 300-year bands hold while a player is in the world? (cloud PR, 31 December 2026)

SP's question: with a player joined the same worlds lose fifteen times as many caravans, and every 300-year band
(`docs/VISION.md` 4.2) was measured without one.

**Answer: yes, the world's own health holds in all six presets.** Somebody who joined on the first morning, lives in the first
town and does nothing leaves no world converging, dying, stalling or stuck in its prices. Two presets miss one *small cause*
figure by a hair on seeds 1 to 10 (one preset does without a player too); on seeds 1 to 100 all three are inside.

Six presets, seeds 1 to 10, 300 years, living politics and economy, all five small causes, tree `00f811e8dc`. Each cell: without / with
the player. Sums are over the ten seeds at year 300.

| Preset | Bands without | Bands with | Famines | Caravans lost | Towns with people | People |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| `old_empire` | all | one missed: temper, 2.04 against 2.0 | 6,932 / 7,734 | 14,224 / 95,453 | 399 / 398 | 231,701 / 228,850 |
| `dark_age` | all | all | 3,767 / 4,281 | 2,449 / 103,022 | 199 / 198 | 97,842 / 106,829 |
| `frontier_colonies` | all | all | 3,149 / 3,186 | 823 / 125,693 | 278 / 279 | 100,831 / 109,611 |
| `free_cities` | all | all | 1,003 / 1,257 | 2,088 / 30,053 | 140 / 140 | 234,781 / 247,274 |
| `shattered_provinces` | one missed: player's year, 2.05 against 2.0 | all | 6,699 / 6,874 | 3,420 / 147,057 | 478 / 478 | 282,536 / 296,429 |
| `daggerfall_classic` | all | one missed: fire, 2.14 against 2.0 | 24,202 / 26,825 | 55,343 / 404,298 | 888 / 888 | 408,978 / 400,651 |
| **Six together** | 5 of 6 | 4 of 6 | **45,752 / 50,157** (+10%) | **78,347 / 905,576** (x 12) | 2,382 / 2,381 | 1,356,669 / 1,389,644 (+2%) |

How near the worst seed comes to each band (without / with):

| Preset | Effective realms, at least 1.6 | Greatest share, at most 0.85 | People against year 10, at least 0.5 | Events a year, at least 0.4 | One good at the ceiling, at most 0.5 |
| --- | ---: | ---: | ---: | ---: | ---: |
| `old_empire` | 2.45 / 2.99 | 0.45 / 0.50 | 0.75 / 0.80 | 1.00 / 1.06 | 0.40 / 0.45 |
| `dark_age` | 2.78 / 2.78 | 0.40 / 0.40 | 0.65 / 0.77 | 0.78 / 1.03 | 0.40 / 0.40 |
| `frontier_colonies` | 6.03 / 5.85 | 0.18 / 0.18 | 0.86 / 0.99 | 0.92 / 1.13 | 0.29 / 0.36 |
| `free_cities` | 3.77 / 3.38 | 0.29 / 0.36 | 1.16 / 1.18 | 0.81 / 1.02 | 0.36 / 0.57 (seed 7 only; one is allowed) |
| `shattered_provinces` | 10.19 / 10.02 | 0.10 / 0.12 | 0.81 / 0.86 | 0.90 / 1.08 | 0.44 / 0.42 |
| `daggerfall_classic` | 2.89 / 3.25 | 0.42 / 0.41 | 0.70 / 0.71 | 0.90 / 1.13 | 0.39 / 0.46 |

The events column flatters the player's worlds: two rows in three of their log are carts held up. Without the kinds of event that
only a player's world writes (and the situations opened and closed), the worst seed is 0.84, still twice the band.

## The three misses are the dice of ten seeds

The band asks whether a small cause at year 5 moves the *mean* of ten worlds at year 100 by more than two standard errors. It is asked
nine times of each preset, so a few in the 108 answers here fall outside by chance. Counted again on seeds 1 to 100:

| Preset | Cause, figure | Seeds 1-10 | Seeds 1-100 | Seeds 11-100 alone |
| --- | --- | ---: | ---: | ---: |
| `old_empire`, player | temper, effective realms | +2.04 | +1.21 | +0.88 |
| `daggerfall_classic`, player | fire, greatest share | -2.14 | -0.55 | -0.09 |
| `shattered_provinces`, no player | the player's year, effective realms | -2.05 | -1.00 | -0.58 |

Of the ten blocks of ten seeds, one, two and one miss in that figure: that is how often ten seeds cry wolf. `old_empire` is the least clear: paired seed by seed the shift is +0.09 realms (t = 2.0; on seeds 11 to 100 +0.07, t = 1.7). If it
is real it is small. **Proposal: change nothing in the simulation for the bands, and leave the bands as they are.** When this one band
misses on ten seeds, count it on a hundred before anybody tunes anything (as run UB of `docs/WORLD_VITALITY.md` did).

## What costs the caravans

"Player joined" switches on more than the roads (default knobs, a player who does nothing):

| Switched on | Where |
| --- | --- |
| Weather, detours round hosts, robbers and beasts on the roads; a carter's fear of a bad road; a town's safety healing | `caravan_hazards`, `cart_nerve` (`sys_economy.cpp`) |
| His own town's births, deaths and new houses day by day, not once a year | `town_days_pass` |
| The yearly vote in councils and free cities | `elections_day` |
| A name for the crown's works (an event only: the wages are paid either way) | `works_month` |

*Not* switched by him: relief for hungry towns, hungry towns rising and the wages themselves run in every world. Faster politics
(`time.live_politics_days` and its kin) stays off by default (`LiveCadence.ENABLED_BY_DEFAULT`).

The same sixty worlds a third time, with the player and the three road knobs at 0 (`economy.caravan_raid_rate`, `caravan_war_delay`,
`caravan_weather_delay`), sums over 300 years:

| | No player | Player, roads off | Player |
| --- | ---: | ---: | ---: |
| Caravans lost | 78,347 | 74,500 | 905,563 |
| of them to armies | 78,347 | 74,500 | 158,176 |
| of them to beasts / robbers | 0 / 0 | 0 / 0 | 733,385 / 14,002 |
| Famines | 45,752 | 46,110 | 50,157 |
| Named people dead | 193,618 | 193,678 | 225,527 |
| People at year 300 | 1,356,375 | 1,408,116 | 1,389,448 |

So the roads are the cause, of the caravans and of the famines; his town's days and the votes change neither beyond chance. Nearly
all of it is **beasts near a den**. Probably, not proved: armies take twice as many because a cart held up stays longer in their way, and
the famines rise so little because relief goes on and the towns' safety heals only while he is there (mean 0.30 to 0.40 without, 0.55 to
0.71 with). People are 2 to 4 in a hundred more with him, roads on or off; why was not looked into.

Two things no band sees, for the lead to weigh; neither is changed here:
- A cart is lost 0.01 to 0.12 times a year without a player, 0.34 to 1.18 times with one (most in `frontier_colonies` and `dark_age`).
  The knob for it is `economy.caravan_raid_rate`; no lower value was measured.
- The history grows 4.5 times as long (40.7 against 9.0 million events in these sixty worlds), 27.2 million of them "a cart is held up".

## Run it again

```
python3 tools/world_vitality/world_vitality.py --player --set politics.model=living --set economy.model=living   # leave --player out for the other half
```

`--player` puts him in slot 1 (the probes' own player is slot 0), keeps every small cause, and adds a table beside the same seeds
without him. A run in which he is not there at the end, or a soak in which he changes nothing at all, is an error
(`tools/world_vitality/tests/test_player.py`, planted faults). Without the option the report, the JSON and every command are byte for
byte as before.

## What was not measured

- A player who **does** something, rules, travels, or sits in another town than the first; two players.
- The game's own sky on the roads (`OP_ROAD_WEATHER`): these are the season's dice.
- The faster politics of `LiveCadence`, and the v2 map (`world.generator = v2`).
- A player who joins later than the first morning, as a real journey may after some years of history. Here he is there for all 300 years.
- The deaths of ordinary people: the log names them only in the player's own town. "Towns with people" stands for the death of towns.
- Lost carts by cause, the third arm and the events by kind come from a one-off counter that is not in the repository. Its famines and
  caravans agree with the tool's (it stops one minute earlier, hence 13 caravans fewer).
