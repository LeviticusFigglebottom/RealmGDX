# What the people of a country town say (cloud X, `SettlementVoice`)

QA AUDIT_9, point 3: twenty people of Evebrook had five sentences between them, the children too (`settlement_talk.json`, `count` 4 to 8 a town).

**Now** each says a thing of their own as a talk opens: by age, calling, household and house, by the hour and the rain, by the town's own matter
(famine, plague, war, siege, fire, unrest) as it touches them, and of a shop with its keeper, the next town or a wild place in reach. The older lines of
the place stay under "Rumours?". A child no longer speaks of prices or proclamations.

- The lines: `data/themes/<theme>/settlements/voices.json`, 144 rows; its `doc` says what each key does. Not under `data/world`: that folder is the key of the shipped caches.
  A theme without rows keeps the old talk (prehistoric).
- The rule: `game/world/settlement/settlement_voice.gd`, pure. Within a day no sentence comes twice in a place, and no row while another fits; nobody begins the next day
  with the same; a row heard in another town comes later. At least 40 % of what is said names somewhere to go, and in a dearth at least 30 % is of it.
- A shop is only named for food where its kind sells food, and nobody is sent to their own door.
- Nothing is saved: what was said today is forgotten when the journey is opened again.

**Proved:** `test_settlement_voice` (nine places, two days, a famine; the old talk fails by the same measure) and `test_town_voices_live` (seed 1, the three places, 120 talks
in the running game). The greeting: see below.
**The past:** a fire, a sack, a conquest, a hungry year, a sickness, a flood, a raid, a lost caravan, a drought, ore, a battle: from the Chronicle's own events there within 70 years (`past_of`), told by those who were six or older then as their own, by the others as hearsay.

## Who remembers him (`TownMemory`), and the greeting

- **What is kept,** per player and town, by the person's name: met, bought (with what), sold, slept, paid, caught, helped; and by the whole place: the house he bought, the horse,
  a trouble he saw to, grain he brought. Saved (`PLYR`, `town_memory`, docs/SAVES.md). Noted where it happens: the stalls' card, the inn's bed, `TownLife.buy` and `do_act`, the horse
  market, a town's matter that ended well, the grain cart, a house bought. Anybody else calls `TownMemory.note(session, slot, sid, name or TownMemory.ALL, kind, what)`.
- **What is said:** the next talk opens with it in place of the greeting, the weightiest first, a thing once a day and three times at most (lines: voices.json `remember`). A new
  deal is worth a new word. Thefts seen stay `ValleyLawTowns.what_saw`'s.
- **The greeting:** when a place has heard the usual one today, another in the speaker's own way (voices.json `greet`, by age, hour and rain); when those are used up they come to the point.
- **A keeper at the stall** can be spoken to over it: the row "A word with ...", as at the home market. Since they stand there all day E gave only the wares.

## One tells it, the rest have an opinion (30 December)
`test_life_lines` LN1 was red since 25 December: of what everybody says on one afternoon, more than one sentence in ten came from two mouths or more. The largest part was the matter the town is at (the guild seat): each of nineteen people, asked what it is about, recited the same eight sentences, the three rivals too, of themselves as of strangers.
Now the first one asked on a day tells it whole; whoever is asked after that says in a word of their own whom they hold with (18 lines, `folk_known`), a rival that they needn't tell it again (`self_known`), and where the paper is stands said once a side. The openers have 18 and 14 lines, not six. All in `data/matters/matters.json`.
Measured: 82 of 900 sentences shared (104 of 855 before), of the first seven people asked 8 of 407 (21 of 401). `test_valley_matters` VM40 with a planted fault.
