# Magic, part core: learning, writing, carrying and casting

Path from the title: Title -> New Journey -> The Open World -> any discipline -> Belorgard. All by keys and card buttons.

| Step | Where | Input |
| --- | --- | --- |
| a staff (a "hybrid" or staff start has one) | the writing table, 2.6 m east of the wise-woman's bench (about x -19, z 15), 45 coppers | E, "Buy a plain ash staff"; it takes a free quick cell |
| the five other shapes | the same table; coin, an hour, some Elements or Mysteries | E, "Copy the ..." |
| cold, earth | the one who teaches, in talk (`magic_tutors.md`) | E, "Would you teach me one of the schools?" |
| sanctity | the wayside shrine (x 88, z -16), on the place's own card | E, "Keep a vigil for Sanctity" |
| rot | the alley behind the Flagon, 2.6 m west of the hooded man, dusk to dawn | E, "Learn Rot" |
| writing a spell (book of six) | the table: school, shape, then a flourish from level 20 | E, "Write a new spell" |
| to the hand | anywhere, staff in hand | Tab until the HUD names it |
| casting | anywhere, both views | G, or the staff's attack |

After five casts a player who has learned nothing is told once, through the first hour's gate, where the table is.

Proved: `game/tests/sk/test_sk_magic_core.gd` 9/9, `game/tests/sk/test_sk_magic_places.gd` 6/6 (live, from New Journey).
Seeded in them: Elements and Mysteries to 12, the purse to 200 (each header says where).

Not proved: nothing is GPU-verified. The writing table and the stained pages have **no prop yet**: the PC lane should
stand a small desk with vellum and a candle at the table's point and a tied bundle on a barrel at the alley's
(`ValleyMagicLife.of(valley).places(valley)` gives both). The table's use point is there without it.
The ledger's "spells" page shows the book and readies a spell; inscribing there says to go to a table.

## Photo list (PC)
1. The writing table's card with "Buy a plain ash staff" (default start), then the card for a hybrid with the shut lines' reasons.
2. The HUD's spell bar with a written spell readied ("Frost Fan" after Flame, Tide, Storm), at 100 % and the largest text size.
3. A Frost Fan cast in third and in first person in the training yard, noon.
4. The shrine's card with the vigil; the alley's card at 20:00.
