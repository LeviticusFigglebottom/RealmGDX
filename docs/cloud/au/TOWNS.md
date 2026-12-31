# The sound of a town (order of 31 December)

"A quiet bed plus few things one can point at." Nobody here can hear; everything below is measured, and nothing is called good.

## What was wrong
The town's bed was itself a crowd: `pl_town_day`, `_market`, `_evening` and `_night` were laid from 2 to 34 made-up throats and played without a place, over everything, day and night. On it lay a murmur in the middle of everybody within 55 m (at nobody's mouth), the inn's room through its walls to 45 m, a few syllables every 2 to 6 s, a mutter under every line over a head, three pairs of working hands and every workshop within 40 m, and the steps of five people.

## The rule now
| Part | Rule | Where |
| --- | --- | --- |
| Bed | four loops at the most from 0.75 of a town on; the town's own is air between houses, without a throat or a tool (`pl_town_air`) | `places.json` rule.town_loops, town_from |
| Murmur | at the most one near (to 5 m) and one afar (5 to 10 m, 3 dB softer), at the mouth of somebody drawn, who stands, has a neighbour within 3.2 m, and whom a ray from his head reaches. Nothing at 10 m | `people.json` town |
| A room's murmur (inn, council) | only for who is in the room | `people.json` crowd.inn, council within_m |
| Work | out of doors one trade: whose hands or whose house is nearest, to 16 m (an anvil 20 m); behind a wall 6 dB softer and duller (the mix desk's ray) | `people.json` town.trade_keep_m, classes |
| Steps of others | the nearest two within 8 m | `people.json` steps |
| Under a talk | no murmur, work, step, door or bird begins and what has begun ends; no hour is struck; the bed falls by 14 dB, the music by 10, the rest by 8. An alarm is still heard | `people.json` town.not_under_a_talk, `mix.json` talk |
| Made-up voices in passing | the player's setting "Voices in Passing": off (default), few, many. Never more than one at a time, never beyond 10 m. A cry of danger is heard at every setting | `audio.passing_voices` |
| The hour's bell | right under it 12 dB softer than before; an alarm is not held down | `people.json` bells.hour_top_db |

## The lead decides
- **The murmur stays when the voices are off.** It is made of throats too, but so dull (all above 620 Hz taken away twice) that it is meant as a presence and not as speech. If it is to go with them: `town.voices.off.murmurs` to 0.
- A cry of danger (an alarm, a murder) stays when the voices are off. If not: the word `not urgent` in `FolkVoices.utter`.

