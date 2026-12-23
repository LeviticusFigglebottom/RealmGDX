# The barrow every journey has (cloud DB)

Dungeon slot 0, the Hollowbone Barrow, is the one dungeon of the default game. It is built by its own grammar with the
valley (`BarrowHalls`, `ValleyWorld._build_embedded_dungeon`) and stands on no roster. Until now none of what the site
dungeons have could be met there. `game/world/dungeons/db/db_barrow.gd` (`DbBarrow`) shows it to that code as a site
dungeon with one slot: a plan just large enough (`plan_for`, marked `hosted`), its rooms, its bestiary. What the grammar
built, its plan, its goldens and the faction's own save (`DungeonBarrowSave`) are not touched.

Data: `data/dungeons/db/home_site.json` (numbers and ids), `data/themes/<theme>/dungeons/home_site.json` (words, tints).

## The king in the last room

- **Who.** `barrow_king` of `bosses.json`, by the same strokes, tells, phases, answers and room actions; tier 1 (the lowest
  weight of `rules.body_band`, and so no false strokes). His name is the journey's own. He wears the `draugr`'s body until
  the species `boss_barrow_king` exists (`DbBossBook.body_of`); then his own.
- **Where.** `DbBarrow.survey` (on the worker that builds the place) finds him a seat in the last room: open floor, away
  from the ways in, off the others. A high seat of stone stands behind him. When the room has a bier (`bier`, the hero's
  end of another lane) he stands before it and no seat is built.
- **He waits.** He is no part of the faction: a guest of its bestiary (`DungeonBestiary.guests`), so the layout hash and
  the barrow's save are byte for byte what they were. He keeps his seat (`db_seated`) until a hero stands in his hall, or
  strikes him there; then he rises (1.2 s) and speaks.
- **His household.** The dead of his hall draw back as he rises: the hero meets him alone. One who is struck comes out.
  At his second phase he calls them, and those who were felled but whose bones nobody broke or burned stand once more.
  They have the weight of an escort (`body_band.escort`).
- **His weakness** is learnt from the grave-warden's tally: a bundle on the floor of the room before his hall. (The
  survivor of his row is not laid out here: nobody has a body for him.) With it, the other way out of his row: speak his
  name in the middle of the hall and lay him to rest; his hoard is then forfeit.
- **What he leaves.** His body's own drop; the boss hoard of the kind (`SiteLoot`, told on the HUD); his relic
  (`BossEncounterSim`); his name in the deed history, on the weapon and in the journal; his oath-ring, taken by hand.

## The save

All in `SiteDungeonSave` (DUNG `site_dungeons`) under the site id `hollowbone_barrow`: `boss_slain`, `packs_slain`,
`boss_end`, `trophy`; per slot `boss_known`. No new section and no new version: an older save has no row for the place
and finds the king on his seat, though the barrow about him may be long empty. A save made in the middle of the fight
finds him on his seat in the phase the fight had come to, with the health that phase begins at (BOSSES.md "A save in the
middle of the fight"), as every boss of a site dungeon; who leaves the barrow or falls in it finds him whole. His fall alone does not mark the place `cleared`.

## Checks

| test | what | planted faults |
|---|---|---|
| `test_db_barrow_king` | his seat over five seeds, his row and weight, the faction's save unchanged, the seat kept and left, duels by parry, dodge, guard and by a stranger, his fall saved and loaded | a boss without weight; a guest counted into the faction; no seat; no king; a dodger who parried |
| `test_db_barrow_e2e` | from New Journey by keys: down, the tally read, the king met, beaten, hoard told, ring taken, Continue | |
