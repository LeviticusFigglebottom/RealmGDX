# Result 1224_181619_worldgen (final: replaced by 1224_182215_worldgen, the lane's narrower question; 18:24 UTC, by GT3)

As asked it cannot run on the trunk: b7919ac0 holds no test_region_lands, and the one of 8436e257 laid over it stops with a script error at line 133 (region_rules.json has no `biomes.strange`). The two runs that hit this were stopped; they are no verdict.
