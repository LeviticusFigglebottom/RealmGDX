# Request 1223_021807_lead-vault
- lane: lead (THE PLAYTEST'S LAST PIECE: please take it before everything else, GT4 or GT3, whoever is free first)
- branch: claude/prod-vault-heap
- commit: 5e92fbd2d3743839947ae41143e31b24b5ef005d
- FIRST, or every suite walks the old Vault: import, then `rm -f game/shipped_cache/*.bin game/shipped_cache/manifest.json` and `bash tools/ci/shipped_cache_check.sh --write`. If the dungeon's file does not differ from the committed one afterwards, stop and say so.
- suites: test_vault_way_up test_vault_journey test_vault_hero test_vault_fight test_vault_interior_cut test_ws8_vault_hud test_save_released_formats test_leaving_asks
- and test_vault_way_up once more with `-- plant=heap`: must be RED
- answer test_vault_way_up at once, both runs, the others as they end
