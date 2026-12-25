# DEEDS: do the three M4 deeds change the world in live play?

Cloud lane M, part 4 (GAME_PLAN §1 P1/P3, §4.2 Worldline, §4.8). Audited on `claude/cloud-m-deeds` (base
`claude/overhaul-integration` `d0579628`), 2026-12-18. Code trace plus a headless probe on the session with the
living clock driven by the sky clock's frames (seed 1, `old_empire`, the journey arrives 18:00, deed at 20:00).
Live scale: 1 game day ≈ 30 real minutes, 1 game hour ≈ 75 s.

## 0. The live paths (not the dev keys)

| Deed | What the player does | Code |
|---|---|---|
| Burn the granary | E at the tithe granary → card → "Set the thatch alight" (or a Flame bolt that lands within 6.5 m of it) | `valley_deeds_presenter.gd:148` `open_granary`, `:246` `_on_choice`, `:331` `on_matter_deed` → `valley_deeds.gd:286` `burn_granary` |
| Deliver grain | buy grain at a stall ("Buy a measure of grain", `valley_deeds_presenter.gd:269`), then E at the granary → "Give your grain to the granary" | `valley_deeds_presenter.gd:158`, `valley_deeds.gd:298` `deliver_grain` (a `Gift` deed + Chronicle `DEED_DELIVER_GOODS`, 400 units a measure) |
| Kill the bandit captain | defeat Ironhand Cleaver (`bandit_cleaver`) at the crag camp (~(-42, 172), 200 m south of the square) | `living_valley.gd:1545` combat hook → `valley_deeds_presenter.gd:308` `on_combat_hit` → `valley_deeds.gd:317` `bandit_slain` |

All three go through `ValleyDeeds.record` (`valley_deeds.gd:185`) → `ValleySession.perform_deed(slot, kind,
{advance_days = 0})` (`valley_deeds.gd:237`) and then `run_to_tick(now + 1)` + `sync_all` (`:240`): the Chronicle
applies the deed on the next minute, and **from there the living clock carries the consequences forward**. There is
no time jump in live play.

**The `advance_days = 3` jump** (`living_valley.gd:2114`, `action_perform_deed`) is reached only from the
`debug_deed_*` keys F2-F4 (`living_valley.gd:2775-2780`), which need `--dev-shortcuts` and `DevGate`
(`living_valley.gd:362`). It is wrong for live play (it skips three days of the sky clock's time and the clock then
treats it as an external jump, `living_clock.gd:207-211`), but no player reaches it. Left as is (PC-lane file);
recommended: make the dev keys use `advance_days = 0` too, so dev play and live play agree.

**"Deliver grain in a famine" within reach.** On seed 1 no settlement is in famine at arrival and there is no open
shortage near Belorgard. The famine a player meets is the one their own arson makes: the burn opens a `shortage`
Situation at once (stock capped at 2 days of demand, `players.cpp:384-390`) and the famine flag rises at the next
midnight. The probe: grain stock 402 of a monthly demand 6,030 after the burn; the shortage closes when stock ≥ 8/30
of demand (1,608 units, `players.cpp:345`), i.e. **3 measures** delivered (400 units each). Grain then costs 48 cp,
and the starting purse of 120 cp buys 2: two measures leave the shortage open and the price pinned at its cap
(index 4.00). Nothing tells the player how much grain would lift it. A natural famine at another hamlet cannot be
delivered into: the only delivery verb is Belorgard's granary.

**Worldline (F8) in a release build: reachable.** `open_worldline` is F8 in `data/input/actions.json:1176-1185`,
handled without any dev gate at `living_valley.gd:2721` → `valley_hud.gd:1581` `toggle_worldline_ledger` →
`WorldlineLedger.build_live_report` (`ui/worldline_ledger.gd:47`). Only the two-world divergence viewer
(`debug_worldline`, the price diff REACH cites) is dev-gated (`living_valley.gd:2717`).

## 1. The matrix (before this lane's work)

Verdict: **LIVE now** (within a minute of the deed), **LIVE at midnight** (next day roll, 0-30 real minutes later),
**PARTIAL**, **NO**.

| Surface | Burn the granary | Deliver grain | Kill the bandit captain |
|---|---|---|---|
| **Prices** | **LIVE now.** Grain 3 cp → 48 cp (index 0.25 → 4.00, band glut → scarce) on the deed's minute: `refresh_good_price` in the deed (`players.cpp:392`), then `sync_all` → `_sync_market_prices_from_chronicle` (`valley_session.gd:859`). The F11 ledger shows it at once; the Market page keeps its snapshot until a trade (economy lane, REACH §1). | **PARTIAL.** Stock rises (402 → 1,414) but the price stays at the cap (4.00) until the shortage lifts; with the 2 measures a new purse buys, nothing moves on the board. Falls daily after (3.79, 3.29). | **NO.** Safety +0.25, danger −0.15 (`players.cpp:540-542`); no price moves within a session. |
| **Dialogue** | **PARTIAL.** Witnesses and second-hand holders speak a deed line (`dialogue_service.gd:188` `_deed_hook`, chance ≤ 0.95, `:213`) in valley talk (`valley_talk.gd:178`). No numbers: no one says what grain costs now or what it cost. `build_dialogue_snapshot` (`valley_session.gd:1133`) has the numbers but is used only by tests and the capture tool. | **PARTIAL.** A `Gift` deed line from those who saw it; no numbers. | **PARTIAL.** The watch captain is told (`report_to`, `valley_deeds.gd:211-221`); the town hears it at the nightly mingling. No numbers, nothing about the road. |
| **Map (M → atlas)** | **PARTIAL.** Atlas gets the `BuildingBurned` notice marker (`valley_session.gd:1059`) and the open shortage, but its sites are rebuilt only by `_refresh_orchestrator_context` (`living_valley.gd:1366`), which a live deed never calls (`deed_done` has no listener, `valley_deeds_presenter.gd:302`). `ValleyMap`'s own badges (GRANARY BURNED, FAMINE, SHORTAGE; `valley_map.gd:390-403`) never reach the atlas (`living_valley.gd:1107` drops them). | **PARTIAL.** `Rebuilt` notice marker (`valley_session.gd:1063`); GRAIN RELIEVED badge lost as above. | **NO.** No notice is pushed for it (`valley_session.gd:1057-1063` has no kind for it) and the `SiteCleared` event is skipped by the clock (its cursor jumps past the deed's minute, `living_clock.gd:207-211`); RAIDERS CLEARED never reaches the atlas. |
| **Book (F11)** | **LIVE now.** Annals list the deed, the fire, the price jump and the shortage as Worldline entries (`chronicle_book.gd:134`); the ledger chapter reads prices live; ch. III the shortage. | **LIVE now.** "delivers 800 grain" annal. | **LIVE now.** "slays the raiders" and "threat ended" annals. |
| **Voxels** | **LIVE now.** The granary chunk is re-merged burnt (`valley_deeds_presenter.gd:298` → `valley_world.gd:787` → `valley_granary_mesh.gd:31`); fire light out. | **PARTIAL.** A burnt granary goes to "scorched" (condition 55, `valley_session.gd:961`). No arc afterwards: the Chronicle never rebuilds a standalone barn (`sites.cpp:523-555` rebuilds dwellings and their barns only), so it stays scorched for good. | **NO.** `bandits_cleared` reaches only road traffic's keep-out, read at scene setup (`living_valley.gd:2856`, `road_traffic.gd:235`); nothing at the camp changes. |
| **Worldline (F8)** | **PARTIAL.** Reachable in release; lists the deed and what followed with the "because" chain (fire → price jump, shortage). But the deed's own `worldline_count` is 0 (counted before the Chronicle applied it, `valley_session.gd:997-1017` with `advance_days = 0`), and nothing links it to the numbers on the board, the talk or the map. | **PARTIAL.** As burn; "delivers 800 grain" with no outcome (shortage still open, price unchanged) said. | **PARTIAL.** "slays the raiders", "threat ended"; nothing about the road. |

How soon, at 1 day ≈ 30 min: everything marked LIVE now is on the deed's own frame (the Chronicle minute is run
synchronously in `record`). The famine flag, the next price step and the quest board's new shortage notice come at
the next midnight: 0-30 real minutes later, ~15 on average; the probe's journey crossed its first midnight 6 game
hours after an 18:00 arrival (≈ 7.5 real minutes).

## 2. What this lane changed (commit `e94329e0` and after)

1. **Consequence record.** `ValleyDeedConsequences` (`game/scenes/valley/valley_deed_consequences.gd`, new): a
   minute after the Chronicle applies a live deed, `ValleyDeeds.record` stores on the slot's `deed_history` entry
   the grain price before/after (cp and index), the shortage (open/closed, days of grain, the 8 days that lift it),
   food security, the worldline count (no longer 0) and ValleyMap's badges. Read-only; no RNG; saved with the
   journey.
2. **Worldline (F8, release).** Each deed now lists what it did with the numbers, deed-time and today:
   "Grain on Belorgard's board went from 3 coppers to 48 coppers a measure (scarce); today it is 19 coppers", "A
   shortage opened … grain for 2.0 days left in store, food 5%", "The shortage … is lifted: grain for 15 days (it
   was 3.5)", "The watch counts the crag road clear", "12 people in Belorgard have heard of it", "On the map,
   Belorgard: granary burnt, grain relief, raiders cleared" (`worldline_ledger.gd`, three small additions).
3. **Dialogue.** On opening a conversation a valley resident says one line on the player's newest deed here with
   today's price / days of bread / how many heard ("Since you put the torch to the granary, a measure of grain is
   48 coppers. It was 3 before."); "you" only if the speaker holds a memory of the deed (`valley_talk.gd`
   `_consequence_line`).
4. **Map.** The atlas sites carry ValleyMap's badges as their status ("Famine, Granary Burnt, Grain Relief, Raiders
   Cleared"), so the captain's death and the relief reach the atlas (`living_valley.gd` `_build_orchestrator_sites`,
   two keys). The atlas is rebuilt after each live deed and on each new day.
5. **Live HUD after a deed.** `ValleyDeedsPresenter._after_chronicle_deed`: the atlas/hub context, the notice bar
   poll, the arson's fire sound and the major-deed autosave, as the dev keys did (`deed_done` had no listener).
6. **Deliver grain into the famine.** The granary card shows the open shortage ("grain for 2.0 days, 8 days lift
   it", the market price) and the hint says how many measures lift it.

7. **The captain cut down by the war band** (cloud M polish). A member's kill of `bandit_cleaver` (the band's
   `ally_hit`, never `combat_hit`) was only a Kill deed in Belorgard's store with the member as agent; the M4 deed did
   not fire. Now `ValleyWarBand._on_ally_hit` (when the captain was alive before the blow) calls
   `ValleyDeeds.band_slew_captain(slot, member_person, pos, member_id)`: the leader reports it to the watch captain,
   the Chronicle's `kill_bandit_captain` (quest, cleared road, consequence record) runs for the band leader's slot,
   and the `deed_history` entry carries `agent_person` (the member) and `by_band_member`. The local player's
   presenter refreshes the atlas and autosaves (`ValleyDeedsPresenter.on_band_deed`). Tested in
   `test_m_warband_live` CHARGE.

## 3. The matrix after (`test_m_deeds_live` 28/28, seed 42, living clock across two midnights)

| Surface | Burn the granary | Deliver grain | Kill the bandit captain |
|---|---|---|---|
| Prices | LIVE now (3 → 48 cp) | LIVE: shortage lifted; 48 → 24 cp on delivery, 22 next day | NO (no sim effect within a session) |
| Dialogue | LIVE now, with both prices | LIVE, today's price and days of bread | LIVE, the watch captain at once; town after the nightly mingling (12 heard) |
| Map (atlas) | LIVE now (status + famine at midnight) | LIVE now (grain relief) | LIVE now (raiders cleared) |
| Book (F11) | LIVE now | LIVE now | LIVE now |
| Voxels | LIVE now (burnt) | LIVE now (scorched); no later rebuild | NO |
| Worldline (F8) | LIVE, with numbers | LIVE, with numbers | LIVE, with numbers |

Not done (and why):
- **Granary rebuild arc**: the Chronicle never rebuilds a ruined standalone barn (`sites.cpp:523-555` rebuilds
  dwellings and their barns only); a GDScript arc would contradict the Chronicle's building. C++ change needed:
  a monthly "rebuild ruined storehouse when prosperity and food allow" step in `sys_settlement` emitting
  `EK_REBUILT` (new draws: goldens change; not done here).
- **Captain's death on prices/voxels**: safety and danger feed caravans and raids over weeks; nothing at the crag
  camp is drawn as a camp state, and road traffic reads `bandits_cleared` only at scene setup (`road_traffic.gd:235`).
- **Market page** snapshot after midnight: economy lane. **Dev keys F2-F4** still jump 3 days (`living_valley.gd`
  `action_perform_deed`); recommended `advance_days = 0`.
- Shortage relief needs about as many measures as the card says (seed 1: 3, seed 42: 2); a new purse (120 cp)
  buys 2 at the post-arson price. The test credits coin for the purchase.
