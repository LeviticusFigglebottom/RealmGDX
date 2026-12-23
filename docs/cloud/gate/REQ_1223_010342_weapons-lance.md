# Request 1223_010342_weapons-lance
- lane: weapons-lance
- branch: claude/prod-weapons-saddle-alone
- commit: 6886c5ccb55f9756de8e3f3df69d57b53065ffdd
- suites: test_valley_saddle x2; planted; test_projectile_aim; test_horse_ride; knockdown suites

New rows LANCE in test_valley_saddle: whom a couched lance strikes at the gallop is thrown down and aside, lies, gets up. The test's gallop is now on open ground found by `_meadow`. Please run test_valley_saddle:

1. as it is, twice (every LANCE and SADDLE line of the log into the answer, and every FAIL line with 15 lines before it);
2. planted: in game/scenes/valley/n/valley_saddle.gd, function `_land_lance`, take out the call `_throw_down(...)` (put `pass`): the rows "the blow throws him down" and "out of her way" should be red. Do not push that.

Beside it test_projectile_aim, test_horse_ride and the suites that use ActionFSM.stagger with a knockdown (combat/tests: anything that names "knockdown").
