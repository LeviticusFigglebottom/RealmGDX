# What a player hears

Third version, 2026-12-23, on `claude/cloud-au-all`, seed 11 (the siege: seed 3, "A Land at War"). **Nobody has listened: everything here is measured.** The first two versions described the game before this lane; the column "before" is theirs.
LUFS and true peak are of the mixer's own output (`heard_session.gd rec=1`, then `tools/audio_synth/play_sheet.py`), default sliders. What sounds, from where and how often comes from `HeardGauge` in the same runs. To listen: `sheets/a_day_with_closed_eyes.ogg`, 2:41, cut from these recordings.

## Scene by scene
| Scene | LUFS | Peak dB | What is heard now | Before |
| --- | --- | --- | --- | --- |
| Green, 05:30 | -33.5 | -19.4 | thrushes and larks, a cock, a cow, the last crickets, the first door, the home piece | one bed and one tune, the same at every hour |
| Green, 08:00 and 12:00 | -28.9, -28.4 | -16 | talk by number, the smith from 25 m, doors, people's steps, dogs, finches | no people, no tools, no doors |
| Green, 17:30 | -31.5 | -18.1 | thrushes again, packing up, talk thinning | as at noon |
| Green, 20:30, 23:30, 03:00 | -34.4, -33.7, -32.4 | -20 | crickets, an owl, two of the watch on their round, the night piece | the shop's tune all night |
| River by the mill, day and night | -33.6, -33.2 | -18, -15 | the river (made at start), wind, birds or owl; the village behind | river 7 dB under the bed |
| Wood's edge, day and night | -34.4, -36.3 | -21 | leaves, birds; at night up to 12 s without an event | bed and birds |
| Overcast, fog, rain, storm (green, noon) | -28.2, -29.1, -25.6, -21.0 | -4.2 at most | rain by its strength, on leaves; gusts; thunder after its lightning | **rain and storm were silent** |
| Snow, blizzard, sandstorm | -30.0, -24.2, -22.7 | -6.6 at most | each its own | silent |
| Storm under the smithy's roof | -25.8 | -11.6 | dull outside, rain on the roof | no difference |
| Beside the smithy, 10:00 | -30.7 | -17.4 | hammer in its rhythm, quench, the drill yard, the quern far off | 45 s without one stroke |
| His own shift | -20.8 | -6.5 | seven strokes where he stands and the tub, the coin at -26, his master's word at -22 | strokes at the world's origin, unheard; the coin at -12.8 |
| Ride: whistle, gallop, walk | -27.7, -30.2, -30.4 | -12.7 | hooves by ground, the mare's breath, birds that flush | (not measured) |
| Outlaws at the crag, wolves | -24.2, -23.1 | -0.9, -4.2 | blows by weapon and by what they strike, his own voice, the fight's piece, no bird | no music; his voice 190 m off |
| Siege: the town, before the lines, the assault | -21.2, -23.9, -20.7 | 0.1 | siege bell, horn and drums from the camp, war piece; no bird sings | nothing of its own |
| Before the inn's door, 20:30 | -33.7 | -20.6 | the song and the guests through the wall | the shop's tune |
| Inn: the passage where he comes in, the common room | -35.2, -27.5 | -7 | dry air and the lute round the corner; inside the guests, by how many are there | two beds, a meadow with day birds |
| Vault: where he comes in, the hall | -35.8, -25.0 | -9.4 | drips and torches, his steps on stone, one piece of music, goblins at dice | **-14.7: two musics and a sunny meadow over all of it; his steps and blows unheard** |
| Barrow: its mouth, below | -33.2, -34.9 | -20 | the mouth breathes; crypt air, something far off | `amb_crypt` |

| Country (11:00, clear) | LUFS | What it has of its own |
| --- | --- | --- |
| birch_hills | -37.1 | wind in leaf, tits, a twig |
| highland_moor | -32.9 | wind in rock and grass, grouse, curlew |
| mixed_forest | -39.1 | jay, thrush, chiffchaff |
| pine_upland | -36.6 | wind in needles, chiffchaff |
| temperate_meadow | -37.9 | grass, finches, grasshoppers, bees |
| witchwood | -35.6 | bare wind, raven, a bough, whispers |

The other 31 are held by the recipes' own tests (`test_places_voice`, `test_place_sounds.py`: no two alike, night is not day), not by a recording: this seed's country has only six.

In every scene of every run: no click (`play_sheet.py`, with a planted one that is found), never two musics but for the 0.2 s of a cut, no sound made in the frame that asked for it (three files were still read there: two in the inn, one in the Vault, under 1 ms each but for the old `inn_theme`), no caption without its sound. The assault's 0.1 dB is the wave between two samples under the limiter at -1; the limiter now stands at -2 (not recorded again).

## Faults of the earlier versions
| | Then | Now |
| --- | --- | --- |
| 0 | the Vault's two musics and meadow | mended, `test_score_in_vault` |
| 1 | a burning house fills all 32 voices | mended |
| 2, 3 | weather and night silent, but captioned | sound; a caption only with its sound |
| 4, 6 | four music states without a file; a tune without a pause and with a gap at its joint | 32 pieces, minutes between them |
| 5 | one bed whatever the biome, hour and weather | mended |
| 7 | one step on wood in three is nothing | steps by ground and weight; the old files get a trim by table |
| 8 | 20 cues made in the frame that asks, 9 to 24 ms | none left |
| 9 | only the hero's feet are heard | everybody's within 15 m, five at once |
| 10, 11 | no hearth, forge or campfire; no siege | mended |
| 12 | the shift at the world's origin | mended |
| 13 | a bark 16 dB over the music | 11 dB over it, and the music gives way |
| 14 | voices spent on sounds out of reach | not begun when nobody would hear them |

## What it costs (4 shared cores, two other sessions beside it)
| | |
| --- | --- |
| A frame, all sound nodes, 300 frames on the green | 326 us on average, 99 in 100 under 1.6 ms, worst 2.1 ms (WorldSound with its layers: 299 us on average) |
| By part, 600 frames | places 188 us, people 278, music 68, mix 31, fires 21; the facts 366 us, five times a second |
| Memory in the valley, compressed | 17.3 MB: effects 10.3, loops 3.5, music 2.0, beds 0.3, players 1.2 |
| The barrow's door | sound 0.8 ms on the main thread (the door's save 1.7 s and its pages 0.25 s are not ours) |

## Not covered
- Weddings, funerals, council and court were tested with made-up inputs, not met in a recording. The assault had ten men.
- The Vault's taps of moths on lamps and mugs come 100 to 150 a minute, 8 dB and more under the bed: is that too busy? For the ear.
- Headless there is no camera wheel, no controller, no surround: panning was not looked at.

## Run it again
`REALM_WORLD_SOUND=1 godot --headless --path game --script res://tools/audio/heard_session.gd -- scen=day rec=1 out=DIR`, then `python3 tools/audio_synth/play_sheet.py DIR`. `scen`: day night weather forge inn barrow ride fight cost; `scen=siege seed=3`; `scen=vault --player-session`; `REALM_REGION=1` with `scen=biomes`; without the valley beds menu housefire.
