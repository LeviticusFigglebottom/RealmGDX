# Reach: war (the player's war band, battles of the realm's wars, sieges in the walked town)

Part "war" of cloud lead W (branch `claude/cloud-w-war`, based on `claude/trial-stage3`). Headless Linux only:
every look below is `llvmpipe / NOT GPU-verified`; the PC judges it (see Photograph).

## 1. Audit: what reached the player from New Journey before this part

Path: Title -> New Journey (`MainMenu.launch_new_world`, `game/scenes/menu/main_menu.gd`) -> `living_valley.tscn`.
"A Land at War" is a way to begin (`data/config/experiences.json:12`, preset `shattered_provinces`).

| System | Before | How the player reached it |
| --- | --- | --- |
| War band: hire, orders, fights | **reachable** | interact key at the training yard's rail (`game/combat/warband/valley_war_band.gd:338` `_unhandled_input`, `open_muster_card` :1249); the four shouts are InputMap actions `warband_follow/hold/charge/fall_back` (`data/input/actions.json:468`); ticked from `living_valley.gd:1674` |
| Band morale, rout, rally | reachable | CompanionRetinueSim gauge, FALL BACK rallies |
| Band size by rank | reachable | `WarBand.cap_for` (rank floor 6, rank verbs up to 20) |
| **Wages** | **missing** | hire cost only, once; the band never cost anything again |
| Battles of the Chronicle's wars | reachable, thin | muster card "March with the levy" (`march_choice` :1222) while the realm's host is out; `ValleyBattle._maybe_trigger` (`valley_battle.gd:168`) opens the battle around the player when `RealmBattle.find_meeting` (`realm_battle.gd:92`) sees the host meet an enemy host; the slice closes into the Chronicle (`OP_P_BATTLE`, `chronicle/src/apply.cpp:80`) |
| **Bound on the player's tip** | **missing** | the slice's winner was the whole battle's winner: a captain with 20 hired swords decided every battle they walked into, whatever their standing |
| Ruler's war decree | reachable for a ruler | war-council map table, decrees page (`valley_activity_stations.gd:45`, DirectiveDesk; C21 `war_targets`) |
| `game/travel/warband_battle.gd` (abstract M8 battles) | panel/command only | `valley_sim_command_router.gd` M8 ops; no walked-world entry |
| `game/combat/mercenaries/` | road encounter only | `valley_road_encounters.gd:191` (road patrol card); `mercenary_company_sim.gd` (the player as a company captain taking contracts) is panel/command only. Round 2 adds hiring a sellsword company in the walked world (section 2b) |
| **Chronicle sieges in the walked town** | **missing** | a siege within reach is a herald notice and refugees (`game/world/realm/realm_watch.gd:384`, :403) and town mood (`TownPressure`, siege -35); the town looked and traded as in peace |
| M8 sieges (`m8_economy_siege.gd`) | panel/command only | `siege_start/bombard/lift/wall_repair` via `valley_sim_command_router.gd:41`, gated by `politics.siege_rate` (:598); never fed by the Chronicle's sieges |

Measured (probe, New Journey "A Land at War", seeds 7, 11, 3, 300 days each): the start town itself was never
besieged; 233-318 town-days of siege happened elsewhere, all in enemy realms. So the reachable way into a siege is to
**go to it**: the atlas's Travel (`travel_settlement`, `game/ui/models/atlas_travel_model.gd:93`) moves the walked
town to the besieged settlement (`valley_session.gd` `travel_to_settlement`).

A war seen in the 5-year watch world often ends before the journey's start date (~196 days later): seed 7's start
realm was at peace on arrival and at war again after 82 days in the valley.

## 2. What this part adds (all live in the walked world)

### Wages (item 1)
- Each retainer carries `wage_cp` (data/combat/warband.json `retainer_kinds[].wage_cp_day` x `wages.mult`, fixed at
  hire). Each dawn on the Chronicle's clock `WarBand.settle_days` (`war_band.gd:421`, from `ValleyWarBand._settle_wages`
  :208 in the band's tick) pays every living retainer, in hire order, out of the one purse; what the purse cannot pay
  is owed (`owed_cp`, `unpaid_days`), the band loses `unpaid_morale_milli` morale for the day, and a retainer unpaid
  `desert_after_days` (3) days deserts (caption + toast). At most `max_days_per_settle` (30) days at once.
- The muster card shows Wages and Owed and offers "Pay the wages you owe" (`warband_pay` command, `_pay_arrears`
  :475): clears arrears in hire order, lifts morale by `paid_morale_milli`.
- The band panel's first line shows "Wages N a day  OWED M".
- Regulated: `wages.mult` in data; a host override `player.warband_wage_mult` (0 = no wages). Companions take no wage.
- Saved: member fields and the slot's `wage_day`, `wages_paid`, `deserted` (docs/SAVES.md row; old saves owe nothing).

### The tip of a battle, bounded by standing (item 1)
- `WarTip` (`game/combat/warband/war_tip.gd`), called in `ValleyBattle.close_battle` (`valley_battle.gd:614`):
  standing 1..4 mirrors the Chronicle's `deed_standing` (fame, rule or office, wealth; the notables term is not
  exposed to GDScript and is left out, so the mirror reads low). The enemy losses the player and their band caused count
  in the slice sent to the Chronicle only up to `ceil(cap_frac x enemy slice)`, cap_frac =
  `min(max_frac 0.4, per_standing 0.1 x standing) x mult`. A slice won only by kills above the cap goes back
  undecided (the Chronicle names the side that lost the smaller share; nobody retreats). Knob: `war_tip.mult` in data,
  host override `player.war_tip_mult` (0 = the band's kills never count). The close notice says which.

### Sieges in the walked town (item 2)
- `ValleySiege` (`game/scenes/valley/valley_siege.gd`, one line in `living_valley.gd:1675`) reads the Chronicle every
  game minute: the settlement the player stands in `besieged`, its host (`_poll` :247). The camp
  (`ValleySiegeProps`, `valley_siege_props.gd`): 7 tents, an 18-stake palisade, a trebuchet, a ram, a banner at the
  siege lines, rubble per breach; built when the siege begins, removed when it lifts. Settlement builders untouched.
- Shortage (`apply_market` :171, one line at the end of `ValleySession._sync_market_prices_from_chronicle`,
  `valley_session.gd:2263`): severity = clamp((days - relief) / 10 + 0.1 x breaches, 0, 1); food up to 2.5x the
  Chronicle's price, other goods 1.4x, stock down to 30%; from day 3 the stall is shut
  (`ValleySurfaces.market_closed_reason`, buy/sell refused, `valley_surfaces.gd:622`/:651; the Market page reads
  `closed`, `valley_economy_binding.gd:191`) unless a truce holds.
- Four answers on a card at the siege lines (interact key; `choices` :432), each with its cost and consequence:
  DEFEND (a real fight: `ValleyBattle.open_local`, the instanced battle's soldiers/rows/rout/Kill deeds, the town's
  militia with the player and their band against an assault party; held = a day's relief, lost = a breach; once a day),
  ATTACK (the same fight on the besiegers' side for their pay; won = a breach and 60 copper; townsfolk killed are
  witnessed Kill deeds), SNEAK (30 copper; RealmRng counter draw, chance by standing and breaches, 20-85%; through =
  grain into the town by the Chronicle's own `deliver_grain` deed and the stall's stock; caught = the coin lost and
  held 8 hours; once a day), BARGAIN (ransom 2 copper per besieging troop, 40-400; a 3-day truce: no assault, the
  stall open; a Mediate deed).
- Saved: subsystem `valley_siege` in TRVL (docs/SAVES.md row). Dev/test entry `ValleySiege.force()` (unused by tests).
- Bounded and regulated: the Chronicle decides the siege (`politics.siege_rate`); every walked-town number is in
  `data/combat/walked_siege.json`. What the player cannot do: lift or win the Chronicle's siege directly (no
  Chronicle op for it; `sys_politics.cpp` belongs to session R).


## 2b. Round 2: sellswords in the walked world, the muster field

### A sellsword company for hire (item 1)
- Where: a camp by the training yard (`ValleySellswords`, `game/scenes/valley/valley_sellswords.gd`; ticked from
  `ValleyWarBand.frame`, no `living_valley.gd` edit): three tents, the company's banner and its captain (the war band's
  own body: `ValleySiegeProps.figure`), `camp.offset_from_yard` (-9, 0, 7.5) m from the yard's centre. One company per
  town, by (world seed, settlement id) (`SellswordContract.company_for`); data/combat/sellswords.json has two
  (the Grey Lances, 4 swords; the Red Hounds, 6).
- How: walk to the captain, the prompt "Talk to the sellsword captain", the interact key opens the contract card.
  Choices (each a WarBand command with the player's slot): "Contract N swords for 3 / 7 days: A copper now, then W a
  day" (`warband_contract`), "Break the contract" (`warband_break`), "Pay the N copper you owe" (`warband_merc_pay`).
- Rules (`SellswordContract`, `game/combat/mercenaries/sellsword_contract.gd`): N = min(company swords, room under
  `WarBand.cap_for`), refused below `min_swords` (2), so the band stays within its cap (20 at most, rank floor 6).
  The advance leaves the one purse at signing; the swords are war band members with source `sellsword` (they take the
  four shouts, share the band's morale, fight by its rules); their daily wage is the band's own wage (paid at dawn by
  `WarBand.settle_days`, owed when the purse is short). A sword under contract cannot be sent home alone.
- End and breaches (each dawn, `SellswordContract.on_dawn` from `settle_days`): served at the dawn of the last day
  (the company marches off; wages still owed become a debt); the player breaking it forfeits the advance, a Betray deed
  against the captain (the valley's store; witnesses remember), refused for `refuse_days` (10); unpaid until they
  desert (3 days): the whole company walks off, the owed wages become a debt, the same deed and refusal; the company
  breaks it itself after losing `break_losses_frac` (half) of its swords and pays back the unearned advance. While a
  debt stands the company refuses. Signing is a Recruit deed against the captain.
- Regulated: everything in data/combat/sellswords.json; host override `player.sellsword_price_mult` (0 = no
  contracts). The band panel shows "Contract: <company> until day N".
- Saved: in the war band's TRVL row (`contract`, `merc` per company, members with source `sellsword`).
- Not used: `MercenaryCompanySim` (the player running a company) stays panel/command only; this is the other side,
  hiring one.

### The muster field (item 2)
- `ValleyMusterField` (`game/scenes/valley/valley_muster_field.gd`, ticked from `ValleyWarBand.frame`): while the valley
  realm's host is in the field a banner (and two tents) stands at a field edge 48-72 m from the town's middle (the
  flattest open spot on a ring, off water and landmarks; `field_pos`).
- The interact key at the banner opens "The Muster Field" card with the same "March with the levy" choice as the
  yard (`ValleyWarBand.march_choice` / `choose`).
- Marching: a line of levy bodies (`line_size`: host troops / 60, 4-12) stands dressed behind the banner, a caption
  "The levy of X gathers on the muster field". When the host meets an enemy host the battle opens (as before, around
  the player) and the line is taken down (the levy fight in the battle's line by name, RealmWatch).
- The march is now kept with the band (`march_army`, saved) and given back to `ValleyBattle` after a load (before,
  a load forgot it).
- Bounded: data/combat/warband.json `muster_field`.

## 3. Tests (headless, from New Journey)

- `game/scenes/valley/tests/test_war_band_journey.gd` (29 checks): wizard "A Land at War" seed 7 -> valley; the world
  lives on until the realm is at war with a host out (82 days); walk to the rail, InputMap `interact`, hire three
  through the card's choices; a dawn's wages; "March with the levy"; the live rule opens the battle (316 hours later);
  InputMap `warband_charge`; the slice closes into the Chronicle; the tip bound rows; wages short -> owed, morale,
  caption; quick save/load keeps the debt; pay at the card; three unpaid days -> desertion; wage knob 0.
- `game/scenes/valley/tests/test_walked_siege_journey.gd` (18 checks): wizard seed 3 -> valley; the atlas's Travel to a
  besieged town; camp; shortage and the shut stall (the Market page's buy refused); siege card by `interact`; DEFEND
  fight; SNEAK; BARGAIN and the stall reopening (the Market page's buy goes through); quick save/load.
- `game/scenes/valley/tests/test_sellsword_muster_journey.gd` (round 2, 34 checks; see its header): RULES rows (the company breaks
  its own contract after half its swords fall, refund; a sword under contract cannot be dismissed; save round trip);
  wizard seed 7 -> valley; CAMP; walk to the captain, `interact`, the cap override shrinks and refuses the offer; sign;
  Recruit deed; bodies and panel; InputMap CHARGE/FOLLOW reach the company; a dawn's wage; quick save/load keeps the
  contract; served at the last dawn; break -> Betray deed and refusal; after the refusal, unpaid three dawns -> the
  company walks, the debt; pay the debt at the card; price knob 0; then the war: the muster field's banner, `interact`,
  march, the levy's line, quick save/load keeps march and line, the battle opens and the line is taken down.
  Planted faults, each caught (run by hand, reverted): the offer ignoring the band's cap (CONTRACT x2 fail); no
  Betray deed (BREACH x2); no levy bodies in the line (MUSTER); the contract never served (SERVED x2); the march not
  restored from the save (MUSTER save/load).
  Seen while testing (not this part's code): in these worlds a one-hour `LivingClock.advance_minutes(60)` around midnight
  ran the Chronicle 1500 minutes, so a dawn wait crosses two days; the wages settle both days (bounded by
  `max_days_per_settle`), and the checks count days instead of assuming one.
- Setup that is not a player act is said in the tests: coin put in the purse (a patron), the clock run on an hour at a
  time (`LivingClock.advance_minutes`, time passing as in play), the field stepped at a fixed dt as
  `test_m_battle_live.gd` does.

## 4. Photograph (PC, GPU)

1. Siege camp: New Journey, "A Land at War", seed 3, first start town, Quick Begin. Open the Atlas, travel to the
   town the atlas marks besieged (seed 3: Ulobrook) on day 0. Stand at the siege lines' banner (east of the notice
   board, about 44 m) at 10:00 and at 18:00; frame the tents, palisade, trebuchet and ram behind it.
2. Breach rubble: same place after choosing ATTACK and winning, or DEFEND and losing (rubble about 26 m from the
   notice board toward the camp).
3. The siege card and the Market page's "closed" state on day 3 of the siege.
4. The muster card with Wages/Owed facts and the "Pay the wages you owe" choice; the band panel's first line.
5. A battle opened by "March with the levy" (seed 7, about 82 + 13 days in): the CHARGE and the close caption with the
   tip line.
6. The sellswords' camp: New Journey, "A Land at War", seed 7, Quick Begin; from the training yard's centre walk to
   centre + (-9, 0, +7.5) m (about 12 m; the tents and the grey banner stand behind the captain); the captain at 10:00; then the contract card, and the band panel's
   "Contract:" line with the company following in column.
7. The muster field: same journey, about 82 days in (the realm's host out): the blue banner at world (51.8, -67.8),
   about 64 m from the notice board (6.5, -22.5) toward +x/-z, two tents behind it; before and after choosing "March with the levy" (the levy's line of 4-12).

## 5. Still missing

- The Chronicle's siege outcome is not changed by the walked-town answers (no Chronicle op; would need `chronicle/`
  and session R's `sys_politics.cpp`). The answers move the town (market, stock, breaches, relief, grain through the
  Chronicle's deliver_grain deed) and the player (coin, deeds, crime).
- The start town is rarely besieged; a siege is reached by travelling to it.
- `game/travel/warband_battle.gd` and `MercenaryCompanySim` (the player running a company) stay off the walked path;
  hiring a company is walked (round 2).
- Sellswords: no contract extension (sign again after it is served); the company camps at the yard in every town (no
  inn camp); one company per town; the levy's line does not walk with the player to the battle (the battle opens around
  the player wherever they stand, and the levy's men are in its line).
- Tunables are data plus host overrides, not schema.json knobs: a schema knob changes `chronicle/src/knob_ids.h` and
  the committed Windows DLLs' fingerprint (needs a PC rebuild).
