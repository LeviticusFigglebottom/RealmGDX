# Result 0101_010854_worldgen-dun3-p4_gt3 (part, 1 to come, by GT3; taken: zz_dun)

**This commit has the same fault as 466404ebb: second_mouths.gd uses SitePlan without declaring it (RES_0101_005854_worldgen-out2-p4_gt3; most likely `const SitePlan := preload("res://world/grammar/valley_site_plan.gd")` is missing).** Countries of number 5 are laid here without the second mouths, and the SCRIPT ERROR lines below are that.
