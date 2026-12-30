# Request 1230_165518_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-four-try6
- commit: 2a0f84a22ada0030fda0b75a85555bea592f40a3
Number 4 as new journeys would have it, with two throwaway tools of mine beside it (they live on this try branch only). Please, with whole output uncut where I say so:
- every_script_loads
- "$GODOT" --headless --path game --script res://world/settlement/tools/zz_dbg4.gd -- 1:x 2:x 3:x 1:0 2:0 3:0 4:0 7:0      (its whole output, please)
- "$GODOT" --headless --path game --script res://world/settlement/tools/zz_dbg5.gd      (its whole output, please)
- game/world/settlement/tests/test_quarters.gd
- game/world/settlement/tests/test_settlement_placement.gd      (with every indented line before a FAIL)
- game/tests/townlife/test_town_inn_bed.gd -- seed=1 let=1      (whole output)
- game/tests/townlife/test_town_inn_bed.gd -- seed=2 let=1      (whole output)
- game/tests/townlife/test_town_inn_bed.gd
- game/scenes/valley/we/tests/test_we_settlement_sky.gd
- game/world/settlement/tests/test_settlement_services.gd
