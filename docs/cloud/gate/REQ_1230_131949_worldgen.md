# Request 1230_131949_worldgen
- lane: worldgen
- branch: claude/prod-country-b11-mend
- commit: 169f7714895de948d2ddc1545974ac5eb46e6ec1
- Follows 1230_124538. New sha: old journeys get their fences back, houses go deeper. First of all, please, point 1: a fixture I cannot make here.
- 1. Fixture. Take test_old_fences.gd (game/tests/saves) from this sha, put it into a tree of the released build a73f4df054 (nothing else of the new sha), run it there with -- write=PATH, and put the file it writes on claude/cloud-hub as docs/cloud/gate/old_fences_2026-12-25.json, raw. Say the numbers its last line prints. Then lay it at game/tests/saves/fixtures/old_fences_2026-12-25.json in this sha and run the suite: OF1 and OF2 must be green. If something is red, give me every line of difference, not the first five.
- 2. test_every_script_loads, test_no_lawn, test_post_rail, test_settlement_dress, test_quarter_edge, test_quarter_edge_places, test_yard_animals, test_kept_ground, test_kept_ground_newer, test_region_switch.
- 3. test_biome_flora as it stands: NATURE has its new pins; tell me only the digests and counts it prints.
- 4. Country sums as before, seeds 1 and 9, numbers 0 to 2, old side 7d0542febb: none may differ.
- 5. test_village_ground default and seed=2; test_journey_countries SEEDS=6,9.
