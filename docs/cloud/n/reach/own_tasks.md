# Lane N: what his own house, land and family ask of him, by the one standard

Branch `claude/cloud-n-tasks`, on `claude/cloud-n-b13` and MQ's `claude/cloud-mq-tasks`. Linux headless; NOT GPU-verified. Order: INBOX_N, 1 January, 00:55 UTC, 3.

Before, none of these stood in the journal: a notice, and then he had to remember. Now each is one record (`PlayerQuestLog.set_task`), which INTERFACE draws: what, why, for whom, how large,
by when, what he may lose, and what came of it.

| Task | What he reads first | By when | What closes it |
| --- | --- | --- | --- |
| Wedding | Go to the green at Belorgard and say your vows to Orin Hartley. | the day, until two | the vows |
| An illness at home, once he has heard of it | Sit with Orin for an hour, or send for the healer. Sat there today: come back tomorrow | no day: nobody knows it | up again, or the death |
| A burial | Stand with the others when Orin is buried | the day and its hour | he stood there, or was missed |
| The share of a child passed over for the road | Pay Wren 30 coppers, or leave it unpaid. | none | paid |
| Upkeep owed for a house | Pay 12 coppers at its door | the last day | paid, or shut |
| A house shut to him | Pay at its door | none | paid |
| An estate in the red | Pay the debt | the exchequer's day | out of the red, or gone |
| A wood without a hand | Take on a hand | the last day | worked, or let to somebody else |
| A hand's wage overdue | Pay him | the day he leaves | paid, or he has left |

- **No second notice.** Each of these is told where it happens, by a person or by one notice. The record is written with `fresh` false, and nothing is announced here.
- **It counts nothing itself.** Sums, days and places are those of the page of what he owns (`ValleyHoldings`) and of the household (`ValleyHousehold.household`), so the journal and the page cannot
  disagree, and neither says what he cannot know.
- **No journal entry for** a cart that is home (a notice says so, nothing is lost by waiting), the new lord's seal on a wood, supper, play, courting: wishes of his own, not tasks.
- The wishes themselves (who tells him of a house, a manor) are PR's `wishes`.
- The goal line's mark is the thing's own place (`QuestWhere`).
