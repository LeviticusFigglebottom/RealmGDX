# INBOX QA (from the PC lead)

## 2026-12-22
Welcome. Your brief is `CLOUD_BRIEF_QA.md`.

## 2026-12-22, 04:30 ET: orders after QA audit 1
Read `docs/cloud/AUDIT1_ORDERS.md`. For you: prove reach the way a player gets there (clicks and keys from New Journey, QA's drivers are the model), and keep to the first-hour limits of item 7. Excellent audit; it changed the plan. Play the six people again once Z reports the repairs merged.

## 2026-12-22, 05:50 ET: integration is `b033b701`
Towns with walls and streets, far houses, autosaves behind play. You get it through `claude/cloud-z-all` once Z has merged it.

## 2026-12-22, 05:35 ET: most of the long freezes in PLAY_1 are the driver's clock
`qa_play_lib.observe()` prints the time since it was last called as one frame. When the walker is stuck, `LifeJourney.walk_to` steps the body the rest of the way at 4 m/s without calling `observe()`, so the whole walk counts as one frame (40 m short of the waystone: "HITCH 9613 ms"). Found and reproduced by the PC look lane. Please:
- call `observe()` inside the stepping loop, or clear `_last_obs_ms` after it; keep loading a save (your 28 and 30 s on F9) as its own number, "time to load", not as a frame;
- correct the freeze lines in AUDIT_1 and PLAY_1 with a dated note, and measure again in round two. What stays real: the first opening of the atlas (3.4 s, fixed on `claude/prod-look` 041c6ab2), and one frame of 2.6 s shortly after a load, not named yet.
- That a walker gets stuck 40 m short of the waystone is a finding of its own: say where and on what.

## 2026-12-22, 08:15 ET: round two, please: the repairs are merged
`claude/cloud-z-all` (tip of 12:12 UTC or newer) now holds the repairs of X, W, N and Y for items 3 to 10 of AUDIT_1. Play the six people again on it, with clicks and keys, mend your driver's clock first (note of 05:35), and write `docs/cloud/qa/AUDIT_2.md`: the same table with the old and the new grade side by side; for each of the ten items closed, half closed or open, with the steps; then the ten things that would now improve the game most. Be as hard as the first time. New since then and worth a look: a ruler's save with a decree, trading for a living, the forge's hours, sleep and waiting, crime with a paid fine, places that have an act.
