# The sound of a town (order of 31 December)

"A quiet bed plus few things one can point at." Nobody here can hear; everything below is measured, and nothing is called good.

## What was wrong
The town's bed was itself a crowd: `pl_town_day`, `_market`, `_evening` and `_night` were laid from 2 to 34 made-up throats and played without a place, over everything, day and night. On it lay a murmur in the middle of everybody within 55 m (at nobody's mouth), the inn's room through its walls to 45 m, a few syllables every 2 to 6 s, a mutter under every line over a head, three pairs of working hands and every workshop within 40 m, and the steps of five people.

## The rule now
| Part | Rule | Where |
| --- | --- | --- |
| Bed | four loops at the most from 0.75 of a town on; the town's own is air between houses, without a throat or a tool (`pl_town_air`) | `places.json` rule.town_loops, town_from |
| His own greeting | he spoke made-up words aloud at every talk he opened; now written only, unless voices are asked for. Breath and pain are heard as before | `HeroVoice._wanted` |
| A land's ghosts | whispers, murmurs and moans of a witchwood or a blighted land keep out of its towns | `places.json` |
| Murmur | at the most one near (to 5 m) and one afar (5 to 10 m), at the mouth of somebody drawn, who stands, has a neighbour within 3.2 m, and whom a ray from his head reaches. Nothing at 10 m | `people.json` town |
| A room's murmur (inn, council) | only for who is in the room | `people.json` crowd.inn, council within_m |
| Work | out of doors one trade: whose hands or whose house is nearest, to 16 m (an anvil 20 m); behind a wall 6 dB softer and duller (the mix desk's ray) | `people.json` town.trade_keep_m, classes |
| Steps of others | the nearest two within 8 m | `people.json` steps |
| Under a talk | no murmur, work, step, door or bird begins and what has begun ends; no hour is struck; the bed falls by 14 dB, the music by 10, the rest by 8. An alarm is still heard | `people.json` town.not_under_a_talk, `mix.json` talk |
| Made-up voices in passing | the player's setting "Voices in Passing": off (default), few, many. Never more than one at a time, never beyond 10 m. A cry of danger is heard at every setting | `audio.passing_voices` |
| The hour's bell | right under it 12 dB softer than before; an alarm is not held down | `people.json` bells.hour_top_db |

## The lead decides
- **The murmur stays when the voices are off.** It is made of throats too, but so dull (all above 620 Hz taken away twice) that it is meant as a presence and not as speech. If it is to go with them: `town.voices.off.murmurs` to 0.
- A cry of danger (an alarm, a murder) stays when the voices are off. If not: the word `not urgent` in `FolkVoices.utter`.

## Ten minutes of a walk, before and after
By the move keys, the same way at the same minutes (ten in the morning to noon, then half past six), clear weather, one talk of 15 s; recorded from the game's own mixer. Belorgard, seed 11; Evebrook, seed 1, 67 houses: the largest settlement of that country, a town, not a city. Before: fab4e31a8e. A source: louder than -62 LUFS at his ear by the gauge's estimate.

| | before, big | before, home | after, big | after, home |
| --- | --- | --- | --- | --- |
| looks, s | 2157, 601 | 2155, 603 | 2159, 601 | 2173, 607 |
| sources at once: mean / 95 of 100 / most | 8.6 / 12 / 17 | 9.2 / 12 / 16 | 6.1 / 9 / 12 | 6.5 / 9 / 14 |
| without beds and music | 4.9 / 8 / 11 | 3.6 / 6 / 11 | 1.8 / 4 / 8 | 1.4 / 4 / 8 |
| made-up voices at once | 2.6 / 4 / 5 | 1.9 / 3 / 4 | 0.2 / 1 / 2 | 0.1 / 1 / 2 |
| % of the time a made-up voice sounds | 100.0 | 100.0 | 22.4 | 11.5 |
| % of the made-up voices without a body | 89.3 | 86.6 | 0.0 | 0.0 |
| farthest made-up voice from him, m | 40.8 | 33.2 | 9.5 | 11.6 |
| trades at once (work, by place) | 0.0 / 0 / 2 | 0.3 / 1 / 2 | 0.0 / 0 / 1 | 0.1 / 1 / 2 |
| others' steps at once | 0.9 / 3 / 5 | 0.3 / 1 / 4 | 0.3 / 1 / 3 | 0.1 / 1 / 3 |
| kinds under a talk | bed, other, step, voice, work | bed, music, other, step, voice, work | bed | bed, music, other |
| most often | pe_step_gravel_common 123%, pl_still 100%, pl_town_day 100%, pe_crowd 98%, pl_wind_bare 86%, pl_wind_leaf 66%, pe_step_gravel_light 53%, sc_town_fjordfolk 32%, pl_drips 32%, pl_town_evening 31%, pl_whispers 28%, pl_wind_needle 24% | pl_still 100%, pl_town_day 100%, pl_wind_grass 100%, pl_wind_leaf 92%, pl_bees 68%, pl_grasshoppers 66%, sc_home 42%, pe_tool_anvil 37%, pe_crowd 37%, pl_town_evening 31%, pl_hearth 30%, pl_wind_bare 29% | pl_still 100%, pl_town_air 100%, pe_step_gravel_common 89%, pl_wind_bare 73%, pl_wind_leaf 68%, pl_drips 33%, sc_town_fjordfolk 31%, pe_murmur_few 25%, pe_step_gravel_light 21%, pe_bell_town 16%, crow_caw 10%, pl_raven 8% | pl_still 100%, pl_town_air 100%, pl_wind_grass 100%, pl_grasshoppers 54%, sc_home 44%, pl_wind_leaf 34%, pl_hearth 30%, pe_step_stone_common 25%, pl_bees 19%, pl_thrush 15%, step_paw 12%, pe_murmur_few 11% |
| loudness, LUFS | -27.2 | -28.6 | -31.1 | -30.0 |
| 3 s windows: 10 / 50 / 90 of 100, LUFS | -31.8 / -29.7 / -26.7 | -34.5 / -30.9 / -26.8 | -36.1 / -33.4 / -29.4 | -37.1 / -32.3 / -27.5 |
| true peak, dB | -2.7 | -1.9 | -9.7 | -1.9 |
| clicks | 1 | 0 | 0 | 0 |
| looks against the order | 6615 | 4253 | 0 | 3 |

His own steps are in "without beds and music", and now and then in "others' steps" (a step sounds on where he has already left). After, the three looks against the order are the inn's murmur 10.8 to 11.6 m from its guests as he walked away: mended since (it now ends with the distance), held by a test, **not walked again**.

**A fault of the two Belorgard walks above, found afterwards.** The harness set the clock anew each second, and at each such jump the first town seats its people where they belong: nobody walked there, before or after. Clips 1 and 2 are cut from those walks. Belorgard is walked again below, with its people on their way; Evebrook's people did walk.

**What to know:** two runs are not the same to the second, for its people do not stand alike twice; a workshop's stroke was heard in few looks there, before as after. No city was walked (this machine has met none), no siege, no fight in a town.

## Walked again, 31 December, 22 UTC
Belorgard, ten minutes, its people walking (11 at once at the most), before (fab4e31a8e) and after (fb7d382802); after only: a market day in Evebrook (5 minutes), rain in Belorgard (3.6), the Flagon's own hall from within and out of its door and in again, evening (3.4).

| | before, home | after, home | after, inn | after, market | after, rain |
| --- | --- | --- | --- | --- | --- |
| looks, s | 2157, 601 | 2162, 602 | 721, 201 | 1082, 302 | 776, 216 |
| sources at once: mean / 95 of 100 / most | 9.5 / 13 / 17 | 6.5 / 9 / 14 | 6.5 / 9 / 10 | 6.1 / 9 / 11 | 6.6 / 9 / 12 |
| without beds and music | 3.8 / 7 / 11 | 1.6 / 4 / 8 | 1.2 / 3 / 4 | 1.9 / 4 / 6 | 1.3 / 4 / 6 |
| made-up voices at once | 1.9 / 3 / 4 | 0.2 / 1 / 2 | 0.7 / 1 / 3 | 0.2 / 1 / 2 | 0.1 / 1 / 2 |
| % of the time a made-up voice sounds | 100.0 | 15.6 | 68.7 | 23.6 | 5.8 |
| % of the made-up voices without a body | 88.2 | 0.0 | 0.0 | 0.0 | 0.0 |
| farthest made-up voice from him, m | 37.7 | 9.3 | 9.3 | 9.3 | 8.7 |
| trades at once (work, by place) | 0.3 / 1 / 3 | 0.1 / 1 / 1 | 0.0 / 0 / 2 | 0.0 / 0 / 1 | 0.1 / 1 / 2 |
| others' steps at once | 0.5 / 2 / 5 | 0.2 / 1 / 3 | 0.1 / 1 / 2 | 0.5 / 2 / 3 | 0.2 / 1 / 4 |
| kinds under a talk | bed, music, other, voice | bed, music, other | bed, music | bed, other | bed, fire, other |
| most often | pl_still 100%, pl_wind_grass 100%, pl_wind_leaf 92%, pl_town_day 92%, pl_bees 69%, pl_grasshoppers 67%, pe_crowd 51%, sc_home 44%, pe_step_stone_common 43%, pl_hearth 31%, pl_town_evening 31%, pl_wind_bare 28% | pl_still 100%, pl_town_air 100%, pl_wind_grass 99%, pl_grasshoppers 62%, sc_home 44%, pe_step_stone_common 31%, pl_hearth 30%, pl_wind_leaf 17%, pe_murmur_few 15%, pl_crickets 14%, pl_bees 13%, pe_tool_anvil 12% | pl_still 99%, pl_wind_grass 94%, pl_town_air 68%, pl_room_timber 62%, (Tune) 62%, pl_crickets 60%, pe_crowd_inn 53%, pl_thrush 28%, sc_tavern_ale 20%, pe_step_dirt_common 17%, pe_murmur_few 16%, pe_step_stone_common 13% | pl_still 100%, pl_town_air 100%, pe_step_gravel_common 98%, pl_wind_leaf 74%, pl_wind_bare 73%, pl_drips 34%, pe_step_gravel_light 30%, sc_town_fjordfolk 29%, pe_murmur_few 24%, crow_caw 14%, pe_step_grass_common 6%, pl_tit 5% | pl_town_air 100%, pl_rain_light 100%, pl_rain_steady 100%, pl_wind_grass 98%, sc_home 41%, pe_step_stone_common 29%, pl_thrush 26%, pe_bell_small 22%, pl_hearth 20%, sc_tavern_reel 18%, pl_wind_gale 16%, pl_thunder_far 14% |
| loudness, LUFS | -28.7 | -30.4 | -27.3 | -32.7 | -25.8 |
| 3 s windows: 10 / 50 / 90 of 100, LUFS | -34.9 / -30.8 / -26.2 | -36.6 / -32.4 / -27.4 | -37.5 / -32.9 / -22.9 | -37.0 / -33.4 / -30.0 | -30.0 / -27.0 / -23.9 |
| true peak, dB | -1.9 | -4.2 | -5.0 | -11.0 | -4.8 |
| clicks | 0 | 0 | 1 | 0 | 0 |
| looks against the order | 4303 | 0 | 2 | 0 | 0 |

- **Belorgard** says the same with people on their way: a made-up voice 100 of 100 of the time before, 16 now; without a body 88 of 100 before, none now.
- **Market day:** nothing against the order. The market's own murmur was never heard: nowhere did eight stand together within 3.2 m of each other. A market day sounds like any other day but for more steps.
- **Rain:** the rain covers most of it, the murmur sounds 6 of 100 of the time.
- **The Flagon from within:** the room murmurs 84 of 100 of the time he is inside and not once from the street. Its two faults: at the threshold three murmurs overlap for one look each (0.3 s), the street's going and the room's coming. Left as it is.
- **Left as it is, for the ear:** with the lens right beside the smith one stroke of the hammer still reaches -16 LUFS, as before. The 6 dB taken off are heard from a few steps away; up close the engine's own cap decides.

## Four clips for the owner's ear, 24 s each
| Clip | What |
| --- | --- |
| `sheets/towns/1_belorgard_before.ogg` | from the green past the smithy, twenty past ten, as it was |
| `sheets/towns/2_belorgard_after.ogg` | the same steps, the same minute, now |
| `sheets/towns/3_evebrook_before.ogg` | a street of the big town, as it was |
| `sheets/towns/4_evebrook_after.ogg` | the same street, the same minute, now |

## To measure it again
`REALM_WORLD_SOUND=1 godot --headless --path game --script res://tools/audio/town_walk.gd -- town=home out=DIR` (or `town=big seed=1`), then `python tools/audio_synth/town_report.py DIR`. Two such engines fill 15 GB: start nothing beside them.
