# Pacing, story line and the sample (cloud S, brief item 6)

`SitePacing.pace(plan, puzzles)` (game/world/dungeons/blueprint/site_pacing.gd) reads the beats a run walks through
from the plan's spine, occupant packs, traps, locks, puzzles and shortcut, and never changes the plan:

| beat | where |
|---|---|
| entry | level 0's entry room |
| tension | spine rooms with a guard pack or a trap before the turn |
| turn | the first key, lever, puzzle or mechanic room on the spine past its first third; else a level change on the spine; else the boss door's key or lever room; else a set piece, lever, key or hall room |
| rest | walking back from the boss, the first room on or beside the spine with no pack and no trap; else any quiet room; else the entry (the way back out) |
| climax | the boss room |
| way out | the shortcut back (one-way door, lift or rope; mission) |

The generated one-line story is `SiteFurnish.story_line` (who built it, when, for what; what broke in; who lives
there now and what they made of one of the builders' rooms), shown in the entry banner of level 0
(`ValleySiteDungeons.banner().story_line`). Every room's banner also names what it was built as and, where the
occupants reuse it, what it is now (`purpose_label`).

Difficulty and length by setting come from the existing `dungeon.*` knobs (depth, loop ratio, set pieces, trap rate,
loot richness) and the depth tier; lane S adds no knob. Puzzle grade follows the tier (puzzle_rules.json).

The sample: `game/world/dungeons/tools/s_sampler.gd -- --n 200 --walk 60 --out <file>`. The latest run is in
[SAMPLE.md](SAMPLE.md): 200 dungeons, 0 faults, every pacing beat present in all 200, 183 different story lines,
225 of 249 blueprints used, 263 of 5427 neighbouring room pairs repeat a blueprint and variant (crossings left out),
near pairs held 659/805 and far pairs 117/140, 60 of 60 first levels walk-lint clean.

What the sample says about item 3 (room to play): before the refit 5357 of 5432, after it 5295 of 5432 furnished rooms are smaller than the smallest size of
their blueprint (`fit: under`): today's generator makes rooms 2.75-6 m across, the blueprints are drawn at the
brief's bands (fight rooms 8 m clear, boss rooms 14 m). The furnish layer squeezes the blueprint into the room and
drops the blocking props that do not fit (`dropped`), so it never blocks a way, but the rooms only become what the
blueprints draw when the PC dungeons lane's widened generator lands. Since the refit every blueprint fits that
generator's boxes (B12: smallest 9 m, boss 13 m), so this number should fall to near 0 once it is merged: the
measure to watch.
