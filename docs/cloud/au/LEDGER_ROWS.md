# The ledger's sound and music rows: what stands, what is lacking, in which order

Lane AU, helper `claude/cloud-au-voices`, 23 December 2026. Read against `aaa901c23` (claude/one with all of AU's sound work).
"Done here" means: code, sound and a test are in this branch. Nobody in this lane can hear, so no row is **met** by us: a
person's ears close it. The last column is what is left for this branch.

| Order | Row | Asks | State now | Proof | What a person's ears have to say |
| --- | --- | --- | --- | --- | --- |
| 1 | A66 | short culture-flavoured voice under a bark | **done here.** Eleven peoples, nine throats each (three men, three women, old man, old woman, child), fifteen phrases a throat in six moods. Under every bark of the valley's gate, the inn, companions, war band and outlaws, and as small talk where people stand together. Before: one babble for all peoples, a throat by number whatever the person's sex or age, barks silent, seven lines made by formula in the frame that asked | `test_folk_voices` 38, `test_voices.py` 20, `live_voices` in the real valley; sheets `voices/peoples`, `voices/persons` | are three peoples told apart; is one of them comic; keep or cut |
| 2 | A67 | layered stems by people and biome; intensity by combat, danger, festival, dark; ballads sung in taverns | **done here.** A ballad of every people with a voice that sings its notes on its own syllables; an evening player in every settlement's inn (before: only the Flagon); the fight in three layers by peril, at bar lines; music leaves off at its phrase when something hunts near; the wild of eight kinds of country. Dark and festival stood already (`dread`, `feast`) | `test_score_voice` 145, `test_music_synth.py`; sheets `music/7_ballads`, `8_fight_by_peril`, `9_lands` | is it a person who sings; does the third layer drive without only being loud |
| 3 | V32 | a bed of its own by biome, hour and season | **done here.** 37 lands, each with its hours and its year, held by a gauge. Before: 15 lands barely changed with the season, 8 of them not at all | `test_every_land_has_its_hours_and_its_year` (37 lands, planted fault), `BEDS.md` (the table), sheet `places/9_year` | three lands at two hours and in two seasons |
| 4 | G026 | a song in the inn about something that happened | **our half done.** The singer sings a ballad; the newest of the world's songs (`StoryEngine.songs`, lane MQ) are shown under his name, one a sung line, where no wall is between. In a young world there are none, and nothing is shown | `test_score_voice` (words under the voice) | QA ends one story, then stands before the singer on the green |
| 5 | G089 | a blow is felt (its sound) | stood already: 12 struck materials x 3 weapons x 3 takes, weight layer, the fall, hurt voices, arrows | `test_people_voice` 87 | six blows in both views |
| 6 | V184 | music by place and event | stood already: home, road, dread, council, war, death and 12 more | `test_score_voice` | the lead names six by ear |
| 7 | A64 | material to sound: step, impact, break, burn, splash | stood already: 13 grounds x 3 weights, 12 struck, breaks, burns, 26 of 26 surface cues | `test_people_voice`, `level_audit` | steps, blows and fire on 12 materials |
| 8 | A65 | beds by day, night, weather; bells and anvil from their place; voice cap | stood already: bells with their way through the air from the belfry, tools at the hands, 24 voices by weight | `test_places_voice` 35, `test_mix_desk` 26 | noon and night in village, wood, river |
| 9 | V185 | each place and event heard as itself | stood already for what the game calls; weddings, burials and councils were heard only with made-up inputs | `HEARD.md`, `test_heard_gauge` | ten places and events |
| 10 | G157 | sound has an owner and works | stood already as far as numbers go | `STATUS_AU.md` | the first hour with sound on |

## Rows of others that touch sound
| Row | Whose | What sound has and what it lacks |
| --- | --- | --- |
| A46 dogs bark at intruders | creatures | `dog_bark_1..3`, `dog_whine_1`, `dog_yelp_1` are there; nobody calls them for a thief. One line: `sound_bank.play_3d(&"dog_bark", dog_pos)` where the dog sees him |
| A75 captions with speaker and direction | T | sounds: speaker-less, with direction ("a horn to the north"). Spoken lines: speaker, no direction. The way exists: `PeopleVoice.way_to(at)` |
| A108 performing | N | the hero's hour on the barrel makes no music. `ScorePlayers.add(key, look)` with `{pos, plays}` gives it: one line at the set's begin, `drop(key)` at its end |
| A59 the sick cough | N | `cough` exists; no caller for a sick resident |
| P34 barks for guard, weather, quirk | X | any new line is voiced by itself once A66 stands |
| A90 credits, section 5 "Audio" | T | it says no audio is bundled. True text: "Sounds and music under `game/audio` with a `generator` in their manifest are made by this repository's scripts (`tools/audio_synth`, `tools/music_synth`) and contain no recording. The older files listed in `game/audio/sounds.json` came with the reference build." |

## Not built, and why
- **Voices in a conversation.** The card of a talk stays silent: the order says never over real speech to the player, and a mutter under words he reads is a decision of its own.
- **Laughter** keeps the old six takes of nobody in particular.
- **The crowd loops** (ten people and more) are still one people's; at that number no syllable stands out.

## Decisions, with their reasons
- **A voice is a throat and takes.** One file holds one throat's phrases with silence between; the game plays from a place in
  it. Some hundred phrases a people cost seven files, and only the people of the place are loaded.
- **Barks sound on the Voice bus** (its slider exists; a new one would need lane T's settings page), but the mix desk is told
  that it is no speech to the player: music and birds do not duck for a mutter.
- **Never over speech:** while a talk is open nobody mutters, and a mutter that has begun fades when one opens.
- **No words are claimed.** Syllables follow each people's own names in sound and measure, so that none can be taken for a word.

## What it costs
A mutter begins in about 0.8 ms (as any Ogg file does here), the voices' frame 0.6 us, 11 us median in the live valley. One people in memory
552 KiB, two at most. On disk: voices 6.3 MB, ballads 5.5 MB, wild of the lands 3.5 MB, the fight's layers 0.4 MB. Shared machine, not the PC.
