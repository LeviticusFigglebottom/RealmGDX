# REACH: what of Chronicle reaches the player in live play

Cloud lane M, part 1 (brief `docs/cloud/CLOUD_BRIEF_M.md`). Audited on `claude/overhaul-integration` `2b115976`,
2026-12-18. Read-only code trace (no GPU): each row follows a system from the C++ sim to what a player who starts
**New Journey → Living Valley** sees, hears or can act on within about 10 minutes at the live scale (1 day ≈ 30 min).

Verdicts:
- **LIVE**: the live valley calls it and shows or plays something, or lets the player act on it, within ~10 minutes.
- **LIVE, rare**: wired live, but at default rates it almost never fires in a session.
- **HEADLESS**: a GDScript module or test consumes it, but the live valley never builds or calls that module.
- **MISSING**: the sim produces it and no GDScript reads it (or the live surface shows invented numbers).

## 0. How the live session moves the Chronicle

- `LivingClock` (`game/world/clock/living_clock.gd`) is mounted at `living_valley.gd:536` and bound to the sky clock at
  `living_valley.gd:582`. It runs `run_to_tick(now+60)` once per game hour (`living_clock.gd:255-259`): one step
  every ~75 s real time at the default 30-minute day.
- After each step it queues `ingest` (`living_clock.gd:274`); `prices`, `quests`, `map` only on a midnight crossing
  (`:275-278`, jobs `:296-309`). A new journey starts at 18:00 (`:54`, `begin_journey` `:170-188`), so the **first
  day rollover (first price change, first new quest) is ~7.5 real minutes in**.
- `_ingest_events` (`living_clock.gd:323-394`) turns Chronicle events at a settlement with importance **≥ 0.3**
  (`:58`) into `NoticeFeed` items for each slot, plus up to 2 rumours per step where the player stands. Events below
  0.3 are dropped from live surfaces entirely; `Deed` events are skipped (own path).
- Deeds (`valley_session.gd:930`, `perform_deed`) call `advance_days` themselves; the clock notices the jump and does
  not re-surface those events.
- Bindings (`chronicle/gdx/src/chronicle_gd.cpp:831-934`): `prices`/`get_settlement_prices`, `get_active_caravans`,
  `party`, `parties_near`, `get_active_situations`/`get_all_situations`/`situation`, `events_since` (no `origin`
  field), `get_settlements` (famine, food_security, prosperity, unrest), `get_realms`, `get_notables`,
  `run_to_tick`/`advance_days`, `submit` (player ops `OP_P_TRAVEL/BUY/SELL/PAY/REST` only, `core_tokens.h:106`).
  **No binding for injectors, policies or directives; no player op that touches politics.**

## 1. Economy

| System | Chronicle source | Live consumer | Verdict | Notes |
|---|---|---|---|---|
| Prices, price board | daily per settlement `sys_economy.cpp:111`, apply `:788-795`; board `m4_views.cpp:130-176` | `ValleySession._sync_market_prices_from_chronicle` (`valley_session.gd:859-874`) → Market page (`valley_economy_binding.gd:143-180`); F11 book ledger (`chronicle_book.gd:152-170`, `:739-753`) | **LIVE** (stale) | Refreshes at rollover only. The Market page keeps its snapshot until a trade/travel (`market_state()` called only at `valley_economy_binding.gd:223`, `living_valley.gd:1383`), so it shows yesterday's prices after midnight. The "cause" column is just the band token (`valley_economy_binding.gd:162`); the `last_shock_event` → cause fallback (`market_screen.gd:448-453`) never runs live. |
| Price shock events | `sys_economy.cpp:795` (importance 0.15); `players.cpp:73` (0.25) | none | **MISSING** | Below the 0.3 notice floor (`living_clock.gd:58`), so never a notice or rumour although `channels.json:802` routes them. |
| Caravans as parties | intent `sys_economy.cpp:556-627`; depart/arrive/lost `:815-880` | `ValleyCaravanParties` (`valley_caravan_parties.gd:59-197`; interact `living_valley.gd:2440-2444`, `:2550`): meet / escort / raid card; F11 book route/status/guards (`chronicle_book.gd:173-197`) | **LIVE** | Cart position comes from road traffic, not the party's x/z/progress. Card shows cargo, guards, one "dear" price at the destination. |
| Caravan arrival | `OP_CARAVAN_ARRIVE` `sys_economy.cpp:834-860` (emits no event) | none (dev-only `worldline_view.gd:476`) | **MISSING** | Return trips and the prosperity bump are invisible. |
| Caravan lateness | no ETA model; `SK_CARAVAN_MISSING` opened at 0.6 %/day on an in-transit caravan (`situations.cpp:375-380`) | notice-board Escort quest (`quest_director.gd:58`, `:578`; `valley_quest_board.gd:163-180`) | **LIVE** (as a quest only) | `arrive` never compared to now; no "overdue" anywhere. |
| Caravan loss | `OP_CARAVAN_LOST` `sys_economy.cpp:862-880` (importance 0.3) | clock ingest → `event.CaravanLost` (`channels.json:906`); a player raid toasts directly (`valley_session.gd:1060-1075`) | **LIVE, rare** | Needs a hostile army within 2 km (`sys_economy.cpp:619-626`). Value / main good never shown. |
| Shortage situation | opened on famine `sys_economy.cpp:806-810` | `QuestDirector.sync` → notice board (`living_clock.gd:300-306`, `valley_deeds_presenter.gd:170-190`); map badges (`map_screen.gd:390-399`); book ch. III (`chronicle_book.gd:199-235`) | **LIVE** | Days left and stage shown; stakes, urgency, strikes not. |
| Famine flag, food security | `sys_economy.cpp:797-812`, importance 0.2 + pop/6000 | map screen status (`map_screen.gd:414`, `:578`); book food % (`chronicle_book.gd:319`, `:641`) | **LIVE** (flag only) | Famine in a settlement under ~600 people is below 0.3: never toasted, though `channels.json:796` marks it on-screen. No HUD food signal. |
| Injectors (plague, drought, ore strike…) | intent `sys_politics.cpp:156-165` (monthly, 0.1-0.2 % per province); apply `apply.cpp:429-442` | generic ingest only | **LIVE, rare / MISSING as a kind** | `EK_INJECTOR_STARTED` never emitted (enum only, `core_tokens.h:67`); live "InjectorStarted" is the omen sim (`astronomy_omens_sim.gd:1162`). `origin` not exposed by `events_since`. ~0 % in 10 minutes. |
| Situations (general) | `situations.cpp` (open/advance/close daily) | as shortage row; stage notices only for accepted quests (`player_quest_log.gd:137-268`, `:689-715`) | **LIVE** | `SituationOpened` is pushed without `situation_kind`, classed "covered_elsewhere", never toasts (`notice_feed.gd:323-328`; `living_clock.gd:366-376`). |
| Dialogue "Prices" topic | n/a | `dialogue_service.gd:562-574` | **MISSING** (invented numbers) | Hardcoded `now: 6, base: 4, delta_pct: 40, dear_place: "Mossby"` (`:568`, `:573`). |
| Dev/headless economy paths | n/a | CaravanRouteSim (dev console, `world_hud_orchestrator.gd:4272-4277`); WorldlineView price diff (debug key, `living_valley.gd:2716`); ValleyHUD market lines (only without orchestrator, `living_valley.gd:2742-2747`); `valley_map.caravans` (capture tool only) | **HEADLESS / DEV** | |

Economy numbers produced and never shown (P3): price `trend`, `price_smoothed`, neighbours' prices
(`m4_views.cpp:158-171`), `last_shock_event` and its why-chain; party `arrive`, `depart`, `morale`, `supplies`,
`speed`; situation `stakes`, `urgency`, `strikes`, `ticks_remaining`; settlement `prosperity`, `caravans`; famine
severity, caravan-loss value, shock ratio.
