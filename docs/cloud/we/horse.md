# WE horse: horses as goods (ledger row A17)

Branch `claude/cloud-we-horse`. New: `game/mounts/horse_stock.gd` (breeds, horses, words), `game/scenes/valley/we/horse_book.gd`
(what is remembered, per slot), `game/scenes/valley/we/valley_horse_dealings.gd` (the walked half, a `ValleyLife` provider).
Numbers `data/ai/horse_goods.json`, words `data/themes/fantasy/realm/horses.json`.

## What a player meets
| Where | What |
|---|---|
| Three hitching rails: north-west by the Flagon (-38, -12), by the drill yard (30, 27), east of the market (37, -18), seed 1 ground | Horses of Maelis Pryor (Tally, grey), Ser Aldric (Constance, chestnut), Tessa Merrow (Crumb, black). The key names the horse and the owner; the card says what she is worth, what she is like and how many people could see |
| "Untie her and ride off" | A `Theft` deed (`subkind` horse) by `ValleyDeeds.record`: witnesses, hood, bounty, watch, court are the town's own. Leaving her is nothing |
| The owner | Misses her after 45 minutes, asks aloud, offers 12% of her price in talk (once), knows her within 16 m of clear daylight (`WeatherActs.sight` shortens it), then the watch has it within the hour. A taken horse left standing by her owner is led home |
| Ways out | Tie her up at her rail; hand her over in talk (the charge is lifted either way); pay 120%; sell her to the hooded man (she is bought back after 14 days); stay out of the town; pay or serve the watch (she goes home with them). Maud will not stable her. One he has paid for is his: no key offers to untie her. Under a hood the owner knows only the horse: no second charge |
| His own, left loose 42 m or more from the middle of the town, while the crag's captain lives or the town is besieged | A stranger looks her over (from 16:00): toast, journal, and Maud warns. If she is out at 02:00 and nobody is within 45 m, one chance in three. Never from a stall, never without the sign, never twice in 20 days |
| Having her back | Prints where she stood; Maud, Marta and the market say which way and how far; the whistle is answered in earshot. The man who has her: pay 40%, Maud's word, slip the rope while he sleeps (23 to 4), or fight. After 10 days Maud has bought her and asks 25% |
| Saddlebags (35 coppers, each horse her own, on the stable card) | Opened with the same key behind the saddle; at the shoulder it mounts. An off-body `ItemLedger` container `horse.<id>`: goods and single things, bounded by the breed's load; full bags cost a quarter more wind |
| "See the other horses" at Harrow's Stable | Whisper, a steppe runner (240) and Barrel, a fjord cob (190). Five breeds by people: pace, wind, nerve (seat against a fall), load. Maud tells of them and of whose horses stand about |

## Edits in shared files
`valley_mounts.gd` (bodies made when asked for, the horse he means, names in the words, rows for each horse, `goods` in the save; `owns_horse`
does not count a taken one), `horse_body.gd` (`breed_*`, `laden`), `mount_data.gd`, `valley_mount_save.gd`, `n/valley_saddle.gd`
(breed's seat), `valley_law.gd` (`forgive`, `was_answered`, `fence_thing`, the words "horse theft" and "poaching"), `valley_law_life.gd`,
`valley_talk.gd`, `valley_life.gd`, `tools/ai_props` (models `hitching_rail`, `hunting_post`). A trap met on the way: the orientation line gives Bramble again to a
save that owns no horse, so a stolen horse stays in `owned` and the book says she is gone.

## Conflicts to expect
Lane N (the horse's keep): `ValleyMounts` now has more than one horse; ask `active_horse(slot)` or loop `owned[slot]`, skip `TAKEN` and `is_gone`.
Lane X (law): one crime's fine is clamped to 40 coppers, so a horse worth 280 costs the same as a purse; left as it is, theirs to say.

## Not proved
No frame was drawn: rails, coats, the thief and the forester are headless only. The fight for the rope was ended by the test, not fought.
The owner's talk is opened by person in the test; at her stall the trade card answers the key, so Maelis is spoken to off hours.
