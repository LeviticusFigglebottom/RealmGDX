# Request 1230_155715_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-four-try3
- commit: be583258bbe4e5033fd2db8fed1a5170622a8151
- What it is: country number 4 again, over try2, with the next cures (houses' own outlines, ways in, the beasts and the middle of a quarter, prices, drifts of leaves, soft borders). It takes the place of 1230_154109 and of what is not begun of 1230_150412: please end those (what is running may finish) and take this.
- First every_script_loads (test_every_script_loads), and if it is red stop and say so.
- Then one tool: `godot --headless --path game --script res://world/settlement/tools/zz_10.gd`, all its lines that begin with ZZ, uncut.
- Then: test_wall_grain (all lines), test_quarter_edge, test_quarter_edge_places (all faults), test_settlement_animals (its flock lines and red rows), test_settlement_looks, test_settlement_planner (indented lines), test_settlement_services (red rows and "same prices"), test_settlement_voice, test_settlement_dress (indented lines), test_biome_looks (map time, borders), test_hamlets_whole, test_quarters.
- test_settlement_placement: here I need its indented lines above all (it prints up to eight faults a place): please paste them all.
- For every red row the whole line, uncut, and the indented lines before it. No bases.
