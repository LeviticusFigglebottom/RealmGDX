# What ought to sound and did not (29 December)

By reading both ends of every call on `claude/cloud-z-r29` 72b32358a7, and by headless tests. Nobody has listened. Every row of every
list of sounds has its file and every file its row (1575 and 1575): **no event called a file that is missing; the events were not passed on,
or passed on by a name that no list knows** (then the sound is made by formula on the main thread).

Cured rows stand on `claude/cloud-au-r29`, with sounds that were there already. Those marked *t* are held by a test (`test_told_sounds`, `test_line_climb`, `test_puzzle_sounds`, `test_places_voice`), of the sound itself; the rest are by reading only.

## Cured, by weight for a player
| Event | What was wrong | Now |
| --- | --- | --- |
| Beasts of a dungeon's halls: seeing him, winding up, hurt, dying *t* | the director listened to the barrow's beasts or the wilds', never a site's, and with one lair in the land not even the barrow's | both, by where he stands |
| Locks, keys, barred doors, secret walls, traps made safe in a site *t* | only a line of text | `site.*` of `deeds.json` |
| Ladders and ropes: each hold, the slide *t* | nobody said it; our commit of 23 December was never taken in | taken in |
| Puzzles worked by hand *t* | heard, but by stand-ins (darts as a sword's swing) | their own sounds; our commit of 23 December |
| Torch and lantern: lit, burning, put out *t* | no call | `light.*`; the flame goes on as a loop |
| Three lands, three dungeon kinds (order 2) *t* | sounded like the meadow and like a cave | own recipes, sheet `sheets/places/10_late_places.ogg` |
| Blows between others: his band, a battle's soldiers *t* | no call | within 26 m, one in 0.14 s at most |
| A foe's arrow that misses | only the hero's were watched | earth, stone, wood as his own |
| An archer's shot *t* | heard as a blade's swing | a string let go |
| A man who reels under a blow *t* | the row lay in the data, nobody read it | he cries out |
| Skeletons, rats, bats *t* | no voice in their data | bones, rat, bat |
| The alarm-bell trap | the text told of a bell, none rang | it rings, heard to 60 m |
| A deer, boar or hare that falls *t* | silent | its cry (three made cues, one never used before) |
| Kneeling *t*; things taken up or set down; a draught, a bandage; water, stew, ale; his own door; a knock | no call | each has one |
| His own field: the hoe, the pails *t*, the scythe; the molten floor's burn; a bow from a held post | no call | in the rhythm of the work; a flare; a string |
| The buttons of the main menu; the inn's refusal *t* | a name without a file, made by formula in the frame | the pages' click |

## Not cured, by weight
| Event | Why not here |
| --- | --- |
| The staged moments of dungeon rooms (`moments.json`, 20 kinds) | the moments themselves are not in this base; sounds and calls lie ready on `claude/cloud-au-calls-moments`. DUNGEONS look at them |
| Bosses' announced tells (`db_boss_live.gd:1190`) | nobody listens to `cue`; about 80 names in `boss_text.json` have no sound. Needs a table by the ear of whoever made the bosses. Their blows are heard |
| The bell for a dead townsman | `WorldSound.tell("death")` is called only from the wayside; the right moment is for the people lane to choose |
| Drawing or changing a weapon | a click of the pages; nothing that we have fits |
| Whistling for the horse; whetting an edge | no sound was ever made |
| The pick in the quarry, dressing a carcass | no sound of ours fits a pick in stone by hand; the knife has none |
| Birds of the open country in the air (gulls, kites, owls, parrots, herons) | mute as bodies; the land's bed sings of the same kinds, so a second voice is a question of measure |
| Thrown from the saddle, getting down; eating | small; `horse_throws` and `rider_thrown` wait with the horse's calls on `claude/cloud-au-calls-horse-2` |
| A song called for at another town's inn | the singers do not know which (N's letter of 25 December) |
| `sleep_chime`, `fine_horn` | heard, but made by formula in the frame that asks |
| Mammoths | no voice in their data; not checked whether they fight |
| Steps of foes | not looked into |

`tools/audio_synth/voice_levels.py --check` stops with a division by zero on calls with `"n": 0`; it did before us and stands in no gate.

## Counted in play
A bout in the real valley, headless with the sound on (`REALM_WORLD_SOUND=1`, `heard_session.gd scen=fight`), 0 SCRIPT ERROR: one parry, two
clangs of a shield, 16 swings, 17 blows by what they struck, three bow strings, five cries of pain. So parry, block and guard are heard
by a player (order 1).
