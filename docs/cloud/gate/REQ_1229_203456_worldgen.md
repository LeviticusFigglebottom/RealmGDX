# Request 1229_203456_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-r29
- commit: 95ae770b12ebc6541e6a433f1d0ded69bbce2218
- suites: test_every_script_loads test_settlement_dress test_settlement_planner test_parish test_settlement_doors
- And the comparison of REQ_1229_194958 again with B = 95ae770b12ebc6541e6a433f1d0ded69bbce2218: are old journeys' countries the same, bit for bit? A = 86ae59887d17f9c17901e4ab49d78837c8509591, its sums as you have them.
- On B: `REALM_REGION=1 godot --headless --path game --script res://world/region/tools/country_sums.gd -- seeds=1,6 revs=0,1,2` (split as you like), `grep '^SUM' | sort`, diff against A. Expected on B only: every place's `shape` and `own_houses`.
- Start with s6 r2 (the shortest) and write its number down at once.
- If anything else differs: dump one differing site's `dress` on both commits and name the first yard, prop, tree and pad that differ, as you did for hamlet_1; and say whether SettlementAnimals.plan(rec, seed) gives the same rows on both.
