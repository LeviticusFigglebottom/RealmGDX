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
in the running game). **Not of this:** the greeting before it is the dialogue service's; 47 of 120 greetings came a second time.
**The past:** a fire, a sack, a conquest, a hungry year, a sickness, a flood, a raid, a lost caravan, a drought, ore, a battle: from the Chronicle's own events there within 70 years (`past_of`), told by those who were six or older then as their own, by the others as hearsay.
