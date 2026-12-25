# Things worth wanting (cloud W, 25 December)

The lead's order after QA's AUDIT_11: "he owns after four days what he began with, and nobody offers him anything better to want". Now each country has three to five things one can see, name and
save for, each to be had in one place only, because of what that place lives by. Branch `claude/cloud-w-worth-wanting`, on batch 10.

## What he meets
1. **Somebody has one.** In each place near by, one grown person for each neighbour's thing. He says so by himself, once, in the place of his small word, never on top of a village's matter; after that he can be asked "Where does one
   get a fold's cloak?" He names the keeper, the house, the price, and it is on the map. In Belorgard: Tessa, Wendel and Sergeant Pike.
2. **It hangs where it is made.** The keeper's card says so above the greeting ("Somebody has emptied a jug over it to show the custom, and the floor is wet and the cloak is not"), and has a row for it with its price.
3. **Its page** says what it does, the price, about how many good days' work that is, and how much is wanting.
4. **"Set your heart on it":** marked on the map, and he is told once when his purse is deep enough.
5. **The price is the price:** no season, no haggling. It is made again after twenty days.

## The things
The price in honest days of 75 copper (a good errand, a day at the forge). All numbers and words: `data/themes/fantasy/towns/saved_for.json`.

| Thing | Where one lives by | Price | Days | What it does (measured by the test) |
| --- | --- | --- | --- | --- |
| nailed boots | quarry, mine | 160 | 2 | mud and snow hold him half as much |
| pilgrim's ash staff | pilgrims | 180 | 2 | his wind lasts a quarter longer |
| oiled coat | fishing, salt | 210 | 3 | six tenths of the rain runs off; warmer than a wool coat |
| fold's cloak | sheep, herds | 240 | 3 | the same, and the warmest cloak there is |
| wolfskin coat | trappers, herds | 290 | 4 | the warmest thing there is |
| drover's saddle | herds, farms | 300 | 4 | the horse tires a fifth more slowly, the seat is surer; not sold at Harrow's |
| sworn scales | market, bridge | 340 | 5 | keepers' houses ask a twentieth less (not the market stalls) |
| bed for life | any place with an inn, inns' towns first | 360 | 5 | room and supper there, free, every night |
| heartwood bow | wood, trappers | 420 | 6 | strikes harder than any bow on a rack |
| a hive row, half a plough team | orchard; farms, mill | 450 | 6 | 6 copper a day are laid by there, ten days at the most |
| {town} blade | forges, mine, garrison | 520 | 7 | bites deeper than any arming sword on a rack |
| share in a boat, a millstone, a salt pan | fishing; mill; salt | 600 | 8 | 8 copper a day, the same way |

**No way to get rich.** No keeper gives as much for one as it cost, in the dearest market (row SV6). A share is back in 75 days at the earliest, and one must go and fetch it. What a thing does is what a blessing of the wild does already, by the same numbers, and never both on top
of each other (`ValleyPlaces.felt`), so nothing new has to be balanced.

## Where they hang
`saved_for_table.gd`, six countries, before bow, cloak, furs, boots, saddle and team were let hang at an inn too (so a hamlet without a shop has its own thing now, where the table says a bed). A player's own journey may lay other places than this tool.

| Seed | What one can save for |
| --- | --- |
| 1 | Wilaemere (wood): a heartwood bow. Belorgard (farms): half a plough team, a drover's saddle. Uliias (fishing): a share in a boat, an oiled coat |
| 2 | Zanomar (fishing): a share in a boat, an oiled coat. Bramunstead (wood): a heartwood bow. Halarven (quarry): a pair of nailed boots |
| 3 | Ulormund (farms): half a plough team. Zanodor (herds): a drover's saddle, a fold's cloak. Eliford (wood): a bed for life |
| 4 | Drailbrook (wood): a heartwood bow, a bed for life. Ashebrook (fishing): a share in a boat, an oiled coat. Halilbrook (sheep): a fold's cloak |
| 5 | Caeloford (wood): a heartwood bow, a bed for life. Morowyn (herds): a drover's saddle. Wiliaven (fishing): a share in a boat, an oiled coat |
| 6 | Elunstead (wood): a bed for life. Variagard (mill): a share in the millstone. Belunric (trappers): a wolfskin coat |
| 1, by keys | Fenothas (wood): bow. Ithenholt (fishing): boat, oiled coat. Draunbrook (mill): millstone, bed |

## For MQ: what one village matter in three may pay with
Ten gifts, by the village's niche, with their worth in copper; all under two honest days. The niche is `rec["niche"]` of the settlement's record.
- What there is: `SavedFor.gifts_of(niche)` -> [{id, worth, a ("a {town} knife"), ...}].
- To give it, one call for all: `TownSavedFor.give(lv, id, settlement_id, by)` -> {ok, name, item_id?}. An item lies in his pack, a bed or a share there is his. `by` (may be left out) is the maker: "Maronia" gives "Maronia's knife", and
  that is the `name` your words say. It takes the ids of the gifts below and of the things above alike.
- **MQ's three wishes (20:16 UTC).** cloth: `cloak` is worth 240, three good days; for a matter rather `mantle` (45), which sheds the rain too, or the cloak with the coin taken off that end. iron: `knife` (60) with the smith's name; `steel`
  (520) is too much. trade or stone: `bed` (360, once in a journey) is real: room and supper free, every night, if that place has an inn or tavern. A share in a pony does nothing yet; do not offer it.

| Id | He gets | Villages that live by | Worth |
| --- | --- | --- | --- |
| `knife` | a {town} knife, of steel and well made | forges, mine, garrison | 60 |
| `hatchet` | a {town} hatchet | wood, farms | 50 |
| `mantle` | a greased mantle; it sheds the rain as the cloak does | sheep, herds, salt | 45 |
| `gloves` | a pair of good gloves | trappers, quarry | 40 |
| `lantern` | a horn lantern | pilgrims, bridge, mine, fishing | 25 |
| `buckler` | a buckler with a dent in it | garrison, forges | 60 |
| `tunic` | a feast-day tunic | sheep, market | 60 |
| `draught` | a healing draught | orchard, pilgrims, salt | 40 |
| `stick` | a stout ash staff | farms, mill, orchard, bridge | 45 |
| `herbal` | The Lesser Herbal, a book | market, fishing | 30 |

## Wishes: the bodies
The words are there; nothing is drawn yet. `TownSavedFor.house_of(tl, lv, sid, id)["pos"]` is the door it hangs at. The coats, cloak and boots show on him already, in the figure's own cuts and colours.
- **Weapons:** the blade on two pegs over the smith's fire, no gilt; the heartwood bow, half red and half white, unstrung in a corner; the drover's saddle on a rail and on the horse; a tall ash staff with a tin badge.
- **People:** the cloak in heavy grey wool with a greasy shine; a coat of grey wolfskin; a yellow oiled coat; boots with nails in the sole. Whoever owns one should wear it: `TownSavedFor.of(lv).owned_by(tl, lv, key)` -> {sid, id}.
- **CT:** a board with ten names over the inn's stair; the half model of a boat; twelve rings on the mill's beam; a glass case with scales.
