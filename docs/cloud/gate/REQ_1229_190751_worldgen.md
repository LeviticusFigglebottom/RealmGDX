# Request 1229_190751_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-r29
- commit: f0ba2d7456fc93c8d6efb31a4d70a2cd4a561b28
- suites: none; one comparison of two commits, please. Are old journeys' countries the same, bit for bit?
- A = 86ae59887d17f9c17901e4ab49d78837c8509591 (branch claude/cloud-z-final), B = f0ba2d7456fc93c8d6efb31a4d70a2cd4a561b28 (branch claude/prod-worldgen-r29)
- The tool exists only on B: copy B's game/world/region/tools/country_sums.gd into A's tree at the same path. Import both trees first.
- On each: `REALM_REGION=1 godot --headless --path game --script res://world/region/tools/country_sums.gd -- seeds=1,6 revs=0,1,2 > sums_X.txt` (one country about a minute or two; split by seed or number if you like)
- Then `grep '^SUM' sums_X.txt | sort` on both and diff them.
- Answer: the DONE lines of both, how many sums differ for each seed and number (s1 r0 and so on), the names of the first 40 that differ or exist on one side only, and any SCRIPT ERROR. Proof that the diff can be red: change nothing, only say how many sums differ between s1 r2 and s6 r2 on B with the prefix cut off (must be many).
