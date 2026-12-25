# The places of magic among the 88 (SK, order of 24 December, 17:30 ET, point 2)

Data `data/surfacing/old_rites.json` (rules, prices, wins, all words), script `game/world/wild/places/old_rites.gd`, what stays to be seen `game/world/pois/bodies/sk/old_rites_marks.gd`.

## What was wrong
A place's card is its template's. The twelve wonders share one: a rite for a day's blessing, a rest, a look. The haunts share another. Thirty-three blessings have seven effects. What he did was forgotten after eight days.
**No place knew that he can cast.** Only the shrines taught (Sanctity, by a vigil).

## One rule for all: an old rite
One thing that can be done at this kind of place and at no other, on top of the card that stands. Some ask for a spell, laid with his own cast key on the thing itself, at the place's own hour; some are a choice on the card.
The card says what people tell of it, so that it can be found out; it does not say "cast Storm here". A wrong spell or a wrong hour is answered in a line. Each has a **price**, a **win**, and is done **once and for good** at that place:
the store keeps it (`rite_<id>`, LAIR), the body shows it, the card speaks of it, people talk of it.
- **Won is only what the game has:** each of the schools and shapes a caster can learn has one place in the world that gives it, for no coin (Rot stays the alley's). What he knows already becomes practice.
- Where there are two ways, one shuts the other.
- In a journey without magic no rite is offered. A new kind is a row of data; the test walks it without a line more.

## The thirteen
| Place | The rite | Price | Won | Stays |
|---|---|---|---|---|
| standing_stones (always in Belorgard) | Storm on a stone at dusk | a third of his health, half as much again in iron | **the Sigil** | the sign burns on every stone; at home a low light over the ring |
| wishing_well | Tide into the shaft: the water rises with everybody's coins; then **take them** or **give one back** | an ill omen for three days; or a copper | thirty coppers; or a week's small wish, practice | dry, and it grants no more; or brim-full |
| fairy_ring | step inside, by night | a day and a night go by | **the Mantle**, three days' luck | his footprints, green |
| ice_shrine | **Flame on the ice**, and she is free; or **a night on his knees** beside her | an ill omen, and nobody can pray there again; or 40 % of his health and seven hours | what was in her hands; or **Frost** | the ice empty; or a third pair of hollows |
| glass_garden | Flame on a broken frond | 30 % of his health | **the Fan** | the frond glows from within |
| resonance_spire | Storm, while there is a storm | a third of his health, worse in iron | **the Line** | a light in the crystal |
| skyshard_isle | pull at the torn chain | an hour, 30 % | **Stone** | the chain goes down into the ground |
| mirage_pool | Tide into the dry bed | three hours | **the Wall** | green in the bed |
| mirage_shrine | go in while it is there, and stay | a day | **Sanctity** | his jar, there at noon too |
| inverted_waterfall | Frost on the rising water | 30 %: it lets go under him | a crystal core, practice | a collar of ice |
| spore_shrine | breathe it all in | eight hours, 20 % | three places he had not found, practice | a small new cap |
| sulfur_vent | Flame into its breath | 45 % | a pouch full of Flame's stuff, practice | the crust burnt black |
| haunted_manor | Sanctity in the hall, by night | 30 % | an old amulet, practice | no window lit any more |

Not here, and why: **hanging tree, altar, witch's hut** are the other SK session's (`PLACES_OF_MAGIC.md`); **necromancer's tower, blight heart, geode** have DB's dungeon and lord behind them; wayside shrine, elder tree, hot spring, grotto, oracle have an act of their own already.
Prices and practice are first guesses. The rites hurt but never kill (he keeps the last point), and none is offered in the middle of a fight; a spell laid on the thing in a fight counts, and only a line is told.

## Proof
- `test_sk_old_rites` 5/5 (rules; six planted faults named; what stays is seen on six seeds of each; nobody is stuck by it).
- `test_sk_old_rites_live` 8/8: New Journey, his own keys for staff, spell and cast; quick load to before it leaves nothing; quick save keeps all, body for body.
- `test_sk_old_rites_all` 40/40 in two halves: every rite, its wrong hour, its price, its win, its card and its body.
- `test_sk_old_rites_country` 8/8: in the open country (seed 5) at places the country laid itself, a fairy ring and a wishing well: done, left 600 m behind, found as he left them, kept by quick save and quick load.
- **Set, not walked:** in the other live tests Belorgard's places wear the kinds in turn; in all of them he is set down a few metres off and walks the rest. **Nothing is GPU-verified.**

**The PC, please photograph** (`body_studio.gd -- kinds=<kind> rites=<id>`): the stones at dusk (`wake`), the well (`raise,take` and `raise,give`), the ice (`free`), the frond at dusk (`heal`), the isle's chain (`moor`), the manor at night (`rest`). Mine: `bodies/old_rites.jpg`, llvmpipe / NOT GPU-verified.
