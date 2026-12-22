# Lane DB: what a player can reach

Each part of lane DB adds its rows under its own heading. "Reachable" means by input in a normal build; "test-only"
means it runs only in a headless test or a tool. The region (and with it every site dungeon) is still off by default:
`REALM_REGION=1` turns it on (see `docs/cloud/s/REACH.md`); that switch is a PC / lead decision, not lane DB's.

## Kinds and sizes

Path: Title -> New Journey -> the world (region on) -> walk (or travel) to a dungeon mouth of the region -> the
interact prompt at the mouth names the place, the kind and the size band
(`[E] Go down into the Haunted Manor near X (a haunted manor; a hold, two levels down: under the half hour)`) ->
the interact key -> level 0's entry room; the way-in toast ends with the kind and band ("A haunted manor, a hold").
Proof: `game/scenes/valley/tests/test_db_kinds_e2e.gd` (player commands only: teleport to stand, the interact key).

| system | reachable | only a panel / test | missing |
|---|---|---|---|
| the twelve new kinds (crypt, dragon_roost, beast_nest, insect_hive, oubliette, smugglers_cove, haunted_manor, ice_cavern, fey_hollow, cult_shrine, siege_tunnel, vault_library) | with `REALM_REGION=1`: the region's eleven dungeon POIs map to them (`kinds.json` `poi_kind`, biome-family bias); every new kind turns up over region-like sites (`test_db_kinds` K1) | atlas / Chronicle rosters map more POIs (crypt, mausoleum_row, smugglers_cove, wolf_den, dragon_skeleton, ...) | POIs like `crypt` or `smugglers_cove` are not tagged `dungeon_entry` in `_pois.json`, so the region never places them as dungeons; tagging them moves the pinned region plan digests (a region-lane decision). A smugglers' cove reaches the region only through coastal cave mouths and sinkholes. |
| their rooms, dwellers, hazards, puzzles, rewards, story | yes, as every site dungeon: purposes in the banners, occupants fought, traps sprung, puzzles and secrets by lane S's points, notice / rumour / journal lines from `site_text.json` | room blueprints (furniture) are data only | the builder does not yet realize blueprint props (PC dungeons lane, see `docs/cloud/s/REACH.md`); bodies listed in KINDS.md are stand-ins |
| size bands (den, hold, delve, deep delve) | yes: the mouth prompt and the way-in toast name the band | the entrance piece's width and waymark cairns (`SiteDungeonEntrance`, `test_site_dungeon_entrance` P1, `test_db_kinds` K3) | the region's mouths are RegionSites prefabs, not `SiteDungeonEntrance` pieces: no live code builds the entrance pieces yet (only `game/world/dungeons/tools/site_entrance_frames.gd`), so the piece's size does not show in the world until the region lane mounts them; deep delves need `dungeon.depth` 5-6 (advanced knob; default [1, 3]) |
| the twelve entrance pieces | test / picture tool only (`site_entrance_frames.gd`) | 25 recipes build, walk and stay in budget (`test_site_dungeon_entrance`) | mounting entrance pieces at region mouths (region lane, PC); the look (llvmpipe here, NOT GPU-verified) |
