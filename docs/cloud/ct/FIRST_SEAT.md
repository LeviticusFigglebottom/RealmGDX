# A capital that is a village: the first walk in (cloud CT)

Order of the lead, 30 December, 11:55 UTC: such a place must feel like the seat of a small realm the first time he walks in. Branch
`claude/cloud-ct-first-seat`, on `claude/cloud-ct-batch12`. Works in today's country and in number 5; no `chronicle/` change.

**How often:** New Journey, eleven seeds each of four presets: 29 capitals within a walk, 12 of them villages, 7 towns, 10 cities. Nine of the
twelve villages are in Frontier Colonies. (`world/settlement/tools/seat_count.gd` lists them, with their people.) A capital that is a city has its great
seat and its court and is not meant here.

| | What it is | Where from |
| --- | --- | --- |
| **Who tells him** | The first step onto its ground, once a journey: "Alador: 23 houses, and the seat of the Colony of Zanilwick. Thora of Rosorwick hears people before the door of The Alador Moot Hall, from ten o'clock." It says "this moment" between ten and two, "in the mornings" later, and that the chair is empty when it is | realm, ruler and capital live from the Chronicle; if the capital moves, all of this moves |
| **What he sees first** | The realm's own banner by the road in, 20 to 80 m from the first house; from ten to two the ruler on foot before the hall's door, a second banner beside them, and four to seven neighbours in a half ring | the banner by the road is `RealmArms`, already in batch 12; the neighbours are the place's own people, called from their day |
| **What he can do on day one** | Step up to the ruler. Two neighbours quarrel (a hedge, a ladder, a goat's bell) and he, nobody's cousin, is asked who is right: one, the other, or neither. His name there rises, both remember it, and for ten days people tell him about it. From the same card: the court's page, with tax, war and peace, and the letter for the border | `data/themes/fantasy/towns/hearing.json`, `parts/town_hearing.gd` |

## Walked by keys

`tests/townlife/test_town_first_seat.gd`: New Journey from the menu, the walk, the wait for the morning, the key, the answer, F5 and F9, the next day.

| Place | People | Ruler | Stood there | He was asked, and said |
| --- | --- | --- | --- | --- |
| Zaniawyn, village (Frontier Colonies, seed 3) | clanfolk | Delia of Selarias, Free City of Kelaegard | 4 | the ladder with a rung missing; who has the rung? "It turns out that Delia has the rung. It holds the window open." |
| Draarwyn, village (Free Cities, seed 2) | fjordfolk | Yvain of Elunmund, Duchy of Rosilias | 4 | the ladder; it goes home. "There are now two rungs missing, and nobody says a word about it." |
| Loruholt, village (Frontier Colonies, seed 11) | imperial | Emeric of Ashilric, Colony of Caeliabrook | 4 | the hedge; his who planted it. "So it's Munatia's, and so are the leaves in Avidatia's gutter." |
| Loruholt again, in number 5 (`REALM_COUNTRY=towns`), before the seat's own hall | imperial | the same | 5 | the hedge; his who kept it alive |
| Alador, village (Frontier Colonies, seed 5) | hearthfolk | Thora of Rosorwick, Colony of Zanilwick | 4 | the hedge; down to the knee. "They go off with one pair of shears between them." |
| Moraedor, TOWN (Frontier Colonies, seed 3) | fjordfolk | Ragna of Wilaestead, Colony of Evaemere | 7 | the goat's bell; a goat is for finding. "Eyvkel looks at you for some time, as somebody looks who will be awake tonight and will think of you." |

Planted, and seen: a journey in which nobody tells him, one in which nobody comes, a keeper dragged from the counter, a quarrel without an end, a line without its fact.

## What the walks found, and what was done

- The two who were to quarrel stood in the bread queue, or were still on the road. Now the quarrel is between two of those who came; until two are there, the ruler says who is on the way.
- In a busy town the notice never got its turn (one paced notice an arrival). It may now be the second of the two an arrival shows, never a third; if his own acts have filled the line, it waits for ten quiet minutes.
- A town built as a cross is entered from beyond its own radius: there he was told nothing. Now the way in counts as its ground.
- The court in number 5 opened in the town hall, not in the seat's own hall. Cured in batch 12 itself (20492503f6).

## Nine quarrels, each from what is true in the place (branch `claude/cloud-ct-governor`)

| Quarrel | Only where | Good answer |
| --- | --- | --- |
| the hedge | the two live within 40 m of each other | yes |
| the ladder with a rung missing | a mill stands | yes |
| the goat's bell | the place lives by its fields, its orchard or its beasts | yes |
| boots in the soup | a river runs by it | yes |
| the cow from next door | it has a neighbour, named | yes |
| a neighbour's ware under its own name | it has a ware of its own, named, and a neighbour | yes |
| the bank that was cut when the river rose | a river | **no** |
| the free place at the custom | it keeps a custom (told in the custom's own words) | **no** |
| who walks for the bread | it has no bakery | **no** |

One hearing in three is one of the last three, where the place has one. Whatever he says there, somebody is the poorer for it: his name gains one point, not two
or three, and nobody thanks him much. Each place remembers its own; the journey counts how often each was heard.
Walked by keys: hedge, ladder, bell, ware, and of the hard ones the bank (before the one who stands in for the governor in Ithormere).

## Limits

- Nine quarrels (the lead, 30 December, 19:00 UTC), one a week in each place. None comes again before every other one that is true there has been heard.
- People take an hour or more of the game to come; a player who arrives at ten sharp finds the ruler with one or two.
- In siege, plague and fire nobody is heard. A realm without a ruler has no hearing, only the notice.
- In today's country the hall is whichever house the court is in: town hall or watch house. A seat that looks like one comes with number 5.
- Small texts only in English until MQ has them.

## For the PC's eye

Everything here ran headless; no picture was taken. Please look at: Alador (Frontier Colonies, seed 5) at eleven, from the road in and from ten metres before the hall:
does one see at once who rules, is the banner beside the ruler clear of the wall and the door, do the neighbours face them.
