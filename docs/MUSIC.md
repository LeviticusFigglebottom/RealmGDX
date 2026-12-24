# Music: written as data, played by our own instruments

A piece is a text (`data/music/scores/*.json`). `tools/music_synth` plays it with modelled instruments, the same samples
for the same seed, and writes `game/audio/music/sc_<id>.ogg` and `game/audio/score_sounds.json` (with every bar line in
milliseconds). In the game `game/audio/world/score_voice.gd` decides what sounds. Nothing is downloaded or sampled.

    python3 tools/music_synth/checks.py [id ...]        the rules of composition; no sound is made
    python3 tools/music_synth/render.py id [id ...]     plays and writes these; --all for the plan (data/music/plan.json)
    python3 tools/music_synth/render.py --calibrate     brings every instrument to one loudness (trim_db)

## The files
| File | What it holds |
| --- | --- |
| `data/music/motifs.json` | The family of motifs. All grow from `home`: 1 5 6 5 3 2 1 |
| `data/music/instruments.json` | Each instrument: its model, range, how fast it can play |
| `data/music/cultures.json` | Each people: mode, tonic, meter, rhythm, motif, ensemble by role, players and its own tune |
| `data/music/scores/<id>.json` | A piece |
| `data/music/plan.json` | Which pieces are rendered (`town@fjordfolk`: the score `town` as the fjordfolk play it) |
| `data/audio/score.json` | The game's side: what plays when, pauses, how fast it may enter |

## The note language
Notes are degrees of the mode, so a piece can be moved, given another mode or another people. Bars are checked.

| Written | Means |
| --- | --- |
| `1q 5h 6q` | degree and length: `x s e q h w` = 32nd to whole; `.` dotted, `3` triplet; a length stays until the next |
| `1'` `5,` | an octave up, an octave down (the player's `octave` says where 1 lies) |
| `b5` `#7` `n3` | altered against the mode; `n` as in major |
| `-q` | rest |
| `[1 3 5]h` | together |
| `(1e 2 3)` | one bow, one breath |
| `>` `_` `~` `!` after a note | accent, short, graced, a dissonance that is meant |
| `<mf>` `<..f>` | loudness from here; growing to it |
| `/` `/?` | the phrase rests (on 1, 3, 5); the phrase asks |
| `{home^2*2<~}` | a motif by name: steps up, times longer, backwards, upside down |
| `Dq Te Ke Rq` | drums: deep, edge, soft, roll |

A section has `bars`, any number of parts (`tune`, `second`, `bass`, ...) and `chords` (`1 4:2_1:1 5o`: a chord a bar, or
several with their beats; `o` open, `M m` third made major or minor, `d` a false fifth that is meant). It may be another
piece's: `"A": "home/A"` or `{"from": "home/A", "chords": "..."}`. `figures` are broken chords (`r t f`, capitals an octave
up, `r+f` together, `=` held) or drum bars. `order` plays the sections: `{"sec": "A", "flute": "tune", "lute": "@rock",
"drum": "%step", "second": "&under", "dyn": "mf", "rit": 0.7}`; a `-` behind a part makes it softer, `&under` makes a second
voice from tune and bass. `loop: [from, to, ending]` names sections for music that must last as long as its cause. A
player with `"layer": "drums"` goes to a file of its own.

## The rules, as code (`checks.py`)
Range and density of each instrument; phrases end where they may; a leap turns back; no fifths or octaves in a row
between tune and bass (but `"style": "organum"`); a dissonance against the bass passes, is held over, or is marked `!`;
no false fifth in a chord unless marked; 60 to 150 s with an ending (short pieces say their own `seconds`).

## In the game
One piece at a time, played to its end, then minutes of silence. `score_why.gd` turns the facts into a state and a
reason, `score.json` turns the state into pieces. Danger cuts in on the beat, goes round between bar lines while it lasts
and leaves by its ending; then silence. A layer comes and goes at a bar line: the war's drums with the battle, the fight's
`hard` and `dire` by `SoundFacts.peril` (how many are on him, how badly he is hurt; `layers_from` in `score.json`). While
something hunts near him on the road or in the wild the music leaves off at its phrase's end. While somebody plays an instrument within
hearing (`score_players.gd`: the bard in the inn, the singer on the green) his tune is the only music, at his place, dull
behind a wall; when his hands stop, it stops.

## Ballads
`ballad@<people>` is a people's own tune, slower, for one player's hands (`ballad` in `cultures.json`) and one voice without
words: the instrument `singer_man` or `singer_woman`, a throat of `tools/audio_synth/voices.py` that sings the notes on the
people's own syllables. The voice is a layer of its own; `ScorePlayers` lays it over the hands when the one who plays sings
(`sings` in what his `look` answers), every `song_every`th tune. `lines_ms` in `score_sounds.json` says when each sung line
begins and ends: with it the newest songs of the world (`StoryEngine.songs`) are shown a line at a time under the singer's name.
In every settlement's inn somebody plays in the evening while two or more sit there.

## To add a piece
1. Copy a score, give it a new `id` and `seed`, write it, run `checks.py id` until it finds nothing.
2. Add the id to `plan.json`, run `render.py id`, import the project once (`godot --headless --path game --import`).
3. Name it in a state of `data/audio/score.json` (or in `tavern.tunes`). Pin the new number of files in
   `tools/audio_audit/tests/test_audio_audit.py` and run `python3 -m pytest tools/music_synth/tests`.

A people of a mod: a row in `cultures.json` with `sections` A and B (8 bars each) and `intro`, then `town@<id>` in the plan.
