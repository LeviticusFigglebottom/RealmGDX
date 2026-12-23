# The ledger's sound and music rows: what stands, what is lacking, in which order

Lane AU, helper `claude/cloud-au-voices`, 23 December 2026. Read against `aaa901c23` (claude/one with all of AU's sound work).
"Done here" means: code, sound and a test are in this branch. Nobody in this lane can hear, so no row is **met** by us: a
person's ears close it. The last column is what is left for this branch.

| Order | Row | Asks | State read in the code | Proof | Left to do here |
| --- | --- | --- | --- | --- | --- |
| 1 | A66 | short culture-flavoured voice under a bark | **partly.** 36 throats babble in a small group (`people_voice.gd _someone_speaks`), one people's sound for all, a throat drawn by number whatever the person's sex or age. A bark with words (`AmbientBarkGate.say`, the inn's `bark_shown`) is silent. Seven shop and guard lines are made by formula **in the frame that asks** (`sound_bank.gd _on_material_bark_voiced`, 20 to 35 ms) | `test_people_voice` holds the old babble | voices by people, sex, age and mood, made beforehand; under every bark; the formula off the main thread |
| 2 | A67 | layered stems by people and biome; intensity by combat, danger, festival, dark; ballads sung in taverns | **partly.** Pieces by people (10 towns) and by event (17 states), changes at beat, bar or phrase, a drum layer for the battle. Lacking: a fight is one loudness whether one wolf or five men; no hint of danger before the blow; nobody sings; other towns' inns have no player; one `wild` piece for all lands | `test_score_voice` 79, `score_in_inn` 8 | ballads by people with a sung line; players in every town's inn; fight in layers by danger; silence when hunted |
| 3 | V32 | a bed of its own by biome, hour and season | **partly.** 37 recipes of their own, no two alike (test, planted fault), 36 change between noon and night. **Season: 15 lands barely change, 8 of them not at all** (desert, glacier, ashlands, obsidian, crystal, skyshard, necropolis, underdeep); the fungal forest has no hour in its bed and calls to speak of | `test_place_sounds.py`, `test_places_voice` 29 | season and hour as data for those lands; a gauge over 37 x 4 seasons x 4 hours |
| 4 | G026 | a song in the inn about something that happened | **partly.** The songs' words exist (`StoryEngine.songs`, lane MQ) and are read on a card at the singer; he plays an instrumental | `valley_stories.gd:389` | the tune is a ballad with a voice; the newest song's words are shown under it, a line at a time |
| 5 | G089 | a blow is felt (its sound) | **done here** for the sound: 12 struck materials x 3 weapons x 3 takes, weight layer, body's fall, hurt voices, arrows | `test_people_voice` (blows), `au/sheets/people` | - (hit-stop and picture: weapons) |
| 6 | V184 | music by place and event | **done here:** home, road, dread, council, war, death and 11 more | `test_score_voice`, `docs/MUSIC.md` | - ; the lead names six by ear |
| 7 | A64 | material to sound: step, impact, break, burn, splash | **done here:** 13 grounds x 3 weights, 12 struck, breaks, burns, 26 of 26 surface cues | `test_people_voice`, `level_audit` | - |
| 8 | A65 | beds by day, night, weather; bells and anvil from their place; voice cap | **done here:** `places_voice`, bells with delay through the air from the belfry, tools at the hands, 24 voices by weight | `test_places_voice`, `test_people_voice`, `test_mix_desk` | - |
| 9 | V185 | each place and event heard as itself | **done here** for what the game calls; weddings, burials and councils were heard only with made-up inputs | `HEARD.md`, `test_heard_gauge` | - |
| 10 | G157 | sound has an owner and works | **done here** as far as numbers go | `STATUS_AU.md` | - |

## Rows of others that touch sound
| Row | Whose | What sound has and what it lacks |
| --- | --- | --- |
| A46 dogs bark at intruders | creatures | `dog_bark_1..3`, `dog_whine_1`, `dog_yelp_1` are there; nobody calls them for a thief. One line: `sound_bank.play_3d(&"dog_bark", dog_pos)` where the dog sees him |
| A75 captions with speaker and direction | T | sounds: speaker-less, with direction ("a horn to the north"). Spoken lines: speaker, no direction. The way exists: `PeopleVoice.way_to(at)` |
| A108 performing | N | the hero's hour on the barrel makes no music. `ScorePlayers.add(key, look)` with `{pos, plays}` gives it: one line at the set's begin, `drop(key)` at its end |
| A59 the sick cough | N | `cough` exists; no caller for a sick resident |
| P34 barks for guard, weather, quirk | X | any new line is voiced by itself once A66 stands |
| A90 credits, section 5 "Audio" | T | it says no audio is bundled. True text: "Sounds and music under `game/audio` with a `generator` in their manifest are made by this repository's scripts (`tools/audio_synth`, `tools/music_synth`) and contain no recording. The older files listed in `game/audio/sounds.json` came with the reference build." |

## Decisions, with their reasons
- **A voice is a throat and takes.** One file holds one throat's phrases with silence between; the game plays from a place in
  it. Some hundred phrases a people cost seven files, and only the people of the place are loaded.
- **Barks sound on the Voice bus** (its slider exists; a new one would need lane T's settings page), but the mix desk is told
  that it is no speech to the player: music and birds do not duck for a mutter.
- **Never over speech:** while a talk is open nobody mutters, and a mutter that has begun fades when one opens.
- **No words are claimed.** Syllables follow each people's own names in sound and measure, so that none can be taken for a word.
