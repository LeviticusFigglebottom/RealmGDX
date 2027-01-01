# DB's rows for the table of all quests (the lead's standard of 31 December)

First version, 1 January 2027. Read off the running game without a picture: `test_db_bosses_e2e` (4a07d75385), `test_db_after_reach` (0202e032e0), and the play tool by keys through the Crooked Pinnacle, world 1 (5ed7ad8530). yes / no / part: seen there. **?**: nobody has seen it running; it is not a "no".

| Kind | Cause | Link | Notice | Scale | Day | Told | Seen | What is known, and how |
|---|---|---|---|---|---|---|---|---|
| **A lord of a place** | part | yes | n/a | yes | no | yes | yes | *Cause:* a resident asked "Rumours?" tells of his weakness, and it is learnt; why **this** man should go is not said. *Link:* what was told or read below is said again when he wakes ("You remember what you were told ...") and holds in the fight. *Scale:* at the mouth: "a tower; a hold, six levels down: under the half hour; a stern test for you". *Day:* none is named, and nothing says that there is none. *Told:* in Evilmund the first greeting speaks of it ("My cow drank from the low spring this morning and got up again after ..."). *Seen:* he is gone after a load, and from the days after the mouth says how the place stands |
| **A lord settled another way** (offering) | part | yes | n/a | yes | no | ? | yes | Qeshet: the offering is saved, he leaves the fight, the deed history has it. What a town says to it nobody has read in this run |
| **A place cleared** | no | yes | n/a | yes | no | yes | yes | Nobody had sent him: he found a mouth. A resident tells of the change by the place's name; the mouth says "(quiet)"; after 31 days another place has "(the house's dead hold it now)" |
| **A place taken again, cleared anew** | part | yes | ? | yes | no | yes | yes | *Cause:* the mouth says who holds it; that somebody wants them gone nobody says beforehand. The town pays its thanks (40 coppers) and says that it was emptied again |
| **An errand to a place, taken in the Ledger** (`take_errand`: the missing party, the stolen relic and the other reasons) | ? | ? | ? | ? | ? | ? | ? | By the code it can be taken on a page of the Ledger and has words for its beginning and its end. **Nobody has played it from a person's word to the thanks**, as far as I know |
| **The barrow of Hollowbone** | | | | | | | | QUESTS' and DUNGEONS' to fill; work below is PR's with me |

## What is red, and whose
1. **Day: "no" in every row.** Either the thing has a day or the card says that it has none. The field is MQ's (`PlayerQuestLog.TASK`).
2. **Cause: the lords have words for their weakness and none for who wants them gone.** Mine.
3. **The errand of the Ledger: play it first.** Mine, next. If no person leads there, it is no task by the standard.
