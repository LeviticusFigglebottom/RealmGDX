# Room to move and fight (owner, 2026-12-21)
"An enemy and a player could barely fit in the same little corridor": nothing under the ground, and no interior, is to be cramped.
The sizes live in `game/world/dungeons/dungeon_space.gd`; `DungeonSpace.check` measures them in the built voxels, props and all.

| What | Clear | Why |
|---|---|---|
| Main way (entrance to boss, entrance to way down) | 3.0 m or more wide, 3.0 m high | two abreast and a swing between them |
| Door on it | 2.0 m | |
| Side way | 2.25 m | two can pass |
| Crawl | 1.25 m, one a level | rare and deliberate; never the way to the boss |
| Fight room | a disc 8 m across, more for a pack over three | the lens rests 4 m behind him wherever he turns |
| Boss room | a disc 12 m across | |
| Roost (`last_style: roost` in kinds.json) | 34 m of floor, a disc 26 m across clear; 18 m of air, open above; a ledge 6 m up; boulders 2 to 3.5 m high on the way in | a dragon turns, takes wing and lands in it, and he has something to stand behind |
| Height over it | 2.75 m | the lens rests at 2.35 m |

Props stand in the ring round that disc (`rm.clear` in `SiteDungeonBuilder._rect_free`).
