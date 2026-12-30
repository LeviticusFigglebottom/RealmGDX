# Magic and fire that count among people (batch 11)

Order: INBOX_SK, 30 December. Branch `claude/cloud-sk-people`, on d972e8f90c (the last piece of round two).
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

**One cast, one charge.** A spell that is seen to strike somebody as it leaves his hand is not charged as a cast: the wound is the deed (`MagicLaw.on_cast`,
"harm"). If it then meets nobody, the law judges the cast 1.6 s later. And when a cast was charged first and somebody steps into its way, or treads into the fire of
a rune, the wound is charged and the charge for the cast is lifted (`TownFighters._one_charge`).

**Fire that goes on by itself ends nobody:** a burn on them, a second burn where they lie, a house in flames. Whoever is needed, whoever is young and any
grown one is struck down and comes to; a child is not touched. To die takes a new shot, spell or blade at one who lies there, and those the rules keep live through that too.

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
`test_sk_house_burns`, by the cast key at ten in the morning: the cottage by the Flagon catches at the third Flame on its thatch, every run so far. (QA's twelve
casts on 23 December lit none, on another tree.)
- **The town comes with water.** It did not: people were counted to a house's fire response once, as the house woke, long before it was lit, and stayed counted to it.
  A burning house now calls whoever is out and about within 30 m every two seconds (`ValleyFireCrew`). They act 20 s after they see it (the setting), the bold
  fetch and throw, the others go away. A whole roof is more than a few buckets can put out.
- **Whoever stands in it is burnt** (`TownFighters.burnt_by_fire`): after 30 of a hundred they drop the bucket, are hurt, alight and run home, or go down and come to.
  The matter's own deeds hold it (Arson, Wound); nobody dies of a house fire, as nobody dies of a burn.
- Fire from house to house (G144) was not looked at here.

## Proof (30 December, headless, on d972e8f90c; the game's own files are the same since 85a6575975)
| Suite | Result |
|---|---|
| `test_sk_people_harm` | 24/24, planted faults caught |
| `test_sk_street_eyes` | 10/10, planted faults caught |
| `test_sk_house_burns` | green; with SK_ONCE=1 SK_AFAR=1 its HB3 and HB4 are red |
| `test_magic_on_the_fallen` (PEOPLE's; its rows follow the new rule, MF4 to MF6 are new) | green in 11 of the last 12 runs. The one red was MF4's planted control (Marta's clock stood still, why is not found; the row prints everything if it comes again), not a row of the rule |
| `test_sk_magic_bodies`, `_bodies_keys`, `_saves` | 11/11 (once MB7: drawn too late after a load, green twice since), 22/22, 7/7 |
