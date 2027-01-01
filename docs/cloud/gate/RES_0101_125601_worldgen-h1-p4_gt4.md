# Result 0101_125601_worldgen-h1-p4_gt4 (part, 13:06 UTC, 1 to come)
- branch: claude/prod-worldgen-five-try50-p4; run on da13fddb; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 31 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

**Every script loads on da13fddb; test_home_place has two red rows, HP2b and HP4.** By the code, and being tried in my copy now:
- **HP4:** `mouth()` asks `deep.has(s["kind"])`, but a site of the plan is always of the kind "dungeon"; what `poi_origin` lists (crypt, abandoned_mine, ...) stands under `s["poi"]`.
- **HP2b:** `basin()` reads `design.landmarks`; the country's own are empty, the basin's stand in `design.bel.landmarks`.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_home_place | - | RED (exit 1) | 440 | 3.6 | 0 | - | da13fddb |
| test_every_script_loads | - | PASS | 158 | 3.6 | 0 | - | da13fddb |

test_home_place, the failing lines:
```
FAIL HP2b the basin answers with its own places  [[]]
FAIL HP4 the first dungeon on the way from Wilowyn lies nearer to it than to the basin ({  }; from the basin it is )
```

test_home_place, the lines asked for:
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
PASS HP2 a journey that asks for nothing begins in the basin
FAIL HP2b the basin answers with its own places  [[]]
PASS HP1 a journey begun in Wilowyn has it for its home, with all a beginning needs
PASS HP1b and each stands in it
PASS HP1c asked twice it says the same
FAIL HP4 the first dungeon on the way from Wilowyn lies nearer to it than to the basin ({  }; from the basin it is )
PASS HP3 a place left to the seed is settled, and the same on every run
PASS HP3b a place this country has not is the basin
PASS HP3c the save carries the word
PASS HP3e and is read back
PASS HP3d planted: a save without it has its home in the basin, whatever its settings ask for
test_home_place: FAIL (2)
```

test_every_script_loads, the lines asked for:
```
PASS ES0 4414 scripts load  []
PASS ES0b no script on the known list loads by now (take it off)  []
PASS ES1 planted: a script that calls what is not there is caught
```

To come: test_home_place (trial: two words changed in home_place.gd)
