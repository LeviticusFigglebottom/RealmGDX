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
| Live | he buys an empty house in **their** town: husband or wife lives there from that hour, walks home to it, keeps their work, and meets him at its door; the town is told once. Shut for its upkeep, they sleep in the old house until it is paid. With a house there already they move in on the wedding day | `ValleyFamily.country_house` -> `SettlementCrowd.rehome` -> `SettlementPeople.rehouse` |

A house he has in **another** town is no home for the family: husband or wife stays where their work is (before 30 December the home town's own
people would have been given a door a day's walk away). Nothing new is saved: where they live follows from the deed and the marriage.

**Not done:** a country house has no room to walk into, so they are met at its door and not beside the hearth. The child is a row in the
family's book, as in the home town.
