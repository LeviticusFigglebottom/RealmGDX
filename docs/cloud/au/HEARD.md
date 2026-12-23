# What a player hears today

Second version, 2026-12-23, lane "heard" on `claude/one` 533491564. Nobody has listened. **[m]** = measured by `HeardGauge` in a headless run, **[c]** = read in the code. More runs follow; the scenes not run yet are marked so.
Levels are LUFS at the listener's place with the default sliders (music 0.7, ambience 0.8): file loudness, volume, distance and buses; without echo, filters and masking. Loudness and joints of the files themselves: `OLD_LEVELS.md`.

## In short
1. Outdoors a player hears one bed, always the same one, day and night, in every weather and every biome, and little else. [m day; c rest]
2. In the village one tune (`shop_theme`, 130 s) runs without a pause at every hour, 9 dB above the bed. [m] Outside it there is no music at all. [m]
3. Rain, storm, blizzard, sandstorm, crickets, dawn birds: asked for by the game, made silent by it. The caption says rain and nothing rains. [c]
4. Nobody but the hero makes a step. No people, no tools, no hearth, no bell, no door in the valley. [c]
5. **In the Vault two musics play at once, all the time:** `dungeon_theme` (-25.9 LUFS) and a three-second procedural "wilderness" stem (-23.9), over a procedural meadow bed with songbirds (-21.3, the loudest thing down there). [m]
6. A fire in a house takes all 32 voices within 75 s and never gives them back. [m]

## By scene
| Scene | What sounds, file | LUFS | How often | Where there is nothing |
| --- | --- | --- | --- | --- |
| Title | `music/shop_theme.mp3` | -26.5 | without a pause | [m] |
| Green, 05:30 to 17:30 | `music/shop_theme.mp3` | -33.5 | without a pause | people, tools, bell, birds by the hour, hearths, doors [m] |
| | `amb/amb_temperate.mp3` | -42.2 | without a pause, the same at every hour | [m] |
| | cockerel, dog, hens, cat, mule | -40 to -59 | 2 to 6 a minute; up to 30 s with none | [m] |
| His steps on the green | `step_stone_1/3/2`, `step_grass` | -39 / -47 / -54, -23 | 170 a minute | one variant in three is 15 dB under the next; grass is 16 dB above the loudest stone [m] |
| | `bird_song_1..3` (NatureVoice) | -38 to -48 | 8 to 10 a minute, at 05:30 as at noon | dawn is no thicker than noon [m] |
| River by the mill | the bed, birds, and the river 7.6 m off (WaterVoice, made at start) | -42.2, -40, -49.6 | without a pause | the river lies 7 dB under the bed [m] |
| Wood's edge, outside the village | the bed, birds | -42.2, -40 | 12 a minute | leaves, wind, a woodpecker, any other life [m] |
| Green at 20:30, 23:30, 03:00 | the same tune | -33.5 | without a pause, all night | crickets: asked for, muted, and captioned [m] |
| | the same bed | -42.2 | without a pause | |
| | moth, mule, one far wolf (-66, lost) | -54 to -59 | 0 to 4 a minute; 32 s with none | owl, watch, inn from outside [m] |
| Rain, storm, snow, blizzard, sandstorm on the green | the same tune and bed, dogs and cocks as on a clear day | | | rain, thunder, wind, snow, sand: nothing at all [m] |
| Storm, under the smithy's roof | the same again, no quieter and no duller | | | roof [m] |
| Beside the smithy, ten in the morning | tune, bed, birds | | | 45 s without one hammer stroke [m] |
| His own shift at the forge (E) | coin -12.8, his master's gibberish voice -16.9 | | once | `anvil_hit` is played at the world's origin, 33 m off and out of reach: he hammers and hears nothing [m] |
| Inn, where he comes in, 20:30 | `inn_theme` | -27.9 | without a pause | talk: nobody speaks, no murmur, though `talk_murmur` is on disk [m] |
| | hearth layer (procedural, everywhere alike) | -26.7 | without a pause | |
| | meadow bed and daylight birds (procedural), indoors, at night | -28.1, -39.2 | without a pause | |
| | `amb_tunnel`, not `amb_inn` until he walks in | -40.5 | without a pause | |
| | moth on a lamp | -40, -57 | 68 a minute | |
| | people's steps: cloth (made) -24.7, wood -35 | | 90 a minute | `step_wood_3` is silent, one in three |
| Vault, where he comes in | see 5 above; `amb_hall` -25.6; torches, drips, dice, mugs, a cheer | -30 to -65 | 180 a minute, 24 voices on average | |
| Barrow, ride, fight, siege, country by biome | runs under way | | | |

## Which bed a biome would have
The harness asked for each of the 37 [m]; in play only the start's biome is ever asked for (`set_biome_ambience` has four callers in LivingValley: the start, a new hamlet, the barrow's door down and up; none when he walks into another biome) [c].

| Bed (-15 dB) | LUFS | Biomes |
| --- | --- | --- |
| amb_temperate | -40.3 | temperate_meadow, mixed_forest, deepwood, birch_hills, blossom_vale, chalk_downs |
| amb_highland | -39.1 | pine_upland, highland_moor, alpine, karst |
| amb_wetland | -38.4 | lakeland, fen, river_delta |
| amb_dark | -42.0 | witchwood, blighted_land, necropolis_plain, warscar |
| amb_coastal | -40.0 | salt_marsh, coastal_cliffs, archipelago |
| amb_cold | -41.3 | glacier, taiga, tundra |
| amb_arid | -39.7 | redrock_canyon, badlands, steppe |
| amb_hot | -40.2 | savanna, desert_dunes, oasis |
| amb_volcanic | -41.3 | ashlands, obsidian_fields |
| amb_arcane | -39.8 | fungal_forest, crystal_barrens, skyshard_reach |
| amb_tropical | -38.5 | mangrove, jungle |
| amb_tunnel | -47.6 | underdeep |

## Faults and gaps, the worst first
| | What | Where | How known |
| --- | --- | --- | --- |
| 0 | **The Vault plays two musics and a sunny meadow.** Its own DungeonAudio plays `dungeon_theme` and `amb_hall`; the world HUD it mounts gets a context without "dungeon" and is not muted as in the valley, so it adds the wilderness stem, `meadow_breeze_birds` and day birds. The inn has the same meadow and birds, but switches one music off (`music_on = false`) | `dungeon_world_hud.gd` mount, `inn_evening.gd` 2071 | [m] |
| 1 | **A burning house fills the pool.** `matter_fire_spread` is a loop; the bridge starts a new one every 2.4 s and nothing stops them. 31 still ran 20 s after the fire was out; every other effect then steals from them. Reached where MatterWatch is attached: the inn. | `world_audio_bridge.gd` tick (3), `sound_bank.gd` play_3d | [m] `scen=housefire` |
| 2 | Weather and night make no sound: seven layers asked for, all muted by `suppress_procedural_audio_in_live_play` | `living_valley.gd` 1423, 1431 | [m] |
| 3 | Captions tell of rain, thunder, crickets and birdsong that nobody can hear | `spatial_acoustics_director.gd` `_evaluate_environmental_captions` | [m] five of them |
| 4 | Four of seven music states have no file and are muted: wilderness, dungeon, fight, victory. So the road, the barrow and every fight are without music, and a blow struck on the green cuts the tune off | `adaptive_music.gd` STUDIO_STATE_CUES | [m] wilderness; [c] rest |
| 5 | The bed never changes with the biome, the hour or the weather | see above | [m] hours; [c] biome |
| 6 | `shop_theme` never pauses and has 0.77 s of silence at its joint; `dungeon_theme`, `inn_theme` and `chapel_theme` fade out and begin again loud (57, 22 and 20 dB from one half second to the other) | played over the joint by Godot's own decoder | [m] |
| 7 | One step on wood in three is nothing: `step_wood_3` peaks at -52.7 dB; `step_stone_2` lies 15 dB under `step_stone_1`; `step_grass` 26 dB above `step_dirt_1` | files, see `OLD_LEVELS.md` | [m] |
| 8 | 20 cues have no file and are made in the frame that wants them, 9 to 17 ms each: splash, dive, surfacing, landing on grass, dirt, mud, metal, cloth; steps on mud, metal, cloth, glass; the skeleton's cries | `sound_bank.gd` resolve_stream_info | [m] |
| 9 | Steps, hurt and death only for the hero: `attach_actor` is called for him alone in the valley. Villagers, travellers, outlaws and soldiers walk without a sound | `living_valley.gd` 1718 | [c] |
| 10 | No fire is heard in the valley: hearth, forge, torch, campfire have files (`fire_*`) that only the Vault and the inn use | no caller | [c] |
| 11 | The siege's camp, the host and the assault have no sound of their own | `valley_siege.gd`, `valley_war_band.gd` | [c] |
| 12 | The work shifts' sounds (`play_sfx` without a place) are played at Vector3.ZERO: the anvil, and by the same line the coin, the saw and the scythe. The coin at the forge is a second, from the HUD | `valley_surfaces.gd` 562, 627, 645, 672, 686 | [m] anvil; [c] rest |
| 13 | The gibberish voice of a bark (-16.9) is 16 dB over the music and is made on the main thread | `sound_bank.gd` _on_material_bark_voiced | [m] |
| 14 | Voices spent on sounds out of reach: a mule called 60 m off | `creature_voices.gd` | [m] |

Correction to STATUS_AU: the **biome beds** have no gap at their joint. The MP3s carry the encoder's padding note and Godot cuts it: played over the joint, none dips by more than 9 dB for 4 ms. A joint is heard in `amb_tunnel` (step 18 times the usual), `amb_hall` (9), `rat_nest` (108 ms hole) and the four themes.

## What headless hides, and what was done about it
Master is muted by every check: left out. The bank's cooldown (0.14 s a cue) is off: switched on. In the first weather run the birds sang on in the storm: in play they stop (`GroundCarpet.calm` under 0.25: rain, snow, storm); the harness now does the same, and the rows above leave those birds out. WaterVoice and NatureVoice come only with the visuals: made by the harness as ValleyWorld makes them. The title's tune is not made: made with the same call. A bolt's own sound where it lands is left out headless and sounds in play [c].

## Cost today
| What | Measured on this machine (4 cores shared) |
| --- | --- |
| Memory, as MP3 bytes | effects 1.61 MB, loops 2.15, beds 6.80, themes 9.46; animals 1.66 and horses 0.19 beside them |
| First use on the main thread | a bed 0.8 ms (worst 0.9), a theme 6.2 (8.2), an effect 0.24; animals and horses are never warmed, 0.3 ms each at their first call |
| Made on the main thread | the 20 cues of fault 8: 11.6 ms in the middle, 17.2 at worst, 251 ms together |
| `DungeonAudio.setup` | 79 ms with nothing loaded (the Vault does not prefetch), 2.3 ms after `prefetch` (the inn does) |
| Frame cost of the audio nodes, the doors | next version |

## Run it again
`REALM_WORLD_SOUND=1 godot --headless --path game --script res://tools/audio/heard_session.gd -- scen=day out=DIR` (branch `claude/cloud-au-heard`); `scen`: day night weather forge inn barrow vault ride fight siege biomes cost, and without the valley beds menu housefire. `rec=1` records the mixer beside it when `world_recorder.gd` (mix lane) is merged.
