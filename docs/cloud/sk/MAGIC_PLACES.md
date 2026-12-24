# The places of magic among the 88 (SK, order of 24 December, 17:30 ET, point 2)

Read in the code of `claude/cloud-y-bodies` 160ff2af8 with SK's magic aba03d2b8 (`data/surfacing/wild_places.json`, `wild_places.gd`, `valley_places.gd`). First draft, 2026-12-24 22:31 UTC.

## What is wrong with nearly all of them
A place's card is its template's. The twelve wonders below share one: a rite for a day's blessing, a rest, a look. The haunts share another: listen, light a candle, take what is left. Thirty-three blessings
have seven effects. What he did is forgotten after eight days (the body) or when the mark runs out (the store). **No place knows that he can cast.** Only the shrines teach (Sanctity, by a vigil).

## One rule for all
**An old rite:** one thing that can be done at this kind of place and at no other, on top of the card that stands. Most ask for a spell he already has, laid with his own cast key on the thing itself, at the place's own hour;
some ask for no spell. The card says what people tell of it, so that it can be found out; it does not say "cast Storm here". Each has a **price or a danger**, one **win**, and is done **once and for good**: the store keeps it without an end, the body shows it, the card speaks of it ever after.
- **Won is only what the game has already:** the four schools and five shapes a caster can still learn (`walked.json`), practice, a real good. No new skill, no new school. What he knows already becomes practice instead.
- Where there are **two ways**, one shuts the other.
- One file of data (`data/surfacing/old_rites.json`), one script (`old_rites.gd`), one test for all kinds, a planted fault each. A mod can give any of the 88 a rite.

## The table
Poorest first inside each batch. "Home" = can stand in Belorgard's own valley; the others only in the open country.

| Place | Today, on its card | What is missing | The old rite | Price or danger | Won | Stays |
|---|---|---|---|---|---|---|
| **Batch 1: a staff's first three spells are enough** | | | | | | |
| standing_stones (home, always there) | touch the stone at dusk, rest, look | nothing in it is the stones' own | **Storm on the king stone at dusk** | the stroke comes back through him, worse in iron | the Sigil | the stones carry its light |
| wishing_well (home) | a copper and a wish, rest, look | the wishes at the bottom are only words | **Tide into the shaft: the water rises with everybody's coins on it** | take them: ill luck, and it never grants again; or give them back | coin, or a week's wish | dry and dark, or brim-full |
| fairy_ring (home) | bread by night, rest, look | one may not step inside | **step inside, by night** (no spell) | a day and a night go by out there | the Mantle | his footprints in the ring |
| ice_shrine | candle, prayer, vigil | the saint in the ice is scenery | **Flame on the ice, and she is free; or a night on his knees beside her** | the shrine is ended, and people mind; or the cold bites him | what she held in her hands; or Frost | the ice empty, or a third pair of hollows |
| **Batch 2: ground that is cursed or haunted** | | | | | | |
| sacrificial_altar (home) | listen, candle, take the knife | nobody can end it | **Sanctity on the bowl; or his own blood in it** | Will that is slow to return; or health, and an ill omen | practice; or Rot, without the alley | the bowl white, or wet |
| hanging_tree (home) | listen, candle, take | the ropes cannot be answered | **Flame on the ropes by night** | who hangs there comes down first | practice; the road is quieter | the tree burnt, no ropes |
| haunted_manor | listen, candle, take | the last lord cannot be met | **Sanctity on the gallery, by night** | he does not go quietly | the lady's ring | windows without a light |
| necromancer_tower | listen, candle, take the book | the cold lantern burns whatever one does | **put the lantern out (Tide or Sanctity); or read by it till dawn** | his dead rise; or a bite of his own health and the town's dread | practice; or Rot | the lantern dark, or brighter |
| blight_heart | listen, candle, take | "slowly" is never seen | **Sanctity on three different days** | each time the blight bites back | the land itself | black, brown, green |
| **Batch 3: SK's eight** | | | | | | |
| spore_shrine | dust, prayer, vigil | - | breathe it all in: a night's dream of a place not yet found | helpless till morning | the farthest place of magic on his map | a new small cap where he lay |
| glass_garden | listen, rest, look | - | Flame on a broken frond: it runs and heals | the glass bursts if he comes again with Storm | the Fan | the frond whole and red |
| resonance_spire | hum, rest, look | - | Storm while a storm is on: the lost rod answers | the stroke leaps to iron | Storm bolts practised | another note, another figure |
| skyshard_isle | chain, rest, look, a chest | - | Stone on the torn chain: the isle is moored | a long way down | Stone's practice | the chain whole |
| inverted_waterfall | drops, rest, look | - | Frost on the rising rope: a stair of ice for a minute | it lets go under him | what lies on the isle above | - |
| mirage_pool | wait, rest, look | - | Tide into the dry bed: for an hour there is water | wild things come to drink too | a full skin and a trail of game | a green rim |
| mirage_shrine | bell at dusk, rest, look | - | go in at dusk and stay while it goes | he comes out at dawn, somewhere else | he may choose where: a shrine he knows | his jar among the others |
| sulfur_vent | scrape, rest, look | - | Flame into the breath | it goes off | a pouch full of Flame's stuff | the crust burnt black |
| **Batch 4: only if the first three are whole** | | | | | | |
| giant_tree (home), hot_spring (home), waterfall_grotto (home), wayshrine (home), oracle_cave, witch_hut, geode_grotto | each has something of its own (starlight, the ledge, the bathers, the wise woman, a dungeon) | least | - | - | - | - |

Not SK's to touch: `crypt`, `barrow`, `ossuary` and the other graves (DB, DG), battlefields (DG).

## Contract asked of Y
One line in `PoiBody.make`, after the kind's `draw`: a place whose store holds a rite is handed to `old_rites_marks.gd`, which draws on the finished canvas at the kind's own hooks. So no other lane's script is edited.
Two of `ValleyPlaces`' functions get one line each: the card's choices, and what a choice does. DB and CT: the hooks `act:lay`, `act:take`, `act:listen` of your haunts are where the rites are done; please keep them.
