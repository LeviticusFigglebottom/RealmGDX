# Cloud SK reach: Presence (charm, leadership, trade)

Each skill's path from Title -> New Journey -> the walked valley to where it is practised and where each perk acts.
Proven headless by `game/tests/sk/test_sk_presence.gd` (PRES0..PRES14, from New Journey by player input) and
`game/tests/sk/test_sk_presence_keys.gd` (PRES20..PRES26, every key at its consumer, planted faults). Nothing here is
GPU-verified: see the photo list at the end.

Hooks: `game/scenes/valley/sk/hooks/sk_hooks_presence.gd`. Besides counting uses, the module hands the session's
book to the systems where presence perks act (`ValleySurfaces.skill_book`, `DialogueService.skill_book`,
`WarBand.skill_book`; derived, never saved). `ValleyFamily` and `StationCraft` find the book on the session
themselves (`get_subsystem("skill_book")`, never creating it). With no book, or no perk, every number is the old one.

## Charm (prehistoric: Sway)

**Path.** New Journey -> the valley -> walk up to any named resident at their work -> E opens talk (ValleyTalk) ->
the menu's Charm / Bribe / Threaten rows (DialogueService `_menu`). Courting: talk -> the family row (lane N's
ValleyFamily, "Court") -> walk or gift.

**Learning by doing.**

| Source | What the player does | Bound |
| --- | --- | --- |
| `charm_attitude` | presses Charm, Bribe or Threaten in talk (`DialogueService.last_attitude`, polled each 0.25 s) | 4 XP a try, 14 when it works; one counted try per resident a day, 8 a day |
| `charm_court` | a courting walk or gift (SIM `court_npc`, after it ran) | 10 XP, a gift +1 per 20 copper, at most 30; the family allows one walk and one gift a day per suitor |

**Perks and consumers.**

| Key | Consumer (file:function) | What changes |
| --- | --- | --- |
| `charm.persuade_add` | `game/dialogue/dialogue_service.gd:attitude_p` | the chance Charm works (live PRES3; the roll in talk uses it) |
| `charm.threaten_add` | `game/dialogue/dialogue_service.gd:attitude_p` | the chance Threaten cows (keys PRES21; planted fault live PRES4) |
| `charm.patience_add` | `game/dialogue/dialogue_service.gd:_attitude` (strikes) | failed tries a resident bears before "fed up" (keys PRES21) |
| `charm.opinion_mult` | `game/dialogue/dialogue_service.gd:_attitude` (converse opinion) | opinion a working Charm wins (keys PRES21) |
| `charm.court_add` | `game/scenes/valley/n/valley_family.gd:court_perk_bonus` (in `talk_choice`) | approval a walk or gift adds (keys PRES21) |

Reachable by real input: talk and its attitude rows (PRES1, PRES3). Courting is reachable in play (lane N's e2e walks
it) but this part proves its key with the pure test only (courting needs a warm, unattached resident, slow to reach).
Missing: companion approval (CompanionParty) has no charm key yet; the speech constant (`attitude_score` "speech":
30) is not the charm level (changing it would change the default path; a request below).

## Leadership (prehistoric: Leading)

**Path.** New Journey -> the training yard south rail (the war band's muster, `ValleyWarBand._yard_pos`) -> E opens
the muster card -> "Hire ..." -> the shout keys (`warband_follow/hold/charge/fall_back`) anywhere.

| Source | What the player does | Bound |
| --- | --- | --- |
| `band_hire` | a member joins (hire at the muster, or companions called in) | 10 XP each; a hire costs coin |
| `band_order` | an order shouted to a band that has members | 0.5 XP a member in a quiet yard, 1.5 while the band is shaken (a fight); 12 orders a day; at most 8 |
| `band_rally` | a routed band rallied by the shout | 30 XP |

| Key | Consumer (file:function) | What changes |
| --- | --- | --- |
| `leadership.band_cap_add` (band) | `game/combat/warband/war_band.gd:cap_for` | swords led above the rank's allowance, never past `max_size` (live PRES7) |
| `leadership.wage_mult` (band) | `war_band.gd:wage_for_kind` (at hire, `_hire`) | a retainer's daily wage (keys PRES22; planted live PRES8) |
| `leadership.hire_mult` (self) | `war_band.gd:hire_cost` (`_hire`; the muster card's price, `valley_war_band.gd:muster_choices`) | the hire price (keys PRES22; planted live PRES8) |
| `leadership.shock_mult` (band) | `war_band.gd:morale_shock` (severity) | how hard a fallen member or ambush hits morale (keys PRES22) |
| `leadership.rally_any` (band) | `war_band.gd:_order` | any order rallies a routed band, not only Fall back (keys PRES22) |

Reachable by real input: muster card, hire, shout (PRES5..PRES8). Morale shocks and a rally need a fight; proven at
the consumer only. Missing: the companion cap (CompanionParty 4) is not raised: `MAX_PARTY_SIZE` is a hard schema
clamp; left alone.

## Trade (prehistoric: Barter)

**Path.** New Journey -> the market stall (the Market page from the HUD, or the homestead's "send for" rows: both
end in the canonical `buy` / `sell` on ValleySurfaces, the one purse) and the craft stations' buyers (W's
`station_sell`, the station's card).

| Source | What the player does | Bound |
| --- | --- | --- |
| `market_sell` | a sale at the stall | 0.25 XP a copper, at most 60 a sale; 600 copper of trade a day counts |
| `market_buy` | a purchase at the stall | 0.08 XP a copper, at most 20; same day cap (buy and sell back loses a quarter: never free) |
| `station_sell` | a piece sold to a craft buyer | 0.3 XP a copper, at most 60; the buyer's own day cap (3, or more with the perk) |

| Key | Consumer (file:function) | What changes |
| --- | --- | --- |
| `trade.buy_mult` | `game/surfaces/valley_surfaces.gd:buy_price_for` (the `buy` op; the Market page's price via `valley_economy_binding.gd:market_state`) | what the slot pays a unit; composes after the council's relief; never under the board floor (live PRES11, PRES13) |
| `trade.sell_mult` | `valley_surfaces.gd:sell_price_for` (the `sell` op; the Market page) | what the stall pays; never above nine tenths of what the same slot pays (keys PRES23, PRES24; planted live PRES12) |
| `trade.station_sales_add` | `game/crafting/station_craft.gd:sales_cap_for` (`quote` -> `_cmd_sell`; the station card's hint `valley_craft_stations.gd`) | pieces a craft buyer takes a day (keys PRES23) |
| `trade.glut_mult` | `station_craft.gd:glut_seen` (`quote`) | how much a buyer's glut lowers his price to you (keys PRES23) |

The one purse: perks only change the unit the existing `buy` / `sell` ops charge out of ValleySurfaces; no new coin
path. PRES24 stacks every trade perk and checks no good, at the board's floor, par and ceiling, sells for as much as
the slot pays. Prices stay inside the board's band (`MIN_PRICE_MULT_BP` floor). Missing: caravans and the homestead
shop's prices have no trade key (the shop already has its own price band, `economy.price_band`); a town-scope trade
perk (the town you hold) is left for a later part.

## What this part closed

- Talk had no record of an attitude try's result: `DialogueService.last_attitude` / `attitude_seq` (for learning).
- The stall's buy/sell had no per-slot price: `ValleySurfaces.buy_price_for` / `sell_price_for` and `last_trade_cp`.
- The war band's hire price was read inline: `WarBand.hire_cost` (the muster card shows the same number).

## Edits outside the SK area (function-scoped, commented `# cloud SK`)

`game/dialogue/dialogue_service.gd` (vars, `attitude_p`, `sk_fx`, `_attitude`), `game/surfaces/valley_surfaces.gd`
(vars, `buy_price_for`, `sell_price_for`, `buy`/`sell` ops), `game/scenes/valley/valley_economy_binding.gd`
(`market_state`), `game/combat/warband/war_band.gd` (var, `cap_for`, `sk_fx`, `morale_shock`, `_order`, `_hire`,
`wage_for_kind`, `hire_cost`), `game/combat/warband/valley_war_band.gd` (`muster_choices`),
`game/crafting/station_craft.gd` (`quote`, `_sk_book`, `sales_cap_for`, `glut_seen`, `_cmd_sell`),
`game/scenes/valley/valley_craft_stations.gd` (sell row hint/enabled), `game/scenes/valley/n/valley_family.gd`
(`talk_choice` court, `court_perk_bonus`). No PC-lane file (game/ui, game/rig, menus, settlement, region, dungeon)
was edited. No saved state added.

## PC photo list (not GPU-verified here)

Positions are the default New Journey (preset old_empire, seed 11, family market_craft), as the headless run prints
them (`places:`): muster x 35.5 z 23.6; the Flagon's door x -23.0 z -18.8; the market stall x -6.0 z -22.0.

1. Talk with a resident, Charm row highlighted, any hour of day: walk to a named resident at their work, stand 1.5 m
   in front, E; the menu shows Charm / Bribe / Threaten.
2. The choice card by the fire: rest by the Flagon's door (x -23.0 z -18.8, 2.4 m out of it) with charm at 25+; the card titled
   "Thinking Over the Days" offers Easy Manner / Hard Stare.
3. The muster card at the training yard's south rail (x 35.5 z 23.6), daytime: "Hire ..." rows with
   their price (lower with Recruiter's Eye), the hint "Your war band is full (8)" with Raise the Standard and 8 hired.
4. The Market page (stall x -6.0 z -22.0) after Sharp Bargainer: the price column shows the slot's price (e.g. 23 where the board says 25).
5. A craft station's sell row with Regular Custom: "... sold here today of 4".
