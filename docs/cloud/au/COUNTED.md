# How many things sound at once (1 January, order of 11:00 UTC)

Ten minutes each through the game's own mixer, seed 11, on `claude/cloud-au-after` (SK's `cloud-sk-after` 662c16fbd1 and ours). Nobody here can hear: all is counted, nothing is called good.

**Near:** at a place within 10 m of his ear, beds and music aside. **A thing:** what sounds from one spot (1.5 m) from one body: a step and the gear on it, or a blow, its weight and the cry, are one thing. The lead's limit, more than five near ones at once, is counted both ways.

| | Belorgard, market day | the Flagon, evening | delve: Hollowbone Barrow, five rooms |
| --- | --- | --- | --- |
| looks, s | 2185, 609 | 2167, 604 | 2151, 600 |
| everything at once, with beds and music: mean / 95 of 100 / most | 7.5 / 10 / 13 | 7.2 / 10 / 13 | 3.5 / 6 / 10 |
| near sounds: mean / 95 of 100 / most | 1.3 / 3 / 6 | 1.3 / 3 / 6 | 0.5 / 3 / 7 |
| near things: mean / 95 of 100 / most | 1.2 / 3 / **5** | 1.3 / 3 / **5** | 0.4 / 1 / **3** |
| near things without himself | 0.8 / 2 / 4 | 1.0 / 3 / 4 | 0.1 / 1 / 2 |
| looks with more than five near sounds | 4 | 5 | 10 |
| looks with more than five near things | **0** | **0** | **0** |
| two pieces of music at once | 0 | 0 | not counted (the fight's layers are one score) |
| made-up voices without a body | 2 looks | 1 look | none |
| loudness, LUFS | -31.9 | -28.1 | -27.0 |
| clicks | 0 | 0 | 1 |

**No fault by things.** The looks with six or seven sounds: in town and inn two or three walkers whose steps fall in one quarter second, with the hearth and the murmur; in the barrow always one blow (swing, edge, weight, his cry, the foe's).

## Each with its body and its distance
Metres from him, 10 / 50 / 90 of 100. Body: somebody drawn, or a beast, within 2.2 m (a great beast 4 m) of it, or he himself.

| | market day | the Flagon | delve |
| --- | --- | --- | --- |
| voices | 100%, 2.4 / 5.6 / 7.8 | 100%, 3.9 / 5.4 / 7.2 | none |
| steps, his own too | 100%, 0.1 / 0.5 / 5.8 | 100%, 0.1 / 0.6 / 4.8 | 100%, 0.0 / 0.3 / 0.6 |
| work | 100%, 2.7 / 9.1 / 14.8 | 100%, 1.3 / 2.9 / 12.7 | none |
| beasts | 71%, 1.9 / 4.3 / 32.6 | 54%, 14.8 / 28.0 / 39.9 | 100%, 1.1 / 1.9 / 6.2 |
| hearth | 5.1 / 8.6 / 12.1 | 4.5 / 5.0 / 7.8 | none |
| bell | 75 / 80 / 88 | not struck | none |
| blows, cries, other | (UI only) | 100%, 4.7 / 7.1 / 9.1 | 65%, 0.1 / 0.9 / 1.8 |

- **Beasts without a body:** within 15 m it is only the village's two standing horses in Belorgard, whose voice hangs on their body (`HorseVoice`); the harness does not know them. The rest are far calls (fox, crow, cock).
- **The barrow's 65%:** foes' groans and weights. The harness looked for a body only for voices of beasts' names; the places are 1 to 1.7 m from him, in a fight. Not proved one by one.
- **The voices' three looks** are one murmur each that goes out while its people walk away (half a second, to -56 dB).

## Found and cured
| Found | Cure | Held by |
| --- | --- | --- |
| **He cried out twice at every blow he took:** with his own voice and with the common cry, half of the looks both at once (34 of 66) | who has a throat of his own is not given the common cry. Walked again, 3 minutes: his own 62 looks, the common one none | a row in `test_world_audio_bridge`; with the old line it is red |
| **Our gauge took files the bank reads by itself for -20 dB** | it finds them by name now. The estimates at the ear in `TOWNS.md` and `PLACES_WALKED.md` may be off for such sounds; counts of bodies and distances and the recordings are not touched | a row in `test_heard_gauge` |

## Left as it is
- **When he falls** two voices may sound as well: his own, and the common last cry, which has the fall of the body in it. Measured: `actor_humanoid_death` is half a second of a cry and then, at 0.6 s, the body on the ground. Without it his fall would be silent, so it stays; the cure would be a fall of its own, a new sound.
- **Just outside the Flagon's door** the tune is louder than in the hall (-21 against -26 dB): the lens stands behind him, in the open door, a metre and a half from the players. Right by the ear's place, odd by his. A rule for it would be a change of whose ear it is: the lead's word.
- Far falls are heard in all of Belorgard, at about -45 dB, 9 to 10 dB less inside the hall.
- The barrow is empty after about 100 s of these ten minutes; then it is air, chant and single stones. The king's hall is in `PLACES_WALKED.md`.
- **Not counted:** a city, a siege, rain on a market day, another delve, another country.

## To count it again
`town_walk.gd -- town=home day=market`, `town=inn`, and `place_walk.gd -- town=delve` (see `TOWNS.md`), then `python tools/audio_synth/town_report.py DIR --where --crowded 10`.
