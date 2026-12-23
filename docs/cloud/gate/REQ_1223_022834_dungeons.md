# Request 1223_022834_dungeons
- lane: dungeons
- branch: claude/prod-vault-heap
- commit: 7275c47b3223caeab7873199d3c68dd9330fec44
- suites: BAKE FIRST with: bash tools/ci/shipped_cache_check.sh --write ; then res://scenes/dungeon/tests/test_vault_way_up.gd whole output; the same with -- plant=heap (must be red); test_vault_journey test_vault_hero test_vault_fight test_vault_interior_cut test_ws8_vault_hud. This commit replaces 5e92fbd2 of request 1223_021807_lead-vault
