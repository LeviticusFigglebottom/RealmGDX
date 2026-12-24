# RES z-next6_core
- **FINAL**, GT7, 2026-12-24 23:01 UTC. **Closed 23:01 UTC on c1294f9b5: batch 2, b9bcc4de7, is named final (STATUS_Z, 22:35 UTC); the core goes on there, RES_z-next6b_core.md.** claude/cloud-z-next6 **c1294f9b5**, the sha that goes into the country's tree (Z, INBOX 19:50 UTC): first what touches the open country and its places, then the rest of the core profile that was not green on next5. **Left out, green or running at Z:** every_script_loads, z_first_hour, delve_e2e, inn_town, inn_hour, we_country_e2e, region_safety, site_puzzles, data_tools.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 4 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 1 suites.

- `test_region_far` was killed for memory (5.1 GB, two beside), no verdict; all it had printed was ok. It runs again alone.
- `test_region_pages`: the shipped field cache is not the one named: the caches wait for the lead's one bake.
- `test_country_holds` was killed for memory (5.1 GB, two beside), no verdict; it runs again.

## Red
- `test_region_far` rc -9 (killed, memory?), 317 s, 0 SCRIPT ERROR, peak 5092 MB, 1 beside at start
    - no FAIL line; last lines:
    - ok   let go: the stand-in is back (visible true, mask [0, 0, 0, 0])
    - ok   a page's far ground is the same made twice (4 pages, 76 ms each)
    - ok   Belorgard's far ground is laid by the ground shader: 592 of its 17408 corners stand in the river, 0 astray
    - ok   page (1, 0) from the GDScript design equals the native kernel's, byte for byte (GDScript 583 ms)
    - ok   pages have all 4096 cells, and the 520 corners along four page borders stand at one height from both sides (0 do not)
    - ok   page (1, 0): every far cell lies under each of the 1024 field cells it covers (the nearest comes within 1.11 m, at (292, 28), 48 m from a road and 508 m from the river; 1.52 m under on average)
    - claude/cloud-z-next5 c51d725a4, which it holds: still to run
- `test_region_pages` rc 1, 444 s, 0 SCRIPT ERROR, peak 3881 MB, 2 beside at start
    - FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (7595c7bc274d6567; shipped -; read this run: on false, off false, user:voxel_field_98757d14c22401360e6eb89d.bin and user:voxel_field_98757d14c22401360e6eb89d.bin)
    - REGION PAGES: 1 FAILED
    - claude/cloud-z-next5 c51d725a4, which it holds: RED too (rc 1): FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (7595c7bc274d6567; shipped -; read this run: on false, off false, use // REGION PAGES: 1 FAILED 510 s
- `test_country_holds` rc -9 (killed, memory?), 143 s, 0 SCRIPT ERROR, peak 5085 MB, 2 beside at start
    - no FAIL line; last lines:
    - Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
    - region settlement hamlet_1 "" at (60, -700): fish, green round well_square, 13 buildings, hearthfolk, mixed_forest
    - region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 6 buildings, hedgefolk, deepwood
    - region settlement hamlet_3 "" at (-180, 560): grain, cross round green, 12 buildings, imperial, temperate_meadow
    - claude/cloud-z-next5 c51d725a4, which it holds: still to run
- `test_region_line` rc -9 (killed, memory?), 274 s, 0 SCRIPT ERROR, peak 5075 MB, 2 beside at start
    - no FAIL line; last lines:
    - Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org
    - region settlement hamlet_1 "" at (60, -700): fish, green round well_square, 13 buildings, hearthfolk, mixed_forest
    - region settlement hamlet_2 "" at (-480, -300): timber, street round timber_yard, 6 buildings, hedgefolk, deepwood
    - region settlement hamlet_3 "" at (-180, 560): grain, cross round green, 12 buildings, imperial, temperate_meadow
    - claude/cloud-z-next5 c51d725a4, which it holds: still to run

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_region_sites | c1294f9b5 | pass | 228 | 3.4 | 0 |
| test_region_sweep | c1294f9b5 | pass | 798 | 3.7 | 0 |
| test_region_close | c1294f9b5 | pass | 792 | 5.3 | 0 |
