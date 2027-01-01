# The three ways: how a newcomer comes to magic, to the bow and to the light hand

Path from the title: Title -> New Journey -> any way to begin, any discipline -> Belorgard.

| Step | Who and where | What he does | What it opens |
| --- | --- | --- | --- |
| who here could teach me something? | Marta, a row on her page as long as one of the three is unheard of | asks; she says who, why and where the day has them | an entry in the journal; the compass stays on what he follows |
| **Sickbed Straw** | Matron Edyth ("Your hands shake, Matron."), in her talk and on her healer's card | she cannot hold a flame any more; the straw of two sickbeds lies past the last fence and must burn before the rain takes it to the well. He lights it from ten paces, with her staff if he has none | the staff is his; she shows him the Fan and writes the first into his book: he casts it as he walks away |
| **Badly Shot** | Warden Lyra ("You're holding that arm close.") | her shoulder is hurt; a stag somebody shot in the belly is slow to die. He finds it by the compass and ends it with one arrow, from her bow if he has none | the bow is his; he draws sooner (the step of the bow, x1.15); the stag is his to dress |
| **A Box Without a Key** | Broker Dain ("You keep looking at that box.") | a dead man's box, the key in the river. He opens the lock with the pick, on the card every lock has | the picks are his; more of a man's side counts as his back (the step of short blades, +15 degrees) |
| the licence | Clerk Rowan ("I want to cast in the town."), once he has a staff or has been warned | hears why there is a roll, what it costs, what it does not cover and what happens without it | his name in it, for the assize's own price; the assize sells it as before |

Nobody calls to him and no card comes up: he asks. Each has somebody with a reason, one thing done by his own hand, and something he can do afterwards that he could
not before. Whoever teaches and is dead, in another town or away with the levy is not spoken of. His own yes turns the compass to it; when it is told, the compass
goes back to what he followed before. Everything may be refused and taken up later.

## Where it is

- `game/quests/ways/ways_book.gd` (`WaysBook`): the facts per slot, saved (PLYR `ways`; a slot that has heard of none writes nothing).
- `game/scenes/valley/sk/valley_ways.gd` (`ValleyWays`, a ValleyLife provider): the rows, the straw, the stag, the box, the journal.
- the talks: `data/quests/talks/way_marta.json`, `way_edyth.json`, `way_lyra.json`, `way_dain.json`, `way_rowan.json`, run by QUESTS' `StoryScene`; the other
  words: `quest.ways.*` in `en_ui.json`.
- One line each in others' files: `QuestWhere.of` (where an entry leads), `QuestGoal.given` (what he has just said yes to goes before an older word given),
  `ValleyMagicLife.left_hand` (a spell that meets the straw), `ValleyNeeds` (the healer's card has the rows a story keeps with her), `BeastHunt.weaken`
  (a beast that is hurt already).
- The second theme does not run it (`ThemeTown.runs("life:ways")`): its people and words are its own.

## Decisions, for review

- **Marta says it, not a card.** The guided evening leads everybody to her. Her own matters come first; the row stands on her usual page after them.
- **No teacher says more than one thing.** Shapes, schools, prices and lessons stay where they were (`magic_core.md`, `magic_tutors.md`, `teachers.md`).
- **The stag falls to the first arrow.** It has lost its blood already; the lesson is the finding and the draw, not the aim.
- **The straw and the stag lie in the open:** nothing of the world within eleven metres that would take the shot, if there is such a place; seen on the way: the
  first spot lay behind a tree, and Flame went into its trunk at arm's length.
- **A box opened for its owner is no crime,** and his picks do not run out while he is at it.
