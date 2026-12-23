# Three places over a day: the square, a wood, a dungeon

The order: "is there ever silence where life should be, or five voices at once? Measure, mend." **Nobody has listened: everything here is measured.** State: work in progress; after, seed 11, without the dungeons; the second seed runs.

![hour by place](three_places.png)

## The answer
- **Silence where life should be: yes, on the square and in its own noise.** At 09:00 the smith stood 27 m off, eleven people were near, and for 27 s nothing stood out: a bed of "a village at work" lay 16 dB over the village at work. At 21:00 there were 21 s of nothing. In the barrow 60 s passed under a piece of music in which two of four sounds were covered.
- **Five voices at once: no.** Never more than three asked for the ear for a twentieth of the time. Three did in the wood at dusk (two are the rule there), and nearly without a breath at dawn: longest rest 2.4 s.
- **What was wrong besides:** one and the same file came back up to 10 times in a minute (each bird had two or three); a wood in a meadow country had larks and cows and no wood bird.

## The rule (`data/audio/day_rule.json`, with its reasons)
Written before the first measurement. By place and time of day: the longest time without an event over the bed, a rest that must come, the share of time with the bed alone, how many sounds are truly audible at once (not faint, not 16 dB under all the others together), how many ask for the ear at once (talk, blows, bells, music, calls, tools), how often one file returns within a minute, and the music's share over hours.

**The rule was changed twice after the first numbers were seen**, both times because it said what it did not mean:
1. "Busy" counted the music as an event, so a long piece in a sample of 80 s was a crowd. Now only the world's events count there; the music's share has its own limit.
2. "Without an event" was judged with the music covering quiet sounds. Now it is judged as if no music played. By the first reading the square at 09:00 (27 s) and the barrow at 00:00 (60 s) were dead; by the second they are 8.8 and 42 s, inside the limits. The table uses the second reading for both columns. The causes were mended all the same.
No limit was raised.

## What was mended
| Found | Cause | Mended |
| --- | --- | --- |
| the smith, steps and talk under the noise of the town | `town_day` as loud in the middle of the town as outside it | 5 dB lower where he stands in it (`places.json`) |
| nobody speaks on a full square | from eight people on only a murmur of all was played | now and then one who stands near, over the murmur (`voice_over_every_s`, `people_voice.gd`) |
| talk the quietest thing on the square (-46 to -56 LUFS; birds -35) | class `voice` at -10 dB | -5 dB |
| a throat back after 25 s | `again_s` 25 | 62 |
| the same bird phrase up to 10 times a minute | two or three files a bird, drawn at random | 32 more songs for thirteen birds (`place_calls.py`; the old files are unchanged); none of the last few again |
| two of one bird over each other; dawn without a breath | no thought of who sings already | no second singer of a kind that sings; fewer at once (`singers`, `activity_max`), closer on each other (`life_rest_s`); under a piece of music one (`singers_under_music`) |
| 40 s of nothing in the night wood | an owl's 9 to 20 s between calls hold the only place | 6 to 13 s |
| a deep wood with larks and cows | its biome is a meadow; nobody read how thick the trees stand | larks, cows and sheep stop where the trees stand; tit, woodpecker, jay, owlet, twig and bough begin (`*_wood` calls read `woods`) |
| what falls in the crypt lies under its air | `crypt_air` +5 dB, bones +2 | air 2 dB down, bones, stones, knocks and grit 2 to 3 dB up |
| music 38% of the time under ground (35 is the most) | pauses of 120 to 260 s | 170 to 330 s |

## How it is held
`test_day_rule` (in the CI list, about 3 minutes): the real layers decide over eight hours at four places, 240 s each, nothing is rendered; planted faults that it catches: a wood without its birds, five voices at once, one throat for the whole village, eight singers, a tune without a pause. `tools/audio_synth/tests/test_day_table.py` holds the table.

## The numbers

### before (seed 11)

| Place | Hour | Longest gap s | Longest rest s | Bed alone % | Events a minute | Audible at once (95 / top) | Asking for the ear (95 / top) | Music % | LUFS | Outside the rule |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| the square | 00 | 21.8 | 14.0 | 18 | 19 | 6 / 7 | 1 / 2 | 69 | -33.3 |  |
| the square | 03 | 11.0 | 9.4 | 57 | 21 | 6 / 6 | 2 / 2 | 28 | -34.3 |  |
| the square | 06 | 3.8 | 3.8 | 20 | 50 | 6 / 7 | 3 / 3 | 23 | -28.2 | again: pe_babble_32 2 times in a minute (at most 1); again: pe_babble_33 2 times in a minute (at most 1) |
| the square | 09 | 8.8 | 1.0 | 1 | 28 | 6 / 6 | 2 / 2 | 93 | -27.7 |  |
| the square | 12 | 6.8 | 6.8 | 25 | 36 | 6 / 7 | 2 / 2 | 6 | -27.7 |  |
| the square | 15 | 3.4 | 3.4 | 25 | 69 | 6 / 7 | 2 / 2 | 0 | -31.5 | again: pl_finch_1 4 times in a minute (at most 3) |
| the square | 18 | 5.4 | 0.0 | 0 | 43 | 6 / 7 | 2 / 3 | 100 | -26.8 | again: pe_babble_27 2 times in a minute (at most 1) |
| the square | 21 | 21.2 | 21.2 | 79 | 21 | 5 / 6 | 1 / 2 | 4 | -34.3 | dead: 21.2 s without an event (at most 20) |
| a wood | 00 | 28.8 | 28.8 | 83 | 2 | 6 / 6 | 1 / 1 | 0 | -35.8 |  |
| a wood | 03 | 22.2 | 2.4 | 5 | 4 | 6 / 6 | 2 / 2 | 89 | -32.8 |  |
| a wood | 06 | 2.4 | 2.4 | 12 | 26 | 5 / 6 | 2 / 3 | 0 | -33.4 | no rest: 2.4 s without an event at the longest (at least 2.5) |
| a wood | 09 | 11.0 | 0.0 | 0 | 10 | 5 / 6 | 2 / 3 | 100 | -32.1 | again: pl_finch_1 4 times in a minute (at most 3) |
| a wood | 12 | 11.2 | 11.2 | 45 | 15 | 6 / 7 | 2 / 3 | 6 | -32.8 |  |
| a wood | 15 | 15.2 | 15.2 | 74 | 10 | 6 / 6 | 1 / 1 | 0 | -34.3 | again: pl_finch_1 4 times in a minute (at most 3) |
| a wood | 18 | 7.8 | 0.0 | 0 | 21 | 5 / 6 | 3 / 4 | 100 | -31.1 | crowd: 3 voices ask for the ear at once (at most 2) |
| a wood | 21 | 25.0 | 24.0 | 56 | 3 | 5 / 6 | 1 / 2 | 38 | -34.8 |  |
| the barrow | 00 | 42.2 | 4.8 | 6 | 2 | 4 / 4 | 2 / 2 | 94 | -31.5 |  |
| the barrow | 06 | 29.2 | 29.2 | 55 | 2 | 4 / 4 | 1 / 2 | 40 | -31.6 |  |
| the barrow | 12 | 19.2 | 19.2 | 86 | 3 | 3 / 4 | 1 / 1 | 0 | -33.6 |  |
| the barrow | 18 | 22.0 | 18.0 | 23 | 2 | 4 / 4 | 1 / 2 | 73 | -32.4 |  |
| a dungeon of the country | 03 | 24.0 | 24.0 | 60 | 3 | 3 / 3 | 1 / 2 | 30 | -33.7 |  |
| a dungeon of the country | 09 | 25.0 | 0.0 | 0 | 2 | 4 / 4 | 2 / 2 | 100 | -31.1 |  |
| a dungeon of the country | 15 | 28.8 | 28.8 | 88 | 2 | 3 / 3 | 1 / 1 | 0 | -34.4 |  |
| a dungeon of the country | 21 | 25.0 | 22.6 | 76 | 2 | 3 / 3 | 2 / 2 | 20 | -34.8 |  |

### after (seed 11)

| Place | Hour | Longest gap s | Longest rest s | Bed alone % | Events a minute | Audible at once (95 / top) | Asking for the ear (95 / top) | Music % | LUFS | Outside the rule |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| the square | 00 | 15.6 | 9.2 | 22 | 21 | 6 / 7 | 2 / 2 | 70 | -33.3 |  |
| the square | 03 | 13.4 | 10.2 | 46 | 22 | 6 / 6 | 2 / 2 | 28 | -34.3 |  |
| the square | 06 | 4.8 | 4.8 | 14 | 43 | 5 / 6 | 2 / 3 | 22 | -28.6 |  |
| the square | 09 | 7.2 | 0.0 | 0 | 36 | 6 / 7 | 2 / 3 | 98 | -28.6 |  |
| the square | 12 | 5.6 | 5.6 | 21 | 56 | 7 / 8 | 2 / 3 | 0 | -27.8 |  |
| the square | 15 | 6.6 | 6.6 | 29 | 80 | 7 / 8 | 2 / 2 | 0 | -32.7 |  |
| the square | 18 | 7.6 | 0.0 | 0 | 46 | 6 / 7 | 2 / 3 | 99 | -26.8 |  |
| the square | 21 | 20.2 | 20.2 | 70 | 21 | 6 / 6 | 2 / 2 | 4 | -34.7 | dead: 20.2 s without an event (at most 20) |
| a wood | 00 | 10.6 | 10.6 | 68 | 7 | 6 / 6 | 1 / 2 | 0 | -35.4 | no rest: 10.6 s without an event at the longest (at least 12.0) |
| a wood | 03 | 14.2 | 0.0 | 0 | 7 | 6 / 7 | 2 / 2 | 100 | -32.6 |  |
| a wood | 06 | 8.2 | 8.2 | 44 | 21 | 5 / 5 | 2 / 2 | 0 | -33.3 |  |
| a wood | 09 | 9.2 | 0.0 | 0 | 13 | 5 / 5 | 2 / 4 | 100 | -32.3 |  |
| a wood | 12 | 13.4 | 13.4 | 55 | 14 | 6 / 6 | 1 / 2 | 4 | -32.9 |  |
| a wood | 15 | 8.8 | 8.8 | 68 | 13 | 6 / 7 | 1 / 2 | 0 | -34.4 |  |
| a wood | 18 | 11.8 | 0.0 | 0 | 19 | 6 / 7 | 3 / 4 | 100 | -31.5 | crowd: 3 voices ask for the ear at once (at most 2) |
| a wood | 21 | 14.0 | 14.0 | 66 | 8 | 6 / 6 | 2 / 2 | 4 | -35.6 |  |

## What the numbers do not say
- A sample is 80 s, begun five minutes before its hour (so the bells of 6, 12 and 18 are in it), the hero standing still, weather clear, autumn, the clock running as in play. The music's share in such a sample says nothing: a piece lasts about two minutes and a journey just begun brings one early. Its share over two hours is measured by the test: square 26% by day and 18% by night, wood 19 and 18%, barrow 32%.
- Levels are each file's own loudness with volume, distance and bus. Masking is one number over all bands: a bird over wind is heard sooner than it says.
- The country's dungeon (Halmund's Manor) was measured as one he has cleared: its dwellers found him where he stood and killed him in the first run, whose numbers were thrown away.
- People's steps from 5 m on lie at -50 LUFS under a bed at -31: they are played and not heard by day. Left so.

## For a human ear
1. Square, noon: does the one voice over the murmur sound like a neighbour, or like a cough in a theatre?
2. The bell stands 5 dB over all else on the square for 20 s. Too near?
3. Wood at dawn: is one bird after another enough for spring?
4. The new songs of tit, yaffle and owlet beside the old ones: the same bird?
5. Barrow: 20 to 30 s of air between two sounds. Dread, or nothing?

## Run it again
```
REALM_WORLD_SOUND=1 REALM_REGION=1 godot --headless --path game --script res://tools/audio/heard_session.gd -- scen=round3 place=square hours=0,3,6 stay=80 rec=1 seed=11 out=DIR
```
`place`: square, wood, under (the barrow), site (a dungeon of the country); three or four hours a run, one engine at a time (3 to 5 GB). Then
```
python3 tools/audio_synth/day_table.py BEFORE AFTER --names before,after --png docs/cloud/au/three_places.png
godot --headless --path game --script res://tools/audio/day_judge.gd -- DIR          (after a change of the rule)
godot --headless --path game --script res://tools/audio/tests/test_day_rule.gd -- seed=23
```
