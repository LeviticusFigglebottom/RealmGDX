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
  They have the weight of an escort (`body_band.escort`). When he falls they fall with him, for good: they stood at his word.
- **His weakness** is learnt from the grave-warden's tally: a bundle on the floor of the room before his hall. (The
  survivor of his row is not laid out here: nobody has a body for him.) With it, the other way out of his row: speak his
  name in the middle of the hall and lay him to rest; his hoard is then forfeit.
- **What he leaves.** His body's own drop; the boss hoard of the kind (`SiteLoot`, told on the HUD); his relic
  (`BossEncounterSim`); his name in the deed history, on the weapon and in the journal; his oath-ring, taken by hand.

- **What the key does in his hall.** His own things come first, so they lie apart from the bier's: his name is spoken where
  neither the stone nor the chest is in reach (`DbBarrow._rest`); the stone can be read and the chest opened while he lives.
  He is up before anybody can be at the chest: coming into the hall rouses him.

## The web and the hanging spiders (A55)

"The drop" of the play reports (PLAY_1, 19:43: "a trap drops") is a spider: the barrow has no pit. It hung in the web hollow
and let go over whoever came within six metres, on the far side of a wall too. Now (`DbBarrowTraps`, numbers in
`home_site.json` `traps`):

| | the web | the hanging spider |
|---|---|---|
| where | across every passage that leads from the entrance into the web hollow, wall to wall | over the hollow's floor |
| the sign | the web itself | a husk on a cord beside it, bones on the floor below, its thread along the roof and down the wall by the way in |
| told by the HUD | once, to one who looks that way from up to 12 m, nothing of stone between | the same |
| what it does | holds him 1.1 s; all that hang there come down for him | under it (3 m) he is warned 1.6 s; then it lets go. Outside that ring nobody is felt |
| a blade (E, or a swing) | cut, and nobody feels it | its thread cut: it hangs there and knows no more who walks below |
| bare hands (E) | torn, and it is felt | pulled down, dazed |
| a thrown stone, an arrow | torn; the nearest spider drops on it, on nobody, dazed 3 s | brought down where it hangs, dazed |
| a flame | burns away as matter (`mon_web`, MatterSim) in some 5 s; nobody comes | brought down |

Loose stones lie some three metres before the first web: E takes one in hand (three at most), the mouse throws it as any
thrown weapon; when the last is thrown what he held before is in his hand again. No new throwing, no new fight:
`Throwing`, `RangedArrowProjectile`'s target group, the bestiary's own drop and stagger. The one change there: a body that hangs asks its
`feels`, when it has one (`DungeonBestiary._begin_special`).

## The ninth man (V55)

The stone in the last room says "Nine came over the water and none went home". Eight lie there. The grammar's alcove has a
false wall across its mouth (`DbBarrowSecret`): two leaves of the hall's own stone, solid for bodies and shut in the dwellers'
ways. No mark, pin or journal line names it. Two clues, both drawn where they are, either enough:

1. scratches low on a wall of the entrance hall, clear of the way out: which hall, by what stands in it, and which wall;
2. two crescents worn in the floor before the wall, that run on under it.

Before one is read the key at the wall only looks at the floor. After, it puts a shoulder to it. Behind it, once: the Ninth
Man's Mace (it breaks bones, so the dead do not rise again; with it in the pack they are slower to notice its bearer, here
from 9 m to 5.4) and 60 cp, through `SiteLoot` and the `ItemLedger`. A place whose grammar left no alcove has no secret.

## The save

All in `SiteDungeonSave` (DUNG `site_dungeons`) under the site id `hollowbone_barrow`: `boss_slain`, `packs_slain`,
`boss_end`, `trophy`; per slot `boss_known`. Webs and threads that are spent are
its `traps_sprung` (`web:<n>`, `drop:<n>`), the secret its `secrets_opened`, `secrets_found`, `clues_read` and `rewards_looted`
(`the_ninth`). A save made in the alcove before the wall was there finds it open. No new section and no new version: an older save has no row for the place
and finds the king on his seat, though the barrow about him may be long empty. A save made in the middle of the fight
finds him on his seat in the phase the fight had come to, with the health that phase begins at (BOSSES.md "A save in the
middle of the fight"), as every boss of a site dungeon; who leaves the barrow or falls in it finds him whole. His fall alone does not mark the place `cleared`.

## Checks

| test | what | planted faults |
|---|---|---|
| `test_db_barrow_king` | his seat over five seeds, his row and weight, the faction's save unchanged, the seat kept and left, duels by parry, dodge, guard and by a stranger, his fall saved and loaded | a boss without weight; a guest counted into the faction; no seat; no king; a dodger who parried |
| `test_db_barrow_e2e` | from New Journey by keys: down, the tally read, the king met, beaten, hoard told, ring taken, Continue | |
| `test_db_barrow_traps` | six places: no way in without a web, signs seen before reach; told once; each way out of each trap; the save, the faction's own unchanged; the secret shut, read, opened, given once | the spider as it was; a hollow without webs; a sign behind a wall; a clue read by another |
| `test_db_barrow_traps_e2e` | from New Journey by keys: the web told, a stone taken and thrown, the web and threads cut, the words read, the wall turned, Continue | |
| `test_db_secret_search` | a searcher with only the floor, the HUD's words, the key and the rooms' names finds the barrow's secret and two of generated dungeons | one who reads nothing; one whose clues speak of elsewhere |

## For the PC to look at

The web in its passage, the husk, thread and bones in the hollow, the loose stones, the scratches and crescents, the false
wall shut (does it betray itself, or not at all?) and turned, and the ninth man: all plain shapes in the theme's tints.
