# Magic and fire that count among people (batch 12)

Order: INBOX_SK, 30 December. Branch `claude/cloud-sk-people`, on `cloud-z-r29` 4bac27e0a6 + PEOPLE's rules `prod-people-dead2-r29` 9db9a8cbee.
What follows a blow is PEOPLE's and stays so (`town_fighters.gd`, `town_dead.gd`); this only lets other things than a blade begin it.

## What it was
A townsman is a cheap figure without a collider. He got a body that can be hurt only when a blade was lifted before him, so an arrow,
a thrown axe, a bolt and a fan of flame went through him; and one who lay struck down could be ended by an edge alone.

## What a player meets now
| He does | What happens |
|---|---|
| looses an arrow or bolt, throws a javelin, axe or knife, casts a written or a known spell at one of the town | it strikes them where it meets them: wound, burn, chill, stagger as on an outlaw; Assault in the book, cries, help, the watch, as after a blade |
| sweeps a fan, a line, a mantle over several | the nearest first, one body a frame (six at most, whoever is over that runs) |
| lets Storm loose on one | it leaps on to the next of the town, further through the wet |
| strikes again at one who lies there | an arrow, a point that is thrown and every school that hurts can end a life: a Kill, a body, the kneeling, the burial. A burn that goes on by itself ends nobody, nor do a sling stone, water, Sanctity |
| does it to Marta on the first evening, to somebody a quest needs, to a youth | they go down and live, and it is said why |
| aims at a child | nothing meets them |
| pours Tide on one who burns | it is out, they thank him, and it is no blow |
| lays Sanctity on one struck down | they get up |
| shoots with a foe at him | the shot goes past the town, unless he has locked on them (PEOPLE's rule for the blade) |
| practises in the yard | the first shot that meets somebody is a warning, the second within ten seconds is meant |
| strikes from further off than 18 m | the bold and the watch come that far for him |

The cast itself is not charged beside the wound: the wound is the deed (`MagicLaw.on_cast`, "harm").

## A spell seen in the street (`game/magic/street_eyes.gd`)
What the place thinks of a school is its own people's law (`MagicLaw.regime_here`: a town of the fenfolk fears Flame, one of the wellfolk
Storm; Belorgard licenses both). By a temple or the shrine a harmful or profane one is taken a step worse, by an academy a step better.
- **Free and harmless:** up to three come nearer, look on for six seconds, say something, and go back to their day. After four shows a day nobody comes.
- **It can hurt, by licence:** who stands within 4.5 m starts back, the timid run, a guard has his word. With a licence in his pocket it passes as free.
- **Feared or banned:** within 14 m they run; the bold only step back.
- **Two voices a cast at most**, none over the law's own warning or charge. The training yard minds nobody.
- **A country town's people** live by the clock: they stop, look round and speak, they do not walk or run. They cannot be struck either, by a
  blade as little as by a spell: that body is Belorgard's only (PEOPLE's).

## For the PC to look at (NOT GPU-verified)
1. Ten in the morning, the square: a written Flame Fan among three people: the burn on them, who runs, who kneels.
2. An arrow at 25 m at somebody walking: does the arrow meet the drawn body, is the change of bodies seen?
3. Tide Mantle in the square: the three who come up, how near they stop, where they look.
4. Rot in the square: do they run without running into each other?

## A house set alight (ledger A121, V111)
`test_sk_house_burns`, by the cast key at ten in the morning: the cottage by the Flagon catches at the third Flame on its thatch, in both runs; QA's
twelve casts on 23 December lit none (another tree; whether they met thatch or daub is not known). It burns on, and it is one Arson in the book once enough
of it is lost (within a minute). **Not shown:** in that minute nobody saw the fire and no bucket crew came, though the setting is "organised".
Nor does fire in a house hurt whoever stands beside it, as far as this work has looked.
