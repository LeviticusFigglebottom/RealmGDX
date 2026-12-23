# The join of `cloud-z-all` 48e000a1 and `trial-s4b` 1a96e6f7: what was kept where both cured the same fault

One line a choice. "PT" is the playtest line, "cloud" the cloud tree. Chronicle: `chronicle/` is unchanged on PT since the merge base b2389d7a
(checked with `git diff`), so the cloud's is taken whole; PT changed `gdx/` (region) and `gdx_figure/` (sculptor): the DLLs of both are PT's sources.

- **E above ground**: the cloud's one rule (`LivingValley.key_use`: the HUD's words and the key's act from one place; `test_z_e_rule` walks from New Journey and has a planted fault). From PT: nothing while he lies on the ground (`is_down`, asked by the HUD and by the key's act, not by `key_use`: `test_bout_and_guard` reads what the words would be), `test_key_as_told`. The forge's row stands before the barrow's stair (cloud).
- **Words that came late** (found by PT's `test_key_as_told` KT5 on the cloud's code): the sellswords' captain, the muster, the banner, the siege lines, the homestead and the boats set their words five times a second or less, but took the key at once, so for a moment E opened a card with nothing on the screen. They set them every frame now, as N's family lane did.
- **E below ground**: PT's `dungeon_prompt` (the HUD names the way out). It ends the cloud's silent way out at a site level's entry.
- **A place's chest, clue or person** (PT's `PoiHooks`, country on) had no words on the HUD: it is one more row in the one rule now, so the key still never acts unnamed.
- **The Flagon's room**: the cloud's card (`ValleyRest`: by night only, waiting by day, the watch's warrant); PT's own card is out. Both tests stay; `test_key_as_told` KT4 asks in the evening (by day no bed is offered, and it checks that); `test_esc_takes_the_top` opens the cloud's card.
- **Sleep and the clock**: the cloud's `pass_minutes` / `visible_minute` (a sleep before midnight no longer wakes a day late); PT's helper for the same is out.
- **The minute after a load**: PT's (`LivingClock.minutes_to_save`). The cloud's `sky_to_chronicle` runs first and serves saves without a minute; it ran last and would have wiped the saved one.
- **Notices**: the cloud's HUD keeps the last few, newest on top; `test_drop_words` (PT) reads the newest line.
- **Being downed**: the cloud's `ValleyDefeat`; a friendly bout with Ser Aldric stays PT's (he gets up whole, no hours, no coin, no wound).
- **Fighting from the saddle**: PT's `SaddleFight` has the body, the cloud's `ValleySaddle` the rules. The weapons lane had made that join itself (`claude/prod-weapons-saddle-alone` 4a778655, with `test_valley_saddle`), so that branch is merged too; `test_n_water_e2e` is the weapons lane's version of it (`prod-weapons-saddle`), which rides past a man instead of a fenced-in straw one.
- **Esc**: PT's (`back_is_taken`).
- **Warnings of foes** (`DungeonBestiary`): PT's "he must know of him" and the cloud's leash and call, in one condition.
- **A blow's cost**: PT's thrown weapons and the cloud's stamina skill, both.
- **Caches read by workers** (`TextGrammar.shared`, `SiteDungeonPlanner.theme_kinds`): PT's lock around the cloud's by-theme cache.
- **`TextGrammar`, `DialogueService`, `MagicSystem`** conflicted whole only for their line ends: merged on one line end (LF, the cloud's); no line was lost by either side.
- **Worker code** (`op_lint`, `lambda_lint`, `signal_fit` over the cloud's scripts, which had never met them): the war saddle's list of foes is a named method (a lambda outlived its owner); five open operators typed; `ValleySiegeProps.tent`/`banner`, `valley_homes_life._piece` and the battle's `on_close` renamed, because only their names were shared with worker code; `PropSolids` and `StoryEngine` statics marked main thread only. The table of our native classes (`tools/op_lint/extension_classes.json`) now knows the cloud's Chronicle.
- **Shipped caches**: neither side's; baked again on the join.
- **`theme_lint` baseline**: the cloud's total and PT's reasoned raises (12978 + 80 = 13058).

## Red on the join, and red on a parent too

- `test_home_land`, 3 checks ("its own ground" of the seed-7 save, three times): the same 3 fail on `trial-s4b` 1a96e6f7 by itself (Linux headless). PT changed the
  ground's making after the fixture was recorded (fe8d2a5c6): the watering place, the mill road's bed (03d50cde6, 247dcdadd), the switchback's grade; which of them it is
  was not taken apart. Houses and hero stand where they stood, none sunk. The fixture is left as it was: whether an old journey keeps its old ground to the cell,
  or takes such repairs, is for the playtest line to say.
- `test_out_of_the_water` OW4, the planted case only (without the jump 4 of 10 upright banks hold him, 5 are asked): the same 4 of 10 on `trial-s4b` 1a96e6f7 by itself
  (Linux headless). Every check of the game itself is green on both. The bound is left as it was.
- `test_ai_round_three` R3-PERF-02 (the AI director's tick, p95 at most 4 ms): 4.4 ms here with four games running. Z measured 6.0 to 7.1 ms on both lines alone (STATUS_Z, 22:32 UTC); the
  Windows number decides.
- `test_ws8_dungeon_occupants` W3 (the giant spider spins its web at its quarry: 0 cells): red on `trial-s4b` 1a96e6f7 by itself too. PT changed the barrow's spiders (they come down one after the
  other, abf0a0a5); whether the web is lost to the player or only to this test is for the dungeons lane.
- `test_site_puzzles` T1 (its own 90 s limit): 113 s with four games running; every puzzle check green.
