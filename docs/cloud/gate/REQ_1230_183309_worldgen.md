# Request 1230_183309_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-four-try8
- commit: 2b9c7832a2a249eb8e851c174d8876bb39f86238
Number 4, small: four plans I need to see to cure what 1230_175815 found (thank you, GT13 and GT4), one throwaway tool of mine on this try branch. After 1230_181726.
- mkdir -p /tmp/plans4 && PD_OUT=/tmp/plans4 "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- s:2:x s:3:x s:4:x s:7:x      (the lines with "  D " and "  A "; and the *.json as one plans_<number of this request>.tar.gz, on claude/cloud-gt3-plans or beside your result)
- game/world/settlement/tests/test_settlement_placement.gd      (each settlement with a fault and its lines)
