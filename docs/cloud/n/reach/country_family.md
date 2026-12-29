# Courting and marriage in the country's towns (lane N, 29 December 2026)

A journey that is not the guided one begins in a village of the country. Until now nobody there could be courted: the "Court" row hung in the
home town's talk alone (`reach/roles.md`, "Not done").

| Step | What he does | Where |
| --- | --- | --- |
| Meet | speaks with somebody; from the second talk on the row "Court <name>" is there, for whoever is free | `SettlementTalk._decorate` -> `ValleyFamily.decorate_country` |
| Who is free | grown, and nobody's husband or wife. The first two of every house are a couple (`SettlementPeople.cast`); lodgers, somebody old whom a house keeps, and a grown son or daughter of twenty or more (`court.youth_from`) are free. A village of 75 to 110 people has 8 to 15 of them, a hamlet of four houses may have none | `ValleyFamily.free_to_wed` |
| Court | the same walks, gifts, prices, refusals and days as in the home town | `ValleyFamily.talk_choice` |
| The one store | whoever is courted is entered there as those are who saw a crime (`ValleyLawTowns.enrol`), and is not let go again (`ValleyFamily.keeps`); the suitor's row keeps `town` | saved with the family |
| Wed | the next morning, 07:00 to 20:00, before the well or cross in the middle of **their** town | `ValleyFamily.wedding_place` |
| After | the talk with husband or wife has "Our family", and is said as to one's own; children come as at home; they keep their house and their work in their town | `SettlementTalk._acquaint` |

**Not done:** husband or wife does not move into a house he buys there: the crowd cannot give somebody another home. They are met where they
work and live. The child is a row in the family's book, as in the home town.
