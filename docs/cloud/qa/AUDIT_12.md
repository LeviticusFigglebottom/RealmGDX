# QA audit 12 (29 December 2026): the ten commits, fed5ee5cde beside 86ae59887d

Played by keys on both builds, seed 1 (one walk on seed 2). Linux, no window, two to four games at once: load times here are this machine's. **0 script errors of the game in every run.** Drivers: `claude/cloud-qa-a12` 1a471d5403, `game/tests/qa/pt13/`. HARNESS marks what my driver did and a player cannot.

**In one line: NO for fed5ee5cde as it stands. The dead controls are still in it. It mends four of the owner's points for good and breaks five things that were right; all five look like small cures. The killing in the inn is mended only in its own test.**

## 1. What the ten commits broke, the worst first
Each is red on fed5 and right on 86ae.
| | What he meets | Shown by | Where |
| --- | --- | --- | --- |
| **1** | **F9 shortly after midnight, or just after an arrival, spoils the loaded journey.** The quests of the time line he left are written into the one he loads: 4 wrong in the world, and the one he had taken up is "failed" in his journal. A sleep of days begun in those seconds leaves a stale quest | `test_q13_round_and_debt.gd` RD3, RD4 (30 s; on a session without a scene, not by keys) | `LivingClock._quest_slice` is a snapshot; a load, a new day and `cancel_passage` must throw it away. f014707baf |
| **2** | **The lock goes from a fallen foe to a townsman.** The foe falls, the lock stands on Orin Hartley 4 m away; a flick in the fight does the same. The next cut is an assault | `py_lock.gd` L2, L3 (HARNESS: the foe is a row of mine; the townsman is real) | `LockOnTargeter.update`, `switch_target`: ask for `hostile` as `pick` does. dc921def2c |
| **3** | **A tax debt vanishes** when he is away for the collector's next visit: 3 owed, then 0; on 86ae 6 | the same test, RD1; RD2 is its control | `RealmCollectors._close_visit`, "away": put `due.arrears` back. c6031c836d |
| **4** | **Every leap stutters.** At its top the body is posed as on the ground for 5 ticks; the arms fall by two thirds and rise again | `py_lock.gd` J1: 5 ticks, 0 on 86ae | `RigActor._animate`, `truly_air`. dc921def2c |
| **5** | **Keys 5, 6, 7 choose no spell in the inn,** though Flame, Tide and Storm stand on the screen. Tab still does | `py_evening.gd mode=small` on both | `inn_evening.gd _unhandled_input`: `QuickBar.cell_of_event` takes them first. dc921def2c |

**Read, not run** (`AUDIT_12_READING.md`, a second reader's page): harmful spells are heard through walls to 12 m, before 4 m; Wade's thanks are lost if he drowns after 20:00; between a large and a small town the wrong one can be named.

## 2. The owner's points of 25 December
| His point | On fed5 | Seen |
| --- | --- | --- |
| Endless free swings | **cured** | each swing costs about 15; after seven he is winded and must wait |
| No guards after killings in the inn | **not cured in play** | Six cut down with a sharp sword, many more blows on Harl where he lay (HARNESS: his health kept full): nobody dies, no Kill deed, no watchman comes in, and after about 25 s all are back at their tables. `RigActor._sweep_substeps` still passes over whoever is down, so the new finishing blow is reached only by the test, which calls `receive_hit` itself. Only a blow with 30 to spare kills. **Outside** the captain stops him within seconds, for assault, 55 coppers; on 86ae too (11 coppers), an hour later |
| An objective that never went away | **half** | 86ae: "Knows Your Face" stands all evening, whoever he asks. fed5: another card in its place, "Dear Ale & an Overdue Caravan"; whether it goes when he has asked, I have not seen. The first card's quest is no longer in the inn's journal |
| Lock-on does nothing | **cured in the inn, worse outside** | row 2 above |
| T-poses when struck | **cured** | Tobble with his arms out for 1360 ticks on 86ae, 0 on fed5 |
| Q pulls out a weapon that is not his | **cured** | 86ae: a steel great axe; fed5: his sword and his dagger |
| Controls dead after closing menus | **not cured** (corrected 18:10 UTC; the first version of this page said "nothing dead found") | He opens the pack in the inn, presses "Put away", closes it: he walks 0.00 m, swings 0 of 2, E opens no talk, for the rest of the run; taking the sword up again and Q do not help. Pages only opened and closed do no harm, and that was all I had tried. `py_evening.gd mode=gear`. The cause was found by the interface lane, the cure is in `claude/cloud-z-r29`. Pause, pages and talk by pad: the same on both |
| Talk that jumps | **not known** | without a window my measure shows nothing on either build. The PC must look |

## 3. The rows of audit 11
| Row | On fed5 |
| --- | --- |
| 1 story and gossip in one breath | **cured where it mattered:** Petra's confession stands alone. A small odd word before it is left ("...Do I look well today? I look well today.") |
| 2 locked out of his bed | **cured:** the bed is there at 23:07 and 01:00. The door still says only "shut", and "Go through a sleeping guest's pack" is still offered from outside |
| 3 forgotten overnight | **not cured:** two rounds stood on two evenings, Ruadhain's hand given on showing the way, and an hour and three quarters later: "Well, a new face. Good day, stranger" |
| 4 Osric without a word | **half:** he speaks, and there is a row to thank him. Five neighbours within an hour and a half: none knows of it |
| 5 "(strike 2)" | **cured,** though "The feud in Draunbrook grows more bitter" is still no tale |
| 6 fair before feast, 8 the tusk | cured by the code; not walked. One people's autumn fair is still before its feast |
| 7 a debt for not being there | **half:** away all day owes nothing new; gone after five past nine still does. And row 3 above |

## 4. The rest of the way
- **Two days, guided and free:** the Flagon, the errand, the yard, the crag, the barrow's mouth, Draunbrook's granary, Fenothas by night: never lost.
- **Two evenings in the village's inn: A-,** as before; 27 texts, none twice.
- **A fight on the road:** F5, F9, title, Continue in the middle of it: the same two men, the same wounds.
- **A journey begun on 86ae opened on fed5: whole.** Place, horse, purse, things, quests, villages, places and map are the same; saved there and continued again. One journey.
- **The game's own suites on fed5:** valley_mounts 112 of 112, collectors, living clock, pad in the world, horse_asks, defeat_order green. Red on both builds alike, so not of the ten: `test_pad_first_hour` H09 (**X does not mount the called horse**), and the time of twenty in a war band (19.7 ms here).
- **Not of the ten, but he will meet them:** a brawl pays: his purse went from 150 to 1240 coppers without a word (I take it for the half purses of the beaten, `_defeat_outcome`), and now the whole room fights him; Tobble says of his own beating "We buried me on the hill. I go every day."

## 5. The order I would mend in
The dead controls (cure in `claude/cloud-z-r29`); rows 1 to 5 of section 1; then `_sweep_substeps`; then the greeting (row 3 of audit 11); then the brawl's purse. After that I would play the two evenings again, half an hour.

## 6. Not proved
Companions who are down and die: I read the paths and found nothing that kills them; not played. A real Kill in the inn, and what the watch does then. The way out of the Flagon by his own feet (my driver was let out each time). A horse at a house wall by keys. Seeds other than 1 and 2, other presets, a window, Windows. **For the PC to look at:** a leap from the side; a talk with Marta while she moves; the lock when Gorm falls beside others.
