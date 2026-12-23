# STATUS AU: sound and music

Base: `origin/claude/one` 533491564. Nobody here can hear: everything is measured, nothing is called good.

## Now
| Part | Branch | Commit | State | Gates | What the PC must hear or look at |
| --- | --- | --- | --- | --- | --- |
| Common ground: SoundFacts, WorldSound, au_kit | `claude/cloud-au-base` | pushed | works in the real valley | test_world_sound 9/0, audio_audit 20, kit 6 | - |
| 1 What is heard today | `claude/cloud-au-heard` | - | started | - | - |
| 2 Places | `claude/cloud-au-places` | - | started | - | - |
| 3 People and events | `claude/cloud-au-people` | - | started | - | - |
| 4 Music | `claude/cloud-au-music` | - | started | - | - |
| 5 Mix: room for speech and danger, limiter, voices, walls; recorder of the mixer's output | `claude/cloud-au-mix` | on claude/one ad69750d3 | first version, runs in the valley | test_mix_desk 22/0 (2.7 us a frame), the four older audio suites 0 failed, level_audit, op_lint, signal_fit, bus and public lint clean | nothing alone: its sheet comes with the other lanes |

## Found on the first reading (code, not yet a run)
- In play the rain, storm, blizzard, sandstorm, crickets and dawn chorus layers are made and then muted (`suppress_procedural_audio_in_live_play = true`, set by LivingValley). Rain and storm make no sound.
- One bed a biome family plays day and night, in every weather, at the same loudness.
- (Corrected by measurement: the biome beds, though MP3, have no gap at their joint; Godot cuts the encoder's padding. A joint is heard in amb_tunnel, amb_hall, rat_nest and the four themes. See `au/HEARD.md`.)

## The owner decides
Nothing yet.

## Log
- 2026-12-23 05:25 UTC: started; brief, plan and inbox read; toolchain building.
- 05:40 UTC: toolchain built without errors. The older 252 sounds measured (`au/OLD_LEVELS.md`): 52 outside the plan, among them loops with a jump of 11 to 24 dB at the joint (snore, goblin_prayer, fire_torch, talk_murmur). First recording from the real valley's mixer: the village at noon -36 dB RMS, **rain in the open -45 dB**: rain is silent today, confirmed by measurement.
