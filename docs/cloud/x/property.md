# B2 part 4: property, a house in the walked town (cloud X)

Branch `claude/cloud-x-property` (based on `claude/cloud-x-reach`). The deed model is unchanged in kind:
`PropertyDeeds` (`game/progression/property_deeds.gd`) holds the deed, the hearth, the stash and the arrears and saves
them in its `PROG` chunk. This part puts it in the walked town.

## What the player now meets

| What | Before (REACH.md) | After |
| --- | --- | --- |
| A house for sale in the walked town | P screen only | Two of Belorgard's empty cottages (Eastgate Cottage, `cottage_e`; Orchard End, `cottage_back_se`) carry a "For sale" prompt at their real door: price, upkeep, standing asked, your purse. Buy at the door. |
| Refusals | - | Said with the model's reason: too poor ("the house costs 200 coppers and you carry 130"), standing too low ("it asks a standing of 10 here, and yours is 0"), already owned. |
| The door | - | Opens to its owner only; anyone else hears "The door is locked. It is someone else's home." |
| Resting at home | tavern or inn bed only | "Sleep until morning": free, heals, warm and dry, moves the living clock to first light (07:00), binds the hearth home. |
| Stash | Ledger page | The chest: put away / take out money (10 at a time) and any market good you carry. It is `PropertyDeeds`' stash, so it saves with the deed. |
| Decoration | Ledger page | "Furnish the house" (30 coppers a set, at most 2 sets): set 1 places a bench and a planter by the door, set 2 a lamp post and a barrel. |
| Upkeep | manor only on the clock | Weekly on the Chronicle's day, `PropertyDeeds.run_upkeep_cycle` x `player.property_upkeep`, toasts each week. |
| Arrears and repossession | - | Arrears are warned by toast; after 3 weeks with upkeep owed a repossession notice locks the door to its owner (chest kept, lodger leaves, no more upkeep charged). Paying the arrears at the door gives the house back. |
| Tenants | manor tenants only | "Let the spare room": one lodger per house, needs a furnished room, pays 10 + 6 per furnishing set a week (fixed rule, no chance). |
| Inheritance | ripples only | Alden's Cottage (`cottage_back_ne`, since moved to `cottage_back_sw`) is Ser Alden's own. If he falls in the field while loyal he leaves it to the player he followed: the will is on its door, the town takes a tenth (26 coppers). Else the town sells it (`test_life_inheritance`). |

## How it is regulated and bounded (VISION 2 / 2.1)

- **Its mean:** the deed and its upkeep, `upkeep_cp x player.property_upkeep` a week, charged from the one purse.
  Furnishing costs money; a lodger costs a furnished room.
- **Its loop back:** owed upkeep is warned, then repossession closes the house's uses (bed, furnish, lodger) until
  the debt is paid; rent stops with it. Recovery is always possible (pay at the door) and the chest is never taken.
- **Its caps:** two houses for sale; 2 furnishing sets a house; one lodger a house at most 22 a week; the debt stops
  growing once a house is repossessed; a long absence charges at most 4 weeks (`max_catchup_weeks`); a night's sleep
  is at most a day. No RNG anywhere: every rule is a fixed sum (data/progression/valley_homes.json).
- **Simple by default, deep on request:** one prompt at the door, one card; the numbers are in the card's facts.

## Files

New: `game/scenes/valley/valley_homes.gd` (ValleyHomes: rules, per-slot state, `PLYR` subsystem),
`game/scenes/valley/valley_homes_life.gd` (ValleyHomesLife: ValleyLife provider `property`; door prompt, cards, bed,
placed furnishings), `data/progression/valley_homes.json` (houses, prices, rules, all player words),
`game/tests/life/test_life_property.gd`, `game/tests/world/test_m_valley_homes_rules.gd`.

Edited:
- `game/scenes/valley/valley_life.gd` `register_all`: one line, `add_provider("property", ValleyHomesLife.new())`.
- `game/scenes/valley/valley_session.gd` `_register_session_subsystems`: one line, `ValleyHomes.register(self)`.
- `game/scenes/valley/valley_session.gd` `advance_world_days`: **bug fix**, `m13_session.advance_ticks(n_days * 1440)`
  no longer receives the Chronicle. Every caller (the clock's `day_rolled`, travel, a sim action) has already moved
  the Chronicle, and M13's crafts ran it again by the same amount, so every day roll cost two days (the tavern's
  night too). Found by PR7 (a night at home went 18:00 -> 07:00 two days later).
- `game/progression/property_deeds.gd`: `stash_withdraw`, `settle_arrears`, and an optional `only_building_ids`
  filter on `run_upkeep_cycle` (empty = all deeds, as before).
- `docs/SAVES.md` (one row), `tools/ci/run_godot_headless_ci.ps1` (two entries, next to `test_valley_life_hook`),
  `data/packs/registries.json` (the new data file's mod registry entry, `houses` keyed by `site`).
- No PC-lane files (rig, ui, menus, settlement, region, dungeon, spells) touched. `living_valley.gd` not touched.

## Saves

| Where | Chunk | Scope | What |
| --- | --- | --- | --- |
| `PropertyDeeds` (existing) | `PROG` | mixed | the houses (shared section 255) and each slot's deeds, hearth, chest, arrears |
| `ValleyHomes` subsystem `valley_homes` (new row) | `PLYR` | slot | furnishing sets, lodger, weeks with upkeep owed, repossession notice, the weekly reckoning's first day and weeks done |

`python3 -I -B tools/save_audit/save_audit.py --check docs/SAVES.md`: OK (475 entry points, 225 rows).

## Tests

`game/tests/life/test_life_property.gd` (New Journey, player commands only: walk, face, interact, card buttons, the
forge's shift, quick save / quick load; time passes by the house's bed) - **15/15 PASS**, 0 SCRIPT ERROR, 0 orphans:

| Gate | What |
| --- | --- |
| PR0 | New Journey boots; the cottages are on the deed roll (lot `[858,140,958,252]` from the site plan, 0 overlaps) |
| PR1 | "[E] For sale: Eastgate Cottage, 200 coppers" at its door |
| PR2 | **planted fault**: buying with the starting 130 is refused with its reason; owner and purse unchanged |
| PR3 | Orchard End refuses a newcomer for standing (10 asked, 0 held) |
| PR4 | six forge shifts earn the price (130 -> 274) |
| PR5 | bought: deed is the slot's, 200 paid, the door says "Your home" |
| PR6 | the door opens to its owner (home card) and not to another slot |
| PR7 | sleep at home: free, 18:00 -> 07:00 (+780 min), hearth home bound |
| PR8 | the chest takes 10 from the purse |
| PR9 | a furnishing set: 30 paid, 3 props placed by the door |
| PR10 | a lodger (Ilsa Reed) takes the furnished room at 16 a week |
| PR11 | quick save + quick load keep deed, chest, set, lodger; the props come back |
| PR12 | the 10 comes back out of the chest after the reload |
| PR13 | a week of nights at home (6): rent 16 in, upkeep 12 out (purse 44 -> 48), tax status current |

`game/tests/world/test_m_valley_homes_rules.gd` (booted ValleySession, no scene) - **7/7 PASS**: registration (H1),
one owner / stranger refused door and chest (H2), arrears warned (H3), repossession after 3 owed weeks with the
lodger gone, the debt bounded and the chest kept (H4), recovery by paying (H5), the 4-week catch-up cap (H6), the
`PLYR` section round-trip and a bad section refused (H7).

Nearest existing suites re-run (sequentially, one Godot at a time), all exit 0 and 0 SCRIPT ERROR:
`test_valley_life_hook` 5/5, `test_m_manor_live` 36/36, `test_valley_extended_wiring_save` 18/18 (includes
`advance_world_days`), `test_valley_m7_craft_property_faction_e2e` 19/19, `test_m7_progression_integrated` 32/32,
`test_valley_polish` 21/21 (tavern rest), `test_valley_player_words` 4/4.

Gates run: l10n_lint --strict 0/0; theme_lint check 0 T01 / 0 T02, 13067 findings = baseline; raw_rng_lint 0;
input_lint --strict-raw 0 raw keys; save_audit --check OK; `tools/ci/data_tools_ci.sh` 69/70 on the first run
(mod_lint: the new data file needed its `data/packs/registries.json` entry, added), then the failed gate and its
neighbours re-run green (mod_lint tests 169 passed, example pack 0 errors, parity fixture current, datalint 0/0/0);
`tools/ci/overhaul_checks_ci.sh` exit 0 (69 pytest passed; gates 2 PASS, 4 NEEDS_PC, 0 FAIL).

## Follow-ups (not built)

- **Inheritance in the walked town:** `record_notable_death` still has no live caller. Belorgard's residents' homes
  are `cottage_n/ne/nw/s` (data/ai/belorgard_residents.json); registering one with `npc_owner_id` = a notable and
  `will_heir_slot` = a tied player, and calling `record_notable_death` from the people model's death, would make it
  claimable at the door through `claim_inheritance`. Needs a live death path for Belorgard's residents first.
- ~~A walk-in interior for the bought cottage~~: built, see "A house one goes into" below.
- Comfort as a rest effect (a rested buff) once the needs model has a fatigue meter; today comfort is the
  furnishing count, which raises the lodger's rent and is a lodger's condition.
- The Ledger homestead/civic pages could show the walked town's houses' furnishings and lodger (they read the deed
  only).

## PC photo list (nothing here was rendered; any look is `llvmpipe / NOT GPU-verified` and needs a PC pass)

1. **For sale prompt**: New Journey, day 1 about 18:00. Walk from the green east past the granary to Eastgate
   Cottage (site centre x 32.75, z -11.75); its door faces west at about (29.55, -11.75). Stand 0.6 m west of the
   door facing it: the HUD says "[E] For sale: Eastgate Cottage, 200 coppers". Press E: the sale card.
2. **Refusal**: press "Buy the house" with the starting purse: the toast "You cannot pay ...".
3. **Orchard End's standing**: the back lot south-east, door facing north at about (37.0, 28.8): the card's
   "Standing needed 10 (0)".
4. **Home card**: after six forge shifts (stand 4.5 m from the forge, E six times), buy Eastgate: the door's prompt
   "[E] Your home: Eastgate Cottage" and the home card (sleep, chest, furnish, let, leave).
5. **Furnishings, set 1** (needs GPU review): furnish once, step back to about (24, -11.75) facing east: a bench
   at about (29.1, -13.45) and a planter with green at about (29.15, -10.15) against the cottage's front wall.
6. **Furnishings, set 2** (needs GPU review): furnish again: a lamp post with a lit lamp at about (28.25, -14.35)
   and a barrel at about (29.05, -9.15). Best at dusk (after a sleep, wait until about 19:00).
7. **Morning after a night at home**: "Sleep until morning" at 18:00: the sky at 07:00 and the toast "You sleep in
   your own bed ... until first light".
8. **The chest card** with money stored, and the weekly toasts ("Ilsa Reed pays 16 coppers rent ...", "A week at
   Eastgate Cottage: upkeep of 12 coppers paid.") after the seventh night.

# A house one goes into (A39, P15, G156; branch `claude/cloud-x-house`)

The rooms are CT's (`claude/cloud-ct-trade` 81bbf2a05 is merged): a row in `data/themes/fantasy/towns/homes.json` makes
a cottage one that is walked into, and `ValleyWorld.home_inside` tells its doorway and the places one stands at. A row
with `own` is a house the player may come to own: `CottageInterior._furnish_own` leaves the hearth, a bed for two, a
chest, pegs by the door and a shelf over head height. The floor is his.

## What the player meets

| Where | The key |
| --- | --- |
| The doorway of a house that is not his (for sale, or under a repossession notice) | A shut leaf stands in it; E is the sale, the will or the notice, as before |
| His own door | **E takes him in.** The household's greeting is said as he enters |
| The wall beside the door, outside | "Read the deed": dress the front, let the spare room (or ask the lodger to leave), pay what is owed. At most five rows; bed and chest are no longer on it |
| Inside, on the free floor | "Furnish the room": table 18, bench 8, stool 5, barrel 8, crate 6, tub of flowers 10. The piece is in his arms, goes where he looks, turns as he stands; E sets it down |
| Inside, at a piece of his | Move it, or put it by under the eaves (set out again without paying) |
| The bed, the chest, the hearth | Sleep until morning (from dusk); the same chest as before; warm and dry in half an hour, and **the will** |
| The doorway from within | "Step outside"; the open doorway can be walked through as well |

**A house whose holder lives (Alden's; QA A42)** follows CT's rule for a home. E is a knock. By day, and whenever he
travels with the player, the latch is up and one may go in. From 21:00 to 06:00 Alden, if he still waits to be asked,
sleeps there (he is not at the Flagon in those hours, unless the player stands within 15 m of him); being found in it
is a Trespass against him, once a night. Left to nobody or to another player, for sale, or repossessed: the leaf is shut.

**Told in order (QA A42).** His death first; six seconds on, when it has been read, the house he left. The journal has
both at once, in that order. A load to before the death takes the waiting line with it.

A piece does not go where it would stand in a wall, on another piece, within 1.5 m inside the door, or where one stands
to use the bed, chest or hearth; the words say so before the key is pressed, and E there offers to put it by. He who
walks out with a piece in his arms has put it by.

**The family.** While he is inside and the spouse's own day has them in the house, the spouse stands in the room (by the
hearth; by the bed when roused from sleep) and is spoken to as anybody is; the children (up to three) too.

**The will (G156).** At the hearth, once he has a child: "Say who shall have the house". It is the family's own named
heir (`family_designate_heir`), which the succession already reads, by choice or after his death; the house, what
stands in it and the chest stay with the family's slot, so the child plays on in it. **Only a child can be named.** A
spouse or a companion cannot: the succession has no way to play on as one, and a name that did nothing would be a lie.

**Alden's Cottage** is now `cottage_back_sw`, the south-west back lane (door near (-30, 34.8)); it was
`cottage_back_ne`, which CT made the watch house. The deed's number is the same, so a save that owned it owns the new one.

**The ledger's civic page** offers only houses with a door (`ValleyHomes.house_by_bid`); the Chronicle's nameless
dwellings and the default houses of other towns are no longer sold (LIFE_GAPS gap 7). One bought before stays listed as owned.

## Bounds

At most 12 pieces a house, standing and put by together; no refund and no trade in them. Three pieces standing count as
a furnished house for the lodger (as one dressed front does); the rent still follows the front's sets. A new house is bare.
Numbers and words: `room` and `words` in `data/progression/valley_homes.json`.

## Files

New: `game/scenes/valley/valley_house_room.gd` (ValleyHouseRoom: the frame, the carried piece, the standing ones, the
shut leaf, the family inside), `game/tests/life/test_life_house_inside.gd`. Extended: `valley_homes.gd` (pieces, store),
`valley_homes_life.gd` (what the key does inside). In CT's files: `homes.json`, `home_dwellers.gd` (the `own` key),
`cottage_interior.gd` (`_furnish_own`), `home_visits.gd` (`within`, `footprint` and `set_down` made static, no change in
what they do). `civic_cards_model.gd`: one condition. The door tests of W, SK and X go in by `LJ.at_home`.

## Saves

`PLYR` / `valley_homes`, per home, optional: `pieces` [{k, x, y, z in cm from the doorway's sill, t quarter turns}] and
`store` {k: n}. An older save has a bare room. A piece in his arms is saved as put by.

## PC photo list (nothing here was seen on a screen; headless only)

1. New Journey, day 1 about 18:00, 3 m west of Eastgate's door (29.6, -11.8), facing east: the boarded leaf in the doorway.
2. The same after buying: the open doorway; then E, and the view from just inside, facing in. **The camera in so small a
   room** is CT's question too (no interior view is switched on here).
3. The table in his arms, once where it fits (on the floor) and once where it does not (held a hand higher).
4. Table, bench and barrel set out, by day and at 21:00 (are the lights enough).
5. The deed's spot on the wall right of the door as seen from outside: nothing is drawn there; does it want a board?
6. Orchard End (door about (37, 28.8)) and Alden's Cottage (door about (-30, 34.8)) from inside the doorway.
7. Wed, at 22:00, inside: the spouse by the hearth, standing on the floor and not in a piece of furniture.

## The houses of the country have an inside (30 December, `claude/cloud-x-rooms`)

Until now a house bought in a village or a town of the country was one card at its door: bed, chest and lodger were rows, and
nobody could furnish it. The empty houses grew as furnished homes and the game knew no place in them.

- **The mark.** `RegionSites._own_houses` gives the empty houses of a place (`SettlementPeople.vacant_homes`) the home
  `{own: true}` that Belorgard's three have. Only these get a prefab of their own; none in a journey of the first country.
- **The room.** The cottage grammar furnishes such a house itself (`CottageInterior._furnish_own`). Every other people's form and
  the town builders' houses go through `game/world/grammar/own_room.gd`: the bed, the chest and the fire the builder drew are
  found, tables, barrels and a boat go with whoever sold the house, and what is lacking is set where the least floor is lost and
  every place can still be walked to. The outside stays the house it was.
- **The way to the player.** `VoxelCraft._inside_of` (`looks`, `room`) -> `SettlementDoors.door_of` -> `ValleyHomesCountry._door`
  (`inside`) -> `ValleyHouseRoom.frame`. From there on it is the same code as in Belorgard: E at the door takes him in; bed, chest,
  hearth, furniture, the will. An unsold house's doorway is shut to his body. Out again he stands before the house's own steps
  (`HomeVisits.before_steps`), which also cures leaving a neighbour's house on piles: he was set down under its deck.
- **The fire** set in where the builder drew none lies on a hearthstone let flush into the floor, two strokes wider than its ring:
  no embers on boards (`test_own_rooms` OR8, planted).
- **Where a house has no room** (its prefab has not grown yet) the old card still answers.
- **Tests:** `test_own_rooms` (every kind of home of every people, by a walk of its own over the voxels),
  `test_life_house_inside` HI0 (every house for sale of the journey), `test_life_home_country` HC4, `test_town_services_gate`.
- **Costs:** one to three more prefabs a town. No design, place or ground moves, nothing under `data/world`: no bake.
