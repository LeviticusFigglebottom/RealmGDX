# Reach audit: what happens inside a town's buildings (cloud CT, 2026-12-22)

How this was checked: the code was read on `claude/cloud-ct-work` (u-all + z-all + overhaul-integration +
s-interiors) following real input from the title screen. Proof of the "after" column:
`game/tests/townlife/test_town_life_journey.gd` (New Journey, player commands only) and the model and part tests in
`game/world/townlife/tests/`.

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

| Kind | Belorgard | Region town/city | Proof |
| --- | --- | --- | --- |
| general shop | W (by the market cross) | W (region on: a frontage building) | TJ3-TJ18 |
| inn | W (the Flagon's taproom) when kinds batch 1 lands | W (region on) | kinds1 |
| smith | W (the smithy yard) when kinds batch 1 lands | W (region on) | kinds1 |
| bakery | W (by the granary) when kinds batch 1 lands | W (region on) | kinds1 |
| stable | W (by the barn) when kinds batch 1 lands | W (region on) | kinds1 |
| temple | W (by the wayside shrine) | W (region on) | test_town_kinds2, TJ17 |
| guard tower | W (by the training yard) | W (region on) | test_town_kinds3, TJ17 |
| courthouse, gaol, barracks, gatehouse, town hall, warehouse, wharf, shipyard | - (a village has none) | W (region on, town tier and up, by the world's facts: walls, water, coast, trades) | test_town_kinds3, test_town_sizes |
| hospital, bathhouse, gaming house, library, academy, guildhall, theatre, noble house, slum lodging | - | W (region on) | test_town_kinds2 |
| bank, money changer | - | W (region on) | test_town_bank (deposit, loan, letter of credit, the vault) |
| arena | - | W (region on) when the arena part lands | arena part |
| tavern, cookshop, apothecary, alchemist (with a bench), armourer, bowyer, tailor, brewery, pawnbroker, market hall | - | W (region on) when kinds batch 1 lands | kinds1 |
| A town's rhythm: market days, rest days, feasts, curfew, bells, the watch | W (bells on the HUD, market-day hours, feast and stall choices) | W | test_town_sizes |
| Towns by size: a hamlet a few, a city thirty or more, nothing in every town, reasons from the world | W (Belorgard's seven) | W | test_town_sizes |
| Own a business: buy, found, staff, rival, levy | W (any business's card, when the keeper will sell) | W | test_town_own, test_town_own_card |
| Save inside, come back | W (PLYR `town_life`; a bed's sleep autosaves) | W | TJ15 |

## Open (honest)

- The 30-kind city walk (brief item 6) needs a walked city: with the region off by default, the walked world is
  Belorgard, a village (seven kinds). The region-on walk is not yet driven end to end in this lane's journey test.
- Interiors: a business is used at its door (or, in Belorgard, at a spot inside the Flagon and the yards). Rooms to
  walk into are cloud S's blueprints and the PC's to build; the card is the counter.
- Buffs this lane gives (`haggled`, `drilled`, `blessed`, `inspired`...) are read by this lane's own parts (prices,
  the arena); other systems do not read them yet.
