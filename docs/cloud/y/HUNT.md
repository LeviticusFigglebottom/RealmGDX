# Cloud Y: the hunt (ledger A05, with N's G150)

Branch `claude/cloud-y-hunt2`, on `claude/cloud-y-next` `df987def4`. Linux headless; NOT GPU-verified.

Hunting was a row of cards. Now it is one hunt, with bow and body, for every ground whose beast has a body in the game: Stag Hollow
and the warren in the valley; red and roe deer, rabbits, hares and wild boar in the wide country.

## What a player meets

1. **He is sent.** The warden at the hunting ground by the spoor post, (38, 88), sells a bow and says where the deer stand: "Deer by
   Stag Hollow, some 140 paces east. Look for the prints there." The hollow goes on his map; the card says which quick key the bow
   is on and how it is drawn. The spoor post beside him and the hunter's blind say the same, without a card.
2. **He finds the sign.** At the hollow a trail of dark prints and bent stalks leads off through the grass. E reads it, in two lines and
   no card: how many, which way, and what the wind is doing. He need not read it: the prints lead there either way, and to where the
   beasts are *now* each time he reads.
3. **He stalks.** Three to five deer graze 46 to 80 m off. They hear him by his gait (the AI lane's own: 6 m crouched, 10 at a walk, 21
   at a sprint). They smell him down the world's own wind: about 40 m before a fresh wind, not at all against it, half as far in
   rain, 9 m all round in a calm. Heads come up first; he has three and a half seconds to go round. When they go, one line says which it
   was: heard, or smelled.
4. **He shoots.** Lane N's `ValleyHunt`: any arrow, bolt or thrown spear. One that never saw him falls to one arrow; one hit on the run
   bleeds and falls where its flight ends. **It leaves blood to follow** (prints only, with gore off).
5. **He dresses it.** E, 40 minutes: two or three measures of meat and a hide.
6. **He sells.** The produce buyer at the market cross takes the meat and, new, the hides and all game (also what snares and dens gave,
   which no buyer in town took before).

The day's herd is set down beyond its ground as one comes from the nearest town, so that the prints are met before the beasts, and a
frightened herd runs as one: each for itself, two frights had strewn five deer over 140 m and there was nothing left to follow.

A beast taken is one fewer in the ground: Stag Hollow holds ten to begin with and never falls below its two hidden pairs. Hunted that
low its prints are old and no herd stands there until the seasonal logistic (PLACES.md, "The population") has brought some back.

The three red stags of the hollow are the combat lane's bodies, as they were. New: they smell the wind too, and one that falls can be
dressed and counts as one of the hollow's.

## What became of the cards

| Before | Now |
| --- | --- |
| Stag Hollow, the harts' lawn, the roe coppice, the boars' oaks: stalk / read / leave | E reads the prints; the beasts are out there |
| The warren, the hare forms, the burrows: stalk / read / snares / leave | read / **snares, as they were** / leave |
| Millpond reeds, butts, lek, elk, reindeer, goats, otters and the rest | their card still: none of the living herds has their body |
| The spoor post's card, the blind's card | one spoken line each, the same as the warden's |
| The warden's "Hunt the wood (2 hours)" | still there, below "Ask where the deer stand": N's to take away |

## The rules

| What | Mean | What disturbs it | Bound |
| --- | --- | --- | --- |
| The ground's number | the logistic of `wild_nests.json` | each beast shot; season, famine, war | never under two pairs, never over its keep |
| The herd that is met | the number over the hidden pairs, set down once a day | driven off, killed | deer 5, rabbits 4, boar 3 |
| What the buyer pays | hide 12, fresh meat 6, fowl 8 | 5% less for each piece sold lately | never under half; half forgotten a day |

Same seed, same day, same number: the herd stands in the same place after a load.

## Where it is

| File | What |
| --- | --- |
| `data/surfacing/hunt.json` | bodies, distances, noses, prices, every word |
| `game/world/wild/hunt/wild_scent.gd` | the wind between man and beast (pure) |
| `game/world/wild/hunt/wild_tracks.gd` | the marks on the ground: a list, and a MultiMesh a kind |
| `game/world/wild/hunt/wild_hunt.gd` | the herd of a ground, ears and nose, the counting, reading, the way in, the buyer |
| `valley_places.gd`, ground parts | ticks it; E on such a ground reads; no stalk choice there |
| `wild_places_store.gd` | saves what lies killed (`lies`) and what the buyer took (`hides`); absent in older saves |

A new beast is one word in `bodies` once `WildlifeHerds` has a species and `land.json` `stalk.beasts` an entry for it.

## Outside lane Y's ground

- **N**, `valley_hunt.gd`, brought over whole from `claude/cloud-n-hunt` (cherry-pick of `cb3df7811`; its tests and note too): `_fall`
  is split into `lay` and `show_body`, so that what lay there can be put back after a load; `dress` gives the hide.
- **N**, `valley_land.gd`: `is_bow` and `string_bow`; the warden's bow is a real one (`tools.bow.weapon` in `land.json`; it was a bundle that
  could not be shot, and a bundle in an old save is strung when he asks); the choice "Ask where the deer stand"; the buyer's row for
  hides and game.
- **W/N**, `valley_economy_binding.gd` `open_rehost`: one line, the post and the blind speak.
- Used, not changed: `WildlifeHerds` `add_crossing`, `remove_herd`, `animals`, `_bolt`, `_place_ok`, `_ground`; `ValleyCombatEncounters._stags`.
  AI and combat lanes: please keep these, or say so.

## For N: what I propose for G150

1. Take away the choice "Hunt the wood" (`card_spec` and `_choose` in `valley_land.gd`, `_hunt`, the stock `hunt`): it gives meat for two hours
   on a card. I left it, since four of your tests and the week's balance stand on it.
2. `ValleyWeave` hears the choice `hunt` only; a beast dressed says `dress`. Neighbours do not yet remark on a real hunt.
3. The road's salt merchant still buys a hide (about 10). I would leave him: he is met, not sought.

## For the PC to photograph

(1) Stag Hollow, (140, 94), 08:00, from (134, 90): do the prints and bent stalks show in the grass
from standing height, and lead the eye? (2) Beside the herd, crouched, 15 m off: heads up in the wind. (3) A deer hit on the run: is the
blood seen at dusk, and is it right for gore "low"? (4) The dead deer on level and sloping ground. (5) A red stag shot: 40 s after the
fall the encounter takes its body and the carcass takes its place; is there a jump?

## What is proved

On `f138d188f` (after it only this document and the journey test), headless Linux, 0 script errors:

| Test | Result |
| --- | --- |
| `test_wild_hunt_journey` (New Journey, keys: warden, prints, wind, stalk, shot, F5/F9, dressing, buyer, a hollow hunted out) | 13/13 (with HJ5b, the noise, added after that commit); one arrow from 14 m; planted: no nose, no growth |
| `test_wild_places_journey` / `test_wild_country_nests` | 13/13 / 8/8 |
| `test_n_hunt_e2e` / `test_ws7_economy` / `test_grounded_props` | 7/7 / 57/57 / 62/62 |
| `test_wild_hunt` / `test_wild_nests` / `test_n_orders_e2e` | 8/8 / 12/12 / 9/9 |
| `test_wild_places_data` / `test_n_land_unit` (before the herd's repair, which touches neither) | 14/14 / 32/32 |

Set by code in the journey, and said there: the hour, a fresh west wind, one placing upwind and one in the lee, the arrow that only wounds.

**Not proved:** any frame; the hunt in the country by keys (only its grounds and rules); a hunt from the saddle, or with a crossbow or
spear, by keys. The noise has no planted fault of its own: it is told from the wind by the lee side, and from silence by the crouch.
