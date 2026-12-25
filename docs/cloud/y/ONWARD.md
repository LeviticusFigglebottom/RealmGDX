# The land calls him onward (cloud Y, INBOX_Y 2026-12-22 18:05 ET)

After the first day nothing asked for him again (QA). From the second day on, one short thread at a time begins by a
road near where he is, leads to a place he has not found, asks for a choice, changes something, and the day after
somebody in town says so and points on. Words and rules: `data/surfacing/onward.json`. Code: `game/world/onward/`
(`OnwardThreads` pure rules, `OnwardLog` the save, `ValleyOnward` the ValleyLife provider). Places, effects, dangers on
the road and talk are the systems that were there.

## The four threads

| Thread | It begins with | At the place | What it changes |
| --- | --- | --- | --- |
| The Cut Strap | a courier's satchel on the bank, a sealed letter, 18 copper | the courier with a turned ankle and a stone in her hand | carried in: two places marked, a debtor home. Letter only: she loses her round. Sold or robbed: an ill omen on the road, he stays in the cellar |
| The Dog in the Wire | a man bitten by his own old dog | the dog, a snare round its neck | freed: trouble keeps off the road for 3 days. Driven off or left: a beast about for 2 or 3 days |
| Small Bare Feet | a child's prints, four nights of them | a feverish boy soldier and a child with a bread knife | hidden, seen, sent south, or given to the watch (money, the law, standing) |
| The Lamp on the Hill | by night a light where there is no house, by day oil on the stones | an old woman who keeps a lamp for a son eleven years gone | hooded: a safer road for 4 days. Fed: riders steer by it for 3 days. Out: 5 quiet days |

What he does at the start matters at the place: having heard the dog's call, having wiped out the prints, having asked the
carter first or having broken the wax each opens or shuts a choice there.

## Rules (`pacing`)

- Nothing on the first day. At most one new thread a day, never two at once; none while an encounter stands on the road, a
  card is open, or on the day he took up one of the great stories.
- The start stands 22 to about 75 m off, beside a named road (another than last time, where one is near enough), on dry open ground with no other prompt near.
  One nobody has seen comes along when he goes elsewhere. Seen, it is told in one line and marked on the map, and the
  road stays quiet for two minutes of play.
- Left alone it ends without him: a start after 3 days, an open one after 4. The town speaks of that too.
- The world's seed picks which thread comes first and what the people are called.
- Only at home: with the country off, other towns stand on the same ground, and nobody of these is there.
- The day after an end one of its people stands in town (up to 6 days) with a second, smaller choice; for 5 days the first
  townsman he talks to each day has a line about it.
- Bounded: no choice pays more than 40 copper, every card has a way that costs nothing, four threads and they are done.

## Counted by the driver

`$GODOT --headless --path game --script res://tests/wild/tools/onward_days.gd -- days=3 seed=13 night=3 pick=good` plays days
two to four by keys and card buttons (a talk in town, the teller, the thread, a round of one road), prints every card and a
table. Play is time out of doors, not sleep. Three runs, the first two before two later small changes (the lamp prefers high ground, the next
thread another road), old_empire, 0 SCRIPT ERROR:

| Seed, choices | Day | Play | Things met an hour | Notices per ten minutes of play | Longest with nothing new |
| --- | --- | --- | --- | --- | --- |
| 13, the first offered | 2 / 3 / 4 | 3.5 / 4.4 / 2.3 min | 51 / 41 / 80 | 11.4 / 9.1 / 8.8 (4 / 4 / 2) | 103 / 166 / 74 s |
| 5, the last offered | 2 / 3 / 4 / 5 | 4.3 / 1.9 / 2.1 / 1.7 min | 28 / 93 / 56 / 73 | 11.5 / 15.5 / 4.7 / 6.0 (5 / 3 / 1 / 1) | 193 / 47 / 90 / 70 s |
| 5, the first offered, no round of the roads (final rules but the light) | 2 / 3 / 4 | 1.2 / 1.7 / 4.4 min | 104 / 107 / 41 | 34.6 / 17.8 / 6.9 (4 / 3 / 3; the threads' own 2 a day) | 37 / 67 / 172 s |

The days are short because the driver goes straight to the thread, so the rates are high and rest on few events (2 or 3 a day).
In brackets the notices themselves: the threads' own are one or two a day, the rest are sleep, tolls, needs and proclamations.
On these two runs 11 of 39 and 14 of 48 walks were finished by stepping the body where the keys got stuck.

## For the PC to look at (no frames were taken here)

Seed 11, old_empire. Everything stands by `StandIns`, so only with a display.
1. Day two, west road (-46, 3), after 20:00, looking north-west: the light at the barrow (about (-220, -166)), on for 12 s, dark
   for 10 (`beacon` in the data: colour, size, reach). Is it seen from the road, and does it look like a lamp? By day: oil, a lantern prop.
2. The barrow (-220, -166) at 18:50 and after dark: the old woman, the lamp between her feet.
3. Day three, the town green (-3, -3), 07:20: the one who tells of it, and whether she stands clear of passers-by.
4. Seed 13: Gallows hill, the child in front of the sleeping soldier. **The soldier has no body**: a person lying under a cloak.
5. The dog (species `dog`) stands; it should lie, with a wire. The satchel is a sack, the footprints a basket: props wanted.

## Not proved

- Lapsing after days left alone, and the dangers an end leaves on the road, are proved by rules only, not walked.
- Each thread was played through its place at least once (the dog on seed 5, freed by the call), but not every one of the 16 ends.
- Other worlds than old_empire, and `REALM_REGION=1`, were not played.
