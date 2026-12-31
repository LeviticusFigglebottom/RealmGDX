# Request 1231_190846_worldgen-plans-p4
- lane: worldgen
- branch: claude/prod-worldgen-five-try14-p4
- commit: 6ab138cb723658dadfc66e107e70c5d060876e98
Three short looks out of 1231_184803_worldgen, which then need not run there (about five minutes in all; a window turn waits for the first):
- mkdir -p /tmp/plans && PD_OUT=/tmp/plans PD_BIG=1 "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5 free_cities:3:5 old_empire:3:5   (*.json as plans_<number>.tar.gz on claude/cloud-gt3-plans, as before; the first one as soon as it is there)
- "$GODOT" --headless --path game --script res://world/settlement/tools/zz_dbg7.gd   (whole output)
- "$GODOT" --headless --path game --script res://world/settlement/tools/zz_dbg6.gd   (whole output)
