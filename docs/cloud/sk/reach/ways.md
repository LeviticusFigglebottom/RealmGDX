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

## Three newcomers, before and after

From New Journey by its buttons, the guided beginning, by keys; he reads all there is on the screen and follows, before everything else, whatever has a word of his
way in it. Minutes are of play (a real second of walking and talking is a second; reading is not counted), so quarter of an hour of play is a day and a half of the
clock. **Not two hours each, as ordered:** before, 14 to 17 minutes; after, 8 to 45. All by keys; the rows of the lessons by mouse are in the test.
**Does he fight differently later? Seen once, by the mage:** at the crag at 6:22 he looses seven Flames, then his Will is spent; they cost the three bandits 25 of some
275. At 43:00 seven more, and none told. He did not win the crag in either fight, but that says little: the walker aims badly at men who move, and with his Will gone he struck from
2.1 m, where a staff reaches about 1.3. The archer let no arrow go there (the walker went in with the blade; why, not looked into). **A person should play the crag with the staff and with the bow.** The walker: `docs/cloud/sk/tools/ways_walk.gd.txt` on the hub, over QA's drivers.

| Who, start, seed | Learns that the way exists | From whom | First thing that changes how he fights | Done by his own hand | What nobody told him |
| --- | --- | --- | --- | --- | --- |
| **before:** mage, sword and shield, 1 | 0:10, one line on the Growth page; 5:21, the last but two of seventeen rows of Edyth's talk | nobody: he happened to stand before her | **none in 14 minutes and 37 talks** | nothing | that a staff is sold at a table in the north-west lanes; that the row is shut because he lacks practice, and that practice wants a staff |
| **before:** archer, the bow, 1 | he has one from the start | - | **none in 17 minutes and 45 talks** | nothing | Lyra, the warden, spoken with twice, has no word on the bow; the one row of his way was the clerk's, a licence to hunt for 60 coppers |
| **before:** thief, sword and shield, 1 | 2:03, a stall's button | nobody | **none in 17 minutes** | seven lifts at the stalls, **seven times seen**; twice at law within four minutes | to go low, to keep out of the light, to come from behind. New Journey has no start for him at all |
| **after:** mage, sword and shield, 1 (two walks) | 1:01; 1:00 | Marta | 2:22; 4:22, Edyth's staff | 2:58; 4:36, the straw burns; then the Fan is his; the first also had his licence at 5:45 | - |
| **after:** mage, the staff, 5 | 1:01 | Marta | 4:17, the licence; 6:10, Frost | - (the walker refused "I'll burn it": its fault, mended) | - |
| **after:** mage, sword and shield, 5, 30 min | 0:08, the line on the Growth page; 0:59 | Marta | 11:20, Edyth's staff; 15:54, the licence | 11:57, the straw burns; 12:29, the Fan | at 2:10 he stood before Edyth's card with the errand in its first row and the shut lessons under it, and pressed the lessons: the walker goes by words like "school"; whether a player does too is not known |
| **after:** mage, sword and shield, 1, 45 min | 0:10, the line on the Growth page; 1:08 | Marta | 2:41, Edyth's staff | 3:17, the straw burns; 6:22, Flame at the crag | - |
| **after:** archer, sword and shield, 1, 14 min | 0:59 | Marta | 2:09, Lyra's bow | 3:46, the stag | - |
| **after:** archer, sword and shield, 5 | 1:02 | Marta | 1:57, Lyra's bow | 3:28, the stag; 3:53, the quicker draw | - |
| **after:** thief, sword and shield, 5, 31 min | 0:56 | Marta, for Dain, who is at the war | 2:06, half a turn of the back is enough for his blade | 1:23, the box opens | that the button "while she looks away" does not mean it (letter to X) |

**Found by the walks and cured here:** in seed 5 Dain is with the levy before the first evening, and the thief's way was shut in that world: his box lies under Marta's bar
then, and the scene is hers. Whoever walked away in the middle of one of these talks had taken the person's whole page with him, and Marta's bed with it: a talk that is shut is over now, and its row stands again, on Edyth's healer's card too. With a full belt the lent bow lay unseen in the pack: it is put into his
hand. Her opening words stood on the page still when he had said yes.
The talk stayed open after his yes to the box, and the Esc that left the talk shut the box as well: the talk gives way to it by itself now.

## What stands on the pages before he has chosen anything

| Page | Texts | Words | Buttons | Of them shut |
| --- | --- | --- | --- | --- |
| K, Overview | 74 | | 35 | |
| K, Growth | 39 | 247 | 21 | 6 |
| K, Skills | 67 | 390 | 46 | 1 |
| L, the Realm Ledger as it opens | 35 | 199 | 26 | 1 |

`SkillTreeModel.now(3)` gives what is open to him now, each with what he will feel, and when nothing is, the choice that comes next; INTERFACE has the proposal. The spell
book's page offered all seven schools and seven shapes to everybody; it offers what he was taught and says how many there are (WY11).

## Proof

`test_sk_ways` (New Journey, seed 11; rows and the lock with a real mouse), `test_sk_now` (no valley; planted fault caught). **NOT GPU-verified.** `test_sk_magic_lich` goes back up with the key of the riddle's lock.
Not proved: the walk of a
player who refuses everything; a second player at the machine; the look of the straw, its fire and the lent arms.

## Photo list (PC)

1. Marta's page after her own matter: the first row, and the page it opens.
2. The heap of straw at ten paces by day and at dusk; then alight, and ten seconds later.
3. The stag lying up, and the shot.
4. Dain's box on its card; Marta's, with Dain at the war.
5. Rowan's page with the four rows.
