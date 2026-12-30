# Cloud U: the laws of a realm

Branch `claude/cloud-u-laws`. Spec ledger G073, G074, G075 and V155 (the laws' half). Headless Linux, no GPU: nothing here
judges the look. **`chronicle/` is not changed.**

## Before

| Thing | What was found |
| --- | --- |
| `data/cultures/<id>.json` `law.policy_bias`, `_shared.json` `policy_tags` | read by `NotablesV2Sim` for a check of its own tags; by nothing a player reaches |
| `NotablesV2Sim` policies | six policies on synthetic notables behind the F-key pages: another world's rulers. Left alone; no word of it reused |
| Toll and tithe | came to every realm alike, by the calendar; the toll was three coins and a toast |
| `magic.legality` "culture" | read as "free" everywhere; a plain spell was never asked about |

## What a realm has now

`RealmLaws` (`game/world/realm/realm_laws.gd`) is a pure function of the world seed, the realm (id, government, people) and its
ruler (id, traits). Nothing is simulated and nothing about the laws is saved.

- **Three or four customs**, drawn once for the realm by its people's `policy_bias` (squared) and its government.
- **One or two laws of the ruler's own**: the ones the ruler's traits like best. The greedy one tolls, the pious one tithes.
- A new ruler replaces the old one's own laws: at most two in and two out; the customs stay.
- Each law has a name in the people's words (eleven peoples, twelve laws), what it asks, why it stands, whom it pleases and galls.

The people are those of the realm's seat where the valley's map knows it, else the Chronicle's `culture_index` read as every
other part of the game reads it (`HeraldryGenerator.culture_id_from_index`).

Numbers: `data/politics/realm_laws.json`. Words: `data/themes/fantasy/realm/law_words.json`; another theme ships its own copy or a
layer over it (`"layer": "over_default"`). The words file is left out of the shipped caches' key (`ShippedCache.DATA_SKIP`).

## The twelve laws and what each changes

| Law | Effect in the walked town | Where it is met and named |
| --- | --- | --- |
| tolls | the bridge asks once a day; the ruler's greed moves it from half to double. No such law: a free bridge and no warden | the warden stops you (below), the notice at arrival, the market's line |
| tithes | the collector comes each week; piety moves his rate from 0.6 to 1.8 of the realm's. No such law: nobody comes | he crosses the square to you, the notice board |
| curfew | 22:00 to 5:00: a guard within 7 m who sees you out of doors in the town stops you. A torch or lantern in the pack, or a place in the host, answers him; "I am going in" once, for an hour; 6 copper; walk on and 12 are posted on your name (paid at the assize) | the bell's words, the guard's card |
| magic_license (beside the four to six) | **one law on spells with cloud SK** (`MagicLaw`): it stands exactly where that people asks a licence for some school, as the first custom, and is never drawn. A spell that can hurt, seen, is warned of once, then a crime at 25 copper; a forbidden one 40. The licence (50 copper, 90 days) is the same one at the notice board and at the assize (`SpellCraft.licence_until`) | the clerk at the notice board, the assize, the arrest card |
| forest_law | taking game (the wood, the hunting grounds, the snares) without leave: a forester sees it 35 times in 100, and then 18 copper on the watch's sheet. Leave: 12 copper, 30 days | the hunt's card and its answer, the arrest card |
| guest_right | the Flagon's bed at 60 in the hundred; nobody is refused a bed or taken from one for a warrant | the morning's words |
| open_market | goods 6 in the hundred cheaper, a quarter more of them | the stall's card, the market's line |
| guild_charter | goods 6 in the hundred dearer, fewer of them (never beside open_market) | the same |
| conscription | the serjeant's bounty and the deserter's fine half as much again | the terms' card |
| water_rights | a bucket from the well costs a copper; an empty purse drinks free | the prompt and the answer |
| blood_price | assault, wounding and killing are fined at half | who saw you, the arrest card |
| alms | a purse under 10 copper may ask 6 at the notice board, once in 7 days | the laws' page |

**The page:** the notice board, "Read the laws of ..."; from it the other realms' laws by name.

**A change** (a new ruler, a new crown over the town) is cried once: the notice board, a notice, a rumour, with the new
ruler, each law that comes with its motive, each that is struck out. `RealmLawBook.check`, on every step of the clock.

## Stopped, and asked (G075)

The warden steps into the road when you come to the bridge owing a toll; the collector, once he has stood by the board,
crosses the square to you if you owe. The card names the law and waits: you do not move while it is open, and he stops
1.7 m short of you and is solid.

| Answer | The bridge | The tithe |
| --- | --- | --- |
| Pay | today's toll and all that is owed from before | the due; it enters the realm's treasury |
| No coin | written against you, asked for the next time | he takes what you have, the rest is arrears |
| Refuse | the sum stays owed, a deed against your standing with the realm (a graver one the second time), talk | arrears with a surcharge, the deed, unrest in the town, the ruler's regard, each by the size of the sum: the whole from 50 copper on, a tenth for five, more for who has refused before (`refuse_whole_cp`) |
| Walk on without a word | the same refusal, and he calls it after you | the same |
| Turn back the way you came | nothing; asked again when you come again | (walking off is a refusal, and closing the card says so) |
| Never met him | nothing | nothing is owed for that visit; the next collector asks anew, once |

A refused toll does not move the Chronicle's unrest: five points of unrest a day for two copper would be out of all measure.

## Why (V155)

`RealmLaws.motive(act, traits, ruler)`: the loudest lean of the ruler's traits speaks, with the act's own reason for that lean or
the lean's general one. Used for every law that is the ruler's own, for the cry, and for the household decrees (raise and
lower the taxes, seek peace, muster, walls) in the notice, the rumour and the decree's own answer. Declarations of war are
the other part's.

## State

`RealmLawBook`, GameSession subsystem `realm_laws` (NOTB): the book last cried; per slot the licence, the leave, the last alms, the
night's curfew. A save without it loads, and nothing is cried. Owed tolls are in `realm_collectors` as before.

## Tests

| Test | What |
| --- | --- |
| `tests/laws/test_realm_laws.gd` | pure, a second or two |
| `tests/laws/test_realm_law_book.gd` | a live Chronicle, no scene: effects, slips, saves, real successions cried |
| `tests/laws/test_laws_journey.gd` | from New Journey by keys: the page, the toll, the licence, the curfew, the well, F5/F9 |
| `tests/laws/test_stop_and_ask_toll.gd`, `_tithe.gd` | from New Journey by keys: pay, refuse, walk off, turn back |

**Changed, with the reason:** `tests/world/test_m_collectors_live.gd` pins the two laws (which realm has them now follows the
seed), counts the ruler's greed and piety in its sums, answers the warden instead of being charged by standing on the
bridge, and has a new leg, C11: without the laws, no toll, no warden, no collector.

On `claude/cloud-u-ready` (12-23): `test_realm_laws` 30/30, `test_realm_law_book` 39/39, `test_laws_journey` 39/39, `test_stop_and_ask_toll` 24/24, `_tithe` 11/11. On `claude/cloud-u-next`: see STATUS_U.

## Proposed for the Chronicle's binding (not made here)

The ruler's traits are read out of `get_notables(0)`, every living notable, once an hour of the game clock. One line in
`Chronicle::get_realms` (`chronicle/gdx/src/chronicle_gd.cpp`, after `d["leader_name"]`) would make that needless:

```cpp
        if (f.leader && w.person_exists(f.leader)) {
            PackedInt32Array lt;
            for (int i = 0; i < chr::NUM_TRAITS; ++i) lt.push_back(w.person(f.leader).traits[i]);
            d["leader_traits"] = lt;
        }
```

## Missing bodies

- No clerk stands at the notice board: he sells the licence and gives the alms on a card only.
- No well-keeper stands by the well, no forester in the wood.
- The licence and the hunter's leave are slips on the card, not things in the pack.
- No bell is seen or heard at 22:00 for the curfew: its words only.

## To photograph on the PC

1. The laws' page (six laws, scrolled and unscrolled) and the other realms' page.
2. The warden in the road before the player at the bridge, card open; the same from behind him.
3. The collector crossing the square, then asking.
4. A guard asking after 22:00, by the light he carries.
5. The arrest card with "The law" on it.
6. A new ruler's cry on the notice board.
