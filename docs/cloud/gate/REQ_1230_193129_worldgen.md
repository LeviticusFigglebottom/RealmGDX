# Request 1230_193129_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-four-try9
- commit: 6284501fce966b75aafaeed095f1c65b6aaed1df
Number 4: the reds of 1230_175815 and 1230_183309 cured at the cause, to be proved. After my 1230_191700 (number 5).
- game/world/settlement/tests/test_settlement_placement.gd
- game/world/settlement/tests/test_quarters.gd
- game/world/settlement/dress/tests/test_quarter_edge_places.gd      (or where the tree has it)
- game/world/settlement/tests/test_settlement_dress.gd      (or where the tree has it)
- game/world/settlement/tests/test_hamlets_whole.gd      (or where the tree has it)
- mkdir -p /tmp/plans4 && PD_OUT=/tmp/plans4 "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- s:1:x s:2:x s:4:x      (the lines with "  D " and "  A "; the *.json as plans_<number>.tar.gz)
Every FAIL line whole, please, however long.
