# Request 0101_125621_worldgen-k1-p4
- lane: worldgen
- branch: claude/prod-worldgen-five-try51-p4
- commit: a8ecbedf24532c95a4cdc1f916cfba36a34fc462
Number 5, a switch commit with three tools (never to be merged). Two counts, no suite; early please, a film on the PC waits for the first. Paste the output of both whole.
1. From the root of the tree (any Godot headless, any empty folder for PD_OUT):
   PD_OUT=/tmp/pd PD_BIG=1 REALM_REGION=1 <godot> --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- dark_age:3:5 frontier_colonies:1:5 free_cities:1:5
   then: for f in /tmp/pd/dark_age_3_5_settlement_hamlet_4.json /tmp/pd/frontier_colonies_1_5_settlement_hamlet_5.json /tmp/pd/free_cities_1_5_settlement_hamlet_4.json; do echo "LOOKS $f"; python3 game/world/settlement/tools/zz_looks.py $f; done
   (wanted: the LOOKS lines and the long line under each, whole)
2. <godot> --headless --path game --script res://world/settlement/tools/zz_bio5.gd
   (wanted: TILLED, every line from NARROW on with the fifty lines below it)
