# STATUS AU: sound and music

Base: `origin/claude/one` 533491564. Nobody here can hear: everything is measured, nothing is called good.

## Now
| Part | Branch | Commit | State | Gates | What the PC must hear or look at |
| --- | --- | --- | --- | --- | --- |
| Common ground: SoundFacts, WorldSound, au_kit | `claude/cloud-au-base` | first push | written, Godot test waits for the toolchain | audio_audit 20, kit 6 | nothing yet |
| 1 What is heard today | `claude/cloud-au-heard` | - | started | - | - |
| 2 Places | `claude/cloud-au-places` | - | started | - | - |
| 3 People and events | `claude/cloud-au-people` | - | started | - | - |
| 4 Music | `claude/cloud-au-music` | - | started | - | - |
| 5, 6 Mix and cost | `claude/cloud-au-mix` | - | after 1 to 4 have a first version | - | - |

## Found on the first reading (code, not yet a run)
- In play the rain, storm, blizzard, sandstorm, crickets and dawn chorus layers are made and then muted (`suppress_procedural_audio_in_live_play = true`, set by LivingValley). Rain and storm make no sound.
- One bed a biome family plays day and night, in every weather, at the same loudness.
- Beds are MP3: the encoder pads both ends, so a loop has a gap at its joint. New loops are Ogg.

## The owner decides
Nothing yet.

## Log
- 2026-12-23 05:25 UTC: started; brief, plan and inbox read; toolchain building.
