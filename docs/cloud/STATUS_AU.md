# STATUS AU: sound and music

Base: `origin/claude/one` 533491564. Nobody here can hear: everything is measured, nothing is called good.

## Now
| Part | Branch | Commit | State | Gates | What the PC must hear or look at |
| --- | --- | --- | --- | --- | --- |
| Common ground: SoundFacts, WorldSound, au_kit | `claude/cloud-au-base` | pushed | works in the real valley | test_world_sound 9/0, audio_audit 20, kit 6 | - |
| 1 What is heard today | `claude/cloud-au-heard` | 41f16efa3 | first HEARD.md out, more scenes running | test_heard_gauge 18/0 | - |
| 2 Places | `claude/cloud-au-places` | 48780db15 | 314 files, 11.4 MB; work going on | test_places_voice 29/0 | sheets to come |
| 3 People and events; SP's A64 (surface cues 26 of 26) | `claude/cloud-au-people` | f65bc3a03 | done; not heard; weddings, funerals, council, real battles only with made-up inputs | test_people_voice 84/0, sounds 14, audio_audit 21, older suites green, live valley 0 SCRIPT ERROR | `au/sheets/people/`: steps, blows, doors_and_tools, bells_horns_crowds, surfaces_breaking_burning |
| 4 Music: 32 pieces from one motif, ten peoples, tavern players | `claude/cloud-au-music` | 64caa69c6 | done; not heard; fight, death, feast, council not yet met in the live valley | test_score_voice 79/0, score_in_inn 8/0, music tests 128, m14 235/0 | `au/sheets/music/` 1 to 6; in play: does a cut into a fight click, are the pauses right |
| 5 Mix: room for speech and danger, limiter, voices, walls; recorder of the mixer's output | `claude/cloud-au-mix` | on claude/one ad69750d3 | first version, runs in the valley | test_mix_desk 24/0 (2.7 us a frame), the four older audio suites 0 failed, level_audit, op_lint, signal_fit, bus and public lint clean | nothing alone: its sheet comes with the other lanes |
| Moments of the dungeon kinds (inbox 00:50) | `claude/cloud-au-moments` | 4784bbc17 | 13 cues made; not yet played in the game's own moment | level_audit 13/0, audio_audit tests green | `au/sheets/moments.ogg`, 1:27; seconds in `moments.md` |
| **All of it joined** | `claude/cloud-au-all` | growing | trial join on the way to READY | on the join so far: 13 suites 0 failed, level_audit 1049/0 | to come |

### To the dungeons lane: how to take the thirteen
`claude/cloud-au-moments` sits on `claude/one` + the mix lane. LivingValley takes in `game/audio/moment_sounds.json`, so the base names `stone_drop` and `rubble_pull` pick a variant. Made at their true pitch and loudness, so the rows become:
mine `"warn": ["gallery_groan", 1.0, 0.0], "fall": ["gallery_fall", 1.0, 0.0], "stone": ["stone_drop", 1.0, 0.0], "dig": ["rubble_pull", 1.0, 0.0]`; barrow `"warn": ["crew_lift", 1.0, 0.0], "rise": ["crew_over", 1.0, 0.0]`; cove `"warn": ["tide_turn", 1.0, 0.0], "rise": ["tide_rise", 1.0, 0.0], "creak": ["hull_lift", 1.0, 0.0]`.
Two things on your branch: test MO1 knows only `sounds.json`; let it read `moment_sounds.json` as well, and a base name without its number. And SiteStage hands the cue straight to the bank: a name without a file is then made by ProceduralFoley on the main thread, it does not fall back to the borrowed cue by itself.
**Second batch (inbox 07:15 UTC): all fifteen are on `claude/cloud-au-all` d24c45fd2**, with exactly the names asked for, level_audit 15/0, sheet `au/sheets/moments_2.ogg` (0:42). Every row 1.0, 0 dB; `wick_out` by its base name picks a variant. `men_called` needs nothing else beside it: the answer from the next room is in the file. The torch in the hand: send the rows when `claude/prod-light` stands.

## Found on the first reading (code, not yet a run)
- In play the rain, storm, blizzard, sandstorm, crickets and dawn chorus layers are made and then muted (`suppress_procedural_audio_in_live_play = true`, set by LivingValley). Rain and storm make no sound.
- One bed a biome family plays day and night, in every weather, at the same loudness.
- (Corrected by measurement: the biome beds, though MP3, have no gap at their joint; Godot cuts the encoder's padding. A joint is heard in amb_tunnel, amb_hall, rat_nest and the four themes. See `au/HEARD.md`.)

## The owner decides
Nothing yet.

## Log
- 2026-12-23 05:25 UTC: started; brief, plan and inbox read; toolchain building.
- 05:40 UTC: toolchain built without errors. The older 252 sounds measured (`au/OLD_LEVELS.md`): 52 outside the plan, among them loops with a jump of 11 to 24 dB at the joint (snore, goblin_prayer, fire_torch, talk_murmur). First recording from the real valley's mixer: the village at noon -36 dB RMS, **rain in the open -45 dB**: rain is silent today, confirmed by measurement.
- 05:58 UTC: inbox of 00:50 ET read; the thirteen sounds made and pushed. Mix: a loop begun in the pool now ends by itself (a burning house took all 32 players within 75 s, `au/HEARD.md` fault 1).
- 07:00 UTC: music and people have reported; the join of all lanes is being tested. 1,049 made sounds, 30.6 MB, none outside the plan of loudness.
- 07:10 UTC (container clock): second batch of moments made. The inn and the Vault have the people's layer and the mix as well (test_score_in_inn 10/0, test_vault_fight 19/0 with and without).
- 10:05 UTC: a new session takes over from `claude/cloud-au-all` 08c8bc632 (the last push was 07:25). Toolchain building. Next: the gates on the joined branch, HEARD.md a third time on the joined line (barrow, ride, fight, siege, biomes, cost), a walk with closed eyes from the real mixer.
