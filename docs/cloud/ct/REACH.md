# Reach audit: what happens inside a town's buildings (cloud CT, 2026-12-22)

How this was checked: the code was read on `claude/cloud-ct-work` (u-all + z-all + overhaul-integration +
s-interiors) following real input from the title screen. Proof of the "after" column:
`game/tests/townlife/test_town_life_journey.gd` and `test_town_city_walk.gd`, both driven as QA drives
(`game/tests/townlife/town_drive.gd`, docs/cloud/AUDIT1_ORDERS.md rule 1: Title -> New Journey -> Begin Journey by
the buttons, E through `Input.parse_input_event`, QA's run along a line, card buttons clicked), and the model and part
tests in `game/world/townlife/tests/`.

Key: **W** reached in the world by walking up and pressing a prompt; **P** a panel or menu only; **H** headless or
test only; **-** missing.

## The path in

Title -> New Journey (`MainMenu.launch_new_world` -> `RealmLauncher` -> `living_valley.tscn`). The walked town is
Belorgard (a village); the region's other settlements, including towns and cities with districts and walls, are
walked only with `REALM_REGION=1` (`ValleyWorld.region_on()`), and their streets and plots belong to the PC towns lane
(`claude/prod-worldgen2`). The interact key goes through `LivingValley.interact_candidates()` -> `ValleyLife`
providers; this lane adds the provider `townlife` (`game/world/townlife/town_life.gd`).

## Before this lane

`data/structures/_index.json` names 132 building types. What a player could do inside one, before:

| Where | Before | How |
| --- | --- | --- |
| Belorgard, the Sunken Flagon | W | rest (a room, `action_rest_tavern`), a meal and remedies (lane N), companions (X) |
| Belorgard, the smithy | W | a shift at the forge (`day_labour`), W's forge station |
| Belorgard, the market stall | W | buy and sell the eight market goods (`ValleyDeedsPresenter.open_stall`) |
| Belorgard, the wise-woman's bench | W | W's brewing station |
| Belorgard, the assize and the lock-up | W | X's law (judged, gaoled, fined) |
| Region settlements: a stall, an inn bed | W (region on) | `SettlementServices` |
| Every other building type (bank, arena, temple, library, bathhouse, gaming house, guildhall, gaol as a place to visit, barracks, ...) | - | a shell with a door at most; nothing inside to do |

So: about five kinds of place did something, all in one village or as a stall; no staff with hours, no stock that
runs out, no keeper who remembers you, nothing that changes in a crisis.

## After (this lane)

One data file per kind (`data/themes/fantasy/towns/kinds/`), one model, one provider. Each kind has: staff with
roles and shifts (the first is the keeper, named), opening hours (crisis and the town's rhythm change them), real
stock with prices (wealth, culture, crisis, friendship, a won haggle; inside the price band) that empties as you buy
and refills toward its mean day by day, what the keeper buys from you (paid from a till that refills the same way),
two to four acts that are fun by themselves, a thief's act (caught: the town's book and the keeper's friendship), a
lord's act (rank 3 in the home realm), a friend's favour (friendship 50), four wealth rows, culture variants, six
crisis rows with what the keeper says.

| Kind | Belorgard (village, region off) | A town or city | Proof |
| --- | --- | --- | --- |
| general shop, inn, smith, bakery, stable, temple, guard tower | W: Belorgard's seven, at its landmarks (PHOTOS.md) | W | test_town_life_journey TJ17 (each walked to, opened, used) |
| tavern, cookshop, apothecary, alchemist (rents the bench, brews through StationCraft), armourer, bowyer, tailor, brewery, pawnbroker, market hall | - (a village keeps few) | W* | test_town_kinds1 (367), test_town_brew_live (a real brew from New Journey), test_town_city_walk |
| hospital, bathhouse, gaming house, library, academy, guildhall, theatre, noble house, slum lodging | - | W* | test_town_kinds2 (528), test_town_city_walk |
| courthouse, gaol, barracks, gatehouse, town hall, warehouse, wharf, shipyard | - | W* (by the world's facts: walls, water, coast, trades) | test_town_kinds3 (202), test_town_city_walk |
| bank and money changer: deposit, interest, loan and default, letter of credit, the vault's robbery and the guarantee, marks between towns, the weighing game | - | W* | test_town_bank (94), test_town_city_walk |
| arena: the day's bill, betting with a margin, team and beast bouts, unarmed nights, the named champion, a round-by-round duel, prizes, sponsor, title | - | W* | test_town_arena (56) |
| A town's rhythm: market days, rest days, feasts, curfew, bells, the watch | W (bells on the HUD; market-day hours; feast and stall choices) | W* | test_town_sizes |
| Towns by size, nothing in every town, reasons from the world | W (seven in Belorgard) | W* (a city 30+ of 37) | test_town_sizes (30 towns a tier), test_town_city_walk CW1 |
| Own a business: buy, found, staff, rival, levy | W (a founded one is a stall by the market cross, with whoever is hired behind it) | W* | test_town_own (50), test_town_own_card (17), test_town_own_week (12: founded, staffed, two weeks, saved, by keys) |
| Homes one walks into (P50) and rooms behind six trade houses (V45) | W | W* (homes) | test_town_home_journey, test_town_trade_rooms, test_town_home_country |
| Market day's three traders from away (A110) | W | - | test_town_market_day |
| Work one person gives by talk: guild clerk, temple sister, lord (G136) | W | - | test_town_givers |
| A shrine's blessing, with a number and an end (A48) | W | W* | test_town_blessing_live |
| Save inside, come back after a siege | W | W* | TJ15, CW4-CW6 |
| No two of a kind alike in ten | - | H | CW7 |

W*: reached by walking and the card in a town or city of the country (`REALM_REGION=1`, the switch that will be on for
every player). The proofs walk the generated city of seed 5 (Quenarbrook, 607 m from Belorgard's start); nothing is laid in.

## Open (honest)

- **Region off (still the default) the walked world is Belorgard, a village.** Towns and cities are met with the region on.
- No journey sees an army besiege a town it walks: a Chronicle siege is proved through TownLife without the walked world
  (`test_town_crises`); the city walk meets a fire lit in the Chronicle.
- Interiors: Belorgard's trade houses and lived-in cottages have rooms; in the country the ordinary houses have, and a
  business there is used at its door.
- Buffs this lane gives (`haggled`, `drilled`, `blessed`, `inspired`...) are read by this lane's own parts (prices,
  the arena); other systems do not read them yet.
