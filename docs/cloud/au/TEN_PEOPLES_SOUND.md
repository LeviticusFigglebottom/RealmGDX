# What each of the ten peoples has to be heard by

1 January 2027, on `claude/cloud-au-peoples`. Read from the data and the code, tested without a loudspeaker. **Nobody has listened to any of it.**
Bold: new on that branch. "shared": the same file for everybody. Goblins are no eleventh people; they have a row of their own in every list all the same.

## The table

| People | Town's tune, ballad | At the inn | The hour (6, 12, 18) | Cry for help | Horn of a host | At work | From the temple | Made-up voice |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| hearthfolk | own (the home piece), own | the five tunes as written, for a lute | church bell, three strokes; a town counts them | the bell | ox horn | **own song** | **own: two hum over a small bell** | own |
| fjordfolk | own, own | **two of the tunes, harp** | **a long horn, two held breaths** | **their own horn** (was the ox horn) | lur | **own** | **own: low voices, one stroke** | own |
| imperial | own, own | **two, lute over a low fiddle** | **two quarters, then the stroke, twice; six times a day** | **brass** (was the ox horn) | brass | **own** | **own: organ and a bell** | own |
| clanfolk | own, own | **two, shawm** | **a hand bell, carried round** | pipes | **war pipes** (was ox) | **own** | **own: one woman over a drone** | own |
| fenfolk | own, own | **two, flute** | **two bells that answer each other** | **the two bells, quick** | **a low reed horn** (was ox) | **own** | **own: a small organ rocks** | own |
| steppe_riders | own, own | **two, fiddle** | **the great drum, a gallop** | **the great drum** | bone horn (the goblins' too) | **own** | **own: a throat and a frame drum** | own |
| wellfolk | own, own | **two, oud** | **a bronze bowl on water, three times** | shouting | **a long straight trumpet** (was brass) | **own** | **own: one man recites** | own |
| canopy_kin | own, own | **two, low flute** | **a slit drum that talks** | **the slit drum** | **a conch** (was the lur) | **own** | **own: slit wood and small bells** | own |
| hedgefolk | own, own | **two, flute** | **a copper pan and a wooden spoon** (they wear no iron) | **the pan** | **a willow horn** (was ox) | **own** | **own: harp and low flute** | own |
| forgefolk | own, own | **two, fiddle** | **a hung iron bar** | iron on iron | brass (as the imperial) | **own** | **own: iron strokes, low voices** | own |

Before this, every people with a temple had a church bell, so a riders' camp struck the hours like a village church. Nobody sang at work. No temple was heard.

## How it behaves
- **The hour:** horn, drum, slit drum and iron need no house; they stand in the middle of the place. Bowl, hand bell and pan want the same house a bell wants. Siege, wedding, feast, death, curfew and peace are told on the same thing, and the caption and the town's line say what it is ("The great drum beats noon over ...").
- **Work songs:** one person whose hands he sees working (hoe, scythe, broom, packing, stoking) sings 10 to 15 s, without words, every 75 to 170 s at most. Never under a talk, other music, a murmur beside it, a fight, a siege or any trouble of the town. Made-up talk in passing stays off.
- **Temple:** 13 to 23 s from the temple's place, every 70 to 150 s, within 22 m, between 6 and 21. Only one of song and temple at a time, and the score waits for it.

## Still borrowed
| What | Shared by | Why left |
| --- | --- | --- |
| Feast, wedding music, court, council, shrine piece, home by night | all | rare; the feast's score does not fit most peoples' instruments as written and needs an arrangement each (about 0.35 MB a people) |
| The town's quiet bed, the murmur of people, the inn's room | all | the murmur has no words by rule; land, weather and trades make the difference now |
| Steps, tools, doors | all | by ground and by matter, not by people |
| The five inn tunes | all | other hands and another mode, the same melodies |
| Bone horn; brass horn; skin drum; war drum | two to five peoples each | small |

## Still silent
- The dance of a feast day, a people's holidays (Bonfire Night, the Night of Wells, the thing-moot): nothing of their own sounds.
- A funeral has the toll or its like, no song.

## For the lead
1. Work songs are ON by default: they are sung, seen and seldom. If that breaks the owner's wish for quiet towns, set `own.song.every_s` in `data/audio/people.json` higher or take the class away.
2. The hour sounds at 6, 12 and 18. The town's line speaks of dawn and dusk by the sun, so the two can lie an hour or more apart. That is older than this work.
