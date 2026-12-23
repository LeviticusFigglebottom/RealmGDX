# Lane N's services in any town, by role (branch `claude/cloud-n-roles`)

A new world begins in a village of the country. What lane N keeps for the player there is found by role and town, through
the one lookup (`TownDuties`, cloud W; `data/themes/fantasy/towns/duties.json`). Belorgard keeps its places in the open.

Base: `claude/cloud-n-full` 313e520e7 with `claude/cloud-w-duties` c34393bd9 merged. `claude/cloud-x-roles` holds W's branch
but is itself unfinished (its own law test 11 of 13) and does not merge cleanly either, so W's was taken. X's way of a row that
opens its own card (`opens`, `home`) is followed word for word; the two meet in `town_duties.gd` in `_home_place`, `_offered`
and `choose`, and each keeps its own names.

## What a player meets

Press E at a house's door by its hours. The card has the house's own shelf, and these rows:

| Duty | First house that has it | Row | What it does |
| --- | --- | --- | --- |
| `healer` | hospital (its own acts, no row), apothecary, alchemist, temple, bathhouse, inn, tavern, shop, stable, smith, mill | Have your hurts seen to | wounds dressed by what is missing, half an hour; with full needs the remedies for what he has, never under the house's own shelf price, dearer while the plague is there |
| `meal` | inn, cookshop, tavern, bakery, shop, mill | none: on the shelf already | |
| `bed` | inn, tavern, lodging house, temple, cookshop, shop, stable, smith, mill | Ask for a bed, or a seat by the fire; at an inn: Sit by the fire a while | the hours to sit out; where the house lets no bed of its own, one for 6 to 12 copper. One sleep a night by the same rule as every bed |
| `table` | tavern, gaming house, inn | Sit down to dice or cards | the Flagon's rules; the share is that keeper's by nature; a cheat is barred in that town for some days, its word of him and the keeper's friendship fall |
| `barrel` | tavern, inn | Step up on the barrel and perform | tunes, tales, or a ballad: that town's ruler, its first fire, its own trouble from the Chronicle. One paid set a night, wherever he is |
| `buyer` | shop, market hall, inn, tavern, cookshop, stable, mill | Ask what the neighbours are short of | a wish of one of the town's keepers by name, at that town's full worth. Selling itself is on the shop's and the stalls' cards already |

The wait key works anywhere. With full needs the well on a town's square gives clean water.
The fever's sentences take the home town's name and its healer's from the world's records.

## Counted: 42 generated towns of ten peoples (`test_n_roles_count`)

Fourteen hamlets, villages and towns each, in 14 worlds. None lacks a healer, a meal, a bed, a table, a barrel or a buyer.
Who does it: healer: temple 15, apothecary 11, hospital 8, alchemist 1, and in 7 hamlets only the taverner; meal and bed: inn 28, in all
14 hamlets the tavern (a bench, not an inn's bed); table and barrel: tavern 42; buyer: general shop 42. 19 squares have no well
(the test names them); a well is no duty of anybody yet. Worldgen's duty list (`prod-worldgen-duty`) gives villages an apothecary
or a hospital of their own; the kinds here are the same, so nothing has to change when it comes in.

## What is bounded

One promise at a time, one gap between wishes, eight rounds and 100 copper a night and one paid set a night, all towns together.
Fame of a town moves by 1 a song, 2 a kept promise, 4 down for a cheat.

## Not done, and what is missing

**Courting and a wedding with a resident of a country town.** The people are real persons in name, home and work
(`SettlementCrowd`, `SettlementPeople.cast`), but:
1. their talk (`SettlementTalk`) stands on a store of its own for each town (`books`), made anew on every load and not saved.
   Opinions of the player die with it, and its Person ids are not those of the one store `FamilyHeirPetsSim` keys suitors by.
   `ValleyLawTowns.enrol` on cloud X's branch enters a townsman into the one store as a visitor: that is the way in. Needed
   beside it: a suitor or spouse is never let go again by `_make_room` (GUESTS_MAX).
2. the Court row hangs in `ValleyTalk._decorate` / `_scene_choice`; `SettlementTalk` has no hook for a lane's rows.
3. a spouse moves in by `ValleyResidents.Agent.person.home`. `SettlementCrowd` cannot take a resident out of its cast or give him
   another home, so a wife would stand in two places. Needed: `SettlementCrowd.moved_out(key)`, saved.
4. the green is there (`settlement_recs[].pos`, `centre_pieces`), and so is the day's rule for the wedding.
To be begun once X's branch is in the feeder. Nothing half done was left in the game.

**A plot near any town.** Not begun; the plan:
1. `ValleyHomestead` asks `sites_for(settlement)`: Belorgard's four from the data, else four wants along the town's real streets
   (`rec.streets`, `real`), a little past `max_reach`, in seeded order. The search (`_find_ground`, `_fit_plot`) stays:
   `terrain_y_at`, `road_edge_at`, `river_edge_at` and `water_level_at` answer all over the country already. `site` 0..63 and
   `settlement` in the save are enough; `state`, `stage(slot)` and `sites[i].pos` stay as lane DG reads them.
2. `ValleyGroundedProps._blocked` calls everything outside the basin "edge", and knows no lot, field or tree of the country. It
   needs `RegionSites.keep_outs(design.sites, rect)` there.
3. Trees and cover come from the pager's own tasks. A plot has to be in what `RegionPager._keep_clear` gives them, before the block
   is grown, and a block already standing has to be grown again on the day he buys.
4. `here(slot)`, the materials, the shop's prices and its demand read Belorgard's settlement and its market
   (`world.settlement_id`, `surfaces.market`): each takes the plot's town instead (`SettlementServices.open_market`).
5. The hall of a town, else its inn, sells it: a duty row `plot` with `opens`, as the rows above.
Two and three touch files of the worldgen lane, and four touches prices; that is why it was not squeezed in here.

**Two of one kind.** A tavern's card has its own "Throw knucklebones" and "Stand on the bench and sing" (cloud CT's small acts)
beside the table and the barrel. Left as they are: they are other games at other stakes. To be decided.

## Proof

- `test_n_roles_e2e`: New Journey, the wide country, a city of another people: healer, remedy, a kept promise, grain sold, dice, a
  hand, caught cheating, a ballad, a seat till dusk, a meal, a bed, F5 and F9, a well. By E and the cards' rows; the purse, the
  wounds, the fever and the goods in the pack are set by code, and said.
  Planted (`N_ROLES_PLANT=home_only`, one healer and one table in the world): eight reds.
- `test_n_roles_count`: 42 towns. The same plant: five reds, every town named.

## What the two lanes' joined economy does (seen, not tuned)

With cloud W's branch in, what the player sells moves the Chronicle's own stock and price (`ValleyTradeFlow`), and a dear
good's steps are larger. For lane N:
- `test_n_month_e2e` is red in three rows (MO04, MO06, MO07): the house stands on day 18, not 14; the hands come on day 25, so no wage
  falls due in the month; 1683 copper at the end, not 2871. The bare merge (46c099ab1), before any of this work, is red in six. The
  thresholds were left as they are.
- The pines above Halungard bring nothing when stacked or sent home (0 and 4 a day, before 33 and 27), for the timber sold at home
  takes its own price down to the floor; sold up there they bring 37. The bounds hold.

## Saves

No section of its own. A country town's wish carries `sid` and `who` in `valley_land`'s `order` and `thanks`; a round and a
performance carry `town` in the family's saved ledgers (docs/SAVES.md). All absent at home and in older saves.

## Shared files touched

`game/world/townlife/parts/town_duties.gd` and `duties.json` (W, X), `game/scenes/valley/valley_deeds.gd` (`realm_names` taken out of
`_update_town_story`), `living_valley.gd` (one line), and by the merge `game/surfaces/valley_surfaces.gd`: lane N's rule that nothing
bought and sold again gains a copper and cloud W's unit-by-unit lots and struck deals are one rule now, with W's names
(`trade_total`, `units_for`); N's `lot_*` and `path_rule` are gone. A seller gets the price each unit leaves (W's). A hired hand's
harvest fills measures and keeps its bunches as his master's does.

## To photograph (PC)

Seed 5, `REALM_REGION=1`, a town of the country at 19:00: the tavern's card with the table's and the barrel's rows; the table's card;
the crowd round the tavern while a ballad is sung at 20:30; the apothecary's card at 10:00 with 40 health.
