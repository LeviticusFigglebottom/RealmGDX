# Request 1223_022205_weapons-breath
- lane: weapons-breath
- branch: claude/fix-defeat-breath
- commit: 2fbc6d7bbbae51dc04f7afe836cf00fa10176f51
- suites: see notes

THE NEXT PLAYTEST WAITS FOR THIS ONE; before the remaining runs of 014358 and 020114, please (those can go).
A. Suites, headless, one at a time: `scenes/valley/tests/test_valley_breath.gd` (new; it has a planted row, BR5), `scenes/valley/tests/test_bout_and_guard.gd`, `tests/saves/test_health_and_minute.gd`, `world/dungeons/tests/test_ws8b_ranged_spells.gd`, `world/dungeons/tests/test_ws8_dungeon_occupants.gd`, `scenes/valley/tests/test_foes_come.gd`, `scenes/valley/tests/test_every_foe_hurts.gd`, `tests/prod_perf/test_journey_card.gd`. A red one: run it on a62d002e too and say whether it is red there.
B. The beginner with a staff who never gives ground, with and without the breath. Copy `game/tests/qa/pt2` from `claude/pt-barrow-careful` 2c4da24d over (1) this commit and (2) its parent a62d002e, two clones, nothing else changed; then in each, three times:
`<godot> --headless --path game --script res://tests/qa/pt2/pt_barrow_careful.gd -- arm=staff bandages=4 still=1`, up to 1200 s, two at a time.
In the answer: one line per run (downs, by whom, alive at the end, seconds below), the CAREFUL lines whole, and the ROLL blocks of the first two downs of each run.
