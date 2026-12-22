# Lane N reach: clock (one day is one day)

Part `clock` of cloud lane N. Branch `claude/cloud-n-clock`, based on `claude/cloud-n-all`. Two lane-N agents saw
the Chronicle move two days where the player lived one. Every livelihood counts days (crops, shop days, fever days,
children, leases, the land's stocks and glut), so this undermined all of them.

## The rule (intended)

- `docs/SIM_CONTRACT.md` 1 and the units table: one tick is one game minute, one day is 1,440 ticks.
- `game/world/clock/living_clock.gd` header: the LivingClock moves the Chronicle by the minutes the sky has run,
  "so the Chronicle and the sky stay on the same minute"; `advance_minutes` is the one way sleep, waiting and work
  move time; moves made by anyone else are "noticed and left alone".
- `ValleyOrientation.sleep_until_morning` (`valley_orientation.gd:105`): a rest runs to the next `WAKE_HOUR` (07:00).

There is no design where the Chronicle runs at another rate than the walked clock. A doubled day is a bug.

## The fault (root cause)

`ValleySession.advance_world_days` (`valley_session.gd:1933`) steps every daily sim. Its M13 line was
`m13_session.advance_ticks(n_days * 1440, chronicle)`, and `M13Session.advance_ticks` ->
`EnchantingCrafts.advance_chronicle_ticks` (`game/depth/enchanting_crafts.gd:215`) calls
`chronicle.run_to_tick(get_tick() + delta)`: it RUNS the Chronicle. Every caller of `advance_world_days` has already
moved the Chronicle (`_on_p5_day` on `LivingClock.day_rolled`; `travel_to_settlement` and the deeds after
`chronicle.advance_days`), so each rollover ran the Chronicle a further day. M13 slots join with the player
(`valley_session.gd:1006`), so this fired in every journey. Introduced in 06b66237 (2026-12-19); present on the base
`c416fbbc` unchanged.

The LivingClock then saw the jump as an outside move (no `day_rolled`), so the livelihoods (`advance_slot_day`, one
call per rolled day), ValleyHomestead's builders and the P5 day counted one day while the Chronicle, the calendar,
ValleyLand's day (`tick / 1440`: stocks, glut, leases), the family's and the weave's days counted two.

## Measured (`test_n_clock_days`, the real Living Valley scene)

| Case | base `c416fbbc` | `cloud-n-all` (before) | after the fix |
|---|---|---|---|
| (a) sky across midnight, 23:00 + 75 s | Chronicle +2 d (+1500 min), clock +1, livelihood day +0 | Chronicle +2 d (+1500 min), clock +1, liv +1 | +1 / +1 / +1, +60 min |
| (b) Flagon rest from 22:00 | Chronicle +2 d (+1980 min), clock +1 | Chronicle +2 d, clock +1, liv +2 | +1 / +1 / +1, wake 07:00 next day (+540 min) |
| (c) Flagon rest from 02:00 | +0 / +0 (+300 min) | +0 / +0, liv +1 (stale before) | +0 / +0 / +0, wake 07:00 same day |
| (d) ValleyLand.pass_time 6 h from 21:00 (land and homestead work) | n/a (no ValleyLand) | Chronicle +2 d (+1800 min), clock +1, liv +2 | +1 / +1 / +1, +360 min |
| (e) travel_to_settlement, a 1-day trip | Chronicle +2880 min | +2880 min | +1440 min, M13 follows |

On the base the livelihood day (`LivelihoodsSession.current_day`) never moved in the valley at all; lane N land syncs
it from the Chronicle (`valley_land.gd:323`). ValleyHomestead's building days are `day_rolled` days
(`valley_homestead.gd:935`), so they were the "clock" column. All camp, home and inn rests go through
`ValleyOrientation.after_rest` -> `sleep_until_morning` (`living_valley.gd:2443`, `settlement_services.gd:419`,
`valley_homestead.gd:926`), so (b)/(c) cover them. The existing `test_living_clock_valley` V3 ("the Chronicle
crosses midnight with the sky", +60 ticks) was red on this branch for the same reason (tick +1500); it is green now.

## The fix

`valley_session.gd` `advance_world_days`, one line marked `# lane N clock`: M13 follows the Chronicle's tick and is
never handed the Chronicle to run:
`m13_session.advance_ticks(maxi(n_days * 1440, _current_chronicle_tick() - m13_session.current_tick), null)`
(the same end tick as before, `max(current + days, chronicle)`, without moving the Chronicle). No chronicle/ C++
touched; `bash tools/ci/chronicle_ci.sh`: ALL PORTABLE GATES PASS (goldens unchanged). Lane-N day counts already read
one source (the Chronicle's tick, plus `day_rolled` for per-day steps); with the double run gone they agree.

## Regression test

`game/scenes/valley/n/tests/test_n_clock_days.gd` (registered in `run_godot_headless_ci.ps1`): WALK, REST22, REST02,
LAND, TRAVEL as above, and PLANT: a `day_rolled` handler that runs the Chronicle again (the old M13 hook) is caught
(Chronicle +2 against clock +1). `LANE N CLOCK: 8 passed, 0 failed` (~50 s). On the unfixed branch: 2 passed, 6 failed.

## Lane-N tests that encoded the bug

- `test_n_land_e2e` MARKET: three fixed hunts brought 4 meat only on the old tick path (the hunt's draws are keyed by
  the tick); with one day per night they brought 2 and the second sale stayed under the glut mark. Now it hunts at
  least 3, at most 8 times until there are 4 meat (45/45).
- `test_n_weave_e2e`: its own log showed the bug ("night: day 1998 -> 2000"). Under load its GEAR step bought nothing:
  the residents' clock (`ValleyClock`, FOLLOW, polls the sky every 0.5 s) still read 23:00 just after the night, so the
  stablemaster was asleep. It now waits for her to be up before buying (a timing race the shifted days exposed).

## Part 2: the weave's remark bounds save

`ValleyWeave._said` / `_fresh` ({kind: Chronicle day}) were not saved, so after Continue a resident could say today's
line again. They now ride in the land's per-slot record (`ValleyLandSave` `remark_said` / `remark_fresh`, ECON
`valley_land`, schema unchanged, optional keys; no new section): `ValleyLand.capture_slot` reads them from the weave,
`apply_restored` hands them back to a running weave and `ValleyWeave.build` takes them after a load
(`load_seq`). `docs/SAVES.md` row updated. `test_n_weave_e2e` SAVE checks the bounds came back and today's kinds are
not due again, with a planted fault (forgotten bounds pick `shop`, said today) (53/53).

## Open

- Under 5 parallel e2e runs one `test_n_weave_e2e` crashed in the engine (signal 11 after
  "The caller thread can't call propagate_notification() on /root"): a worker thread touching the tree, not lane N
  code; alone and 3-parallel it passes.
- `ValleyClock` (the residents' clock) lags the sky by up to half a second after a jump; a player who interacts on the
  very frame they wake may meet the evening's schedule. Not changed here (AI lane).
