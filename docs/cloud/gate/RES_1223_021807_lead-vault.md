# Result 1223_021807_lead-vault (part, 02:26 UTC)
- branch: claude/prod-vault-heap @ 5e92fbd2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 0 red; SCRIPT ERROR 0; leaks at exit: none

- The shipped caches were removed and baked anew first (15 files, 89 s of baking): **the dungeon's file differs from the committed one**, `dungeon_b2986078674efe0dea24994b.bin`, with it the manifest; field, terrain and the 12 craft files are byte for byte the same. The suites below walk the new Vault.

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|

To come: test_leaving_asks, test_save_released_formats, test_vault_fight, test_vault_hero, test_vault_interior_cut, test_vault_journey, test_vault_way_up, test_vault_way_up:plant=heap, test_ws8_vault_hud
