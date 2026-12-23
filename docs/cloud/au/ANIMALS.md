# The animal calls of the open country, judged

For the creatures lane, 2026-12-23. The files: `claude/prod-roost-beast` 9ed0ead78. Mended: `claude/cloud-au-creatures` e690ff051, on top of it.
**Nobody has listened.** Judged by pitch, pulses, length and spectrum against what I know of the animal; there was no recording to compare with. "Fits" means only: nothing measured speaks against it. The ear decides.

**What gave most of them away:** the echo baked into the file. It is a comb's, and it held the last pitch: after a chirp or a hoot a thin tone stood still for 0.25 to more than 1 s. No animal does that, and out of doors the game adds the place's own echo. Taken down in 18 files; the tail from -14 to -32 dB is now 30 to 300 ms.

| Cue | Measured | Taken for it? | What gives it away; what was done |
| --- | --- | --- | --- |
| toad_trill | 290 to 320 Hz, 20 pulses a second | **no**: a door, or a large frog | a toad's trill stands at 1.1 to 1.8 kHz. Made again: 1.2 and 1.3 kHz, 35 and 38 a second |
| owl_hoot | 342 and 313 Hz, level within 1 to 2 % | nearly (an eagle owl) | held level it is a flute. Made again: swells up and sinks by a fifth of its pitch |
| monkey_howl | 400 to 830 Hz, clean harmonics | a gibbon, not a howler | made again rougher and with more breath; still the least sure of all |
| otter_chirp | 2.9 to 3.4 kHz, 0.17 s | fits | rang. An otter's whistle may well lie higher, 4 kHz and above: not changed, I am not sure |
| frog_croak | 630 to 760 Hz, 4 to 5 a second | fits | rang |
| coyote_yip | yaps, then a howl of 600 to 1000 Hz with a break | fits | rang |
| gull_cry | 1.3 kHz falling to 0.9, two a second | fits | rang |
| hawk_cry | 2.9 falling to 2.5 kHz, 1 s | fits | rang |
| swan_call | 470 to 560 Hz, two notes | fits | rang |
| tapir_whistle | 2.5 to 3.0 kHz, one thin note | fits | rang |
| parrot_squawk | 1.1 to 1.5 kHz, harsh, three | fits | rang |
| seal_bark, seal_growl | 212 to 230 Hz, 2.2 a second; 105 Hz | fits | - |
| snake_rattle | 62 strokes a second, centre 5.7 kHz | fits | begins and ends very evenly |
| adder_hiss | 0.9 s out, a short one in, out | fits | - |
| camel_groan | 112 to 125 Hz, gargled 16 times a second | fits | the gargle keeps time too well: let it wander by a tenth |
| musk_ox_roar | 62 to 68 Hz, 24 pulses a second | fits | the same |
| elephant_rumble | 29 to 31 Hz, most of it heard at 130 | fits | high for a grown bull; small loudspeakers need it so |
| elephant_trumpet | 455 to 626 Hz, then a snort | fits | - |
| marten_chatter, squirrel_chatter | nine and eight barks, then a whine | fits | both built alike: chatter, pause, whine. Heard one after the other they are one animal in two sizes |
| jaguar_saw | six strokes at 2.4 a second, out and in | fits | - |
| swan_hiss, hedgehog_snuffle | breath; nine snuffles | fits | - |
| step_shell, shell_tick | dry ticks at 4 to 6 kHz | fits | not told from a beetle by ear, nor need they be |

Levels: `voice_levels.py` run after it, `--check` agrees. Before and after: `sheets/animals_again.ogg`.

On the way: `test_audio_audit` was red on `claude/prod-roost-beast` (the pinned count of creature sounds stood at 86, there are 125); the pin is raised on the same branch. `voice_levels.py` writes the whole table in a long form: only the twelve numbers were taken over, so the lane may want to mend the writer.
