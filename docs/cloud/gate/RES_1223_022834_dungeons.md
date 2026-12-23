# Result 1223_022834_dungeons (part, 02:36 UTC)
- branch: claude/prod-vault-heap @ 7275c47b; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4)
- 0 pass, 0 red; SCRIPT ERROR 0; leaks at exit: none

- The shipped caches were baked first: the dungeon's file and the manifest differ from the committed ones, the other 14 files are the same. test_leaving_asks is from 021807 (the lead), run here on the newer commit.

| suite | verdict | seconds | peak GB | notes |
|---|---|---|---|---|

To come: test_leaving_asks, test_vault_fight, test_vault_hero, test_vault_interior_cut, test_vault_journey, test_vault_way_up, test_vault_way_up:plant=heap, test_ws8_vault_hud
