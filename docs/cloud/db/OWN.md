# The thing a dungeon has of its own

INBOX_DB 2026-12-23, "content, not length": each place has something no other of its kind has. The PC dungeons lane deals
it (`mission.own = {id, room, level}`, no two places of a kind in one land the same); this side has the list and makes a
dealt one work in play.

| file | what |
|---|---|
| `data/themes/fantasy/dungeons/own.json` | the list: 27 kinds, eight things each |
| `game/world/dungeons/db/site_own_things.gd` | `SiteOwnThings`: `of(plan)`, `fits(plan, room, row)`, the point, `use`, the stand-in, `lint` |
| `game/world/dungeons/db/tests/test_db_own.gd` | list, dealing and play, each with planted faults |

## A row

`{id, at, piece, do, line, after, does}`. `at`: `set_piece`, `boss`, `entrance` or `any`. `piece`: a prop of the
blueprint library. `do`: the interact key's words. `line`: what is seen, and what it may cost. `after`: what happens.

| `does` | effect | through |
|---|---|---|
| `opens` lock / secret / way | the next one shut on its level; a lock only when the thing stands on the near side of it | `open_lock`, `find_secret`, `open_oneway` |
| `teaches` | what the lord of the place fears | `boss_learn` "own" |
| `warns` | every plate of the level is safe | `spring_trap` |
| `mends` n | health, up to his most | the hero's vitals |
| `pays` n | n copper, times 1.0 to 3.5 by tier | `add_site_find`, the one purse |
| `lights` | the lights of its room burn 1.8 times as bright | the level's lamps |
| `wakes` | price: whoever keeps the room, else a room next to it, hears | `DungeonBestiary.rouse_keeper` |
| `costs` n | price: health, never the last of it | the hero's vitals |

## For the dealer

Ask `SiteOwnThings.fits(plan, room, row)` before dealing: it refuses the wrong sort of room, a hidden room, and a thing
that would have nothing to do there (no lock, no hidden door, no plate). `test_db_own` O2 proves that every plan of every
kind and size takes at least three of its rows. Deal before the digest is taken.

## In play

One hook in `SiteLive.points` (the point `own:<id>`, at a clue spot of its room or, when those are taken, a third of the
way to a corner) and one in `ValleySiteDungeons.use_s_point`. First press of the interact key: a look (`line`). Second:
it is done, once for the whole world. Saved as `own:<id>` in `puzzles_solved`; no new save field. A plan that was dealt
none (one of before, kept in a save) has no such point. Until the PC lanes draw the piece a plain block of the piece's size stands there
(`OwnThing`, meta `piece`), without a body.

The six places laid out by hand have their own row in their document (`mission.own`): HANDMADE.md.
