# RES 1224_195612_worldgen_gt7
- **FINAL**, GT7, 2026-12-24 22:58 UTC. claude/prod-worldgen-water 3ff09c795. **Taken by GT7, 20:02 UTC: test_region_plan, test_settlement_planner, test_hamlets_whole, test_region_far, test_region_pages.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **3 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 2 suites.

- **test_region_plan, only RGN-D3:** the golden digests of all three plans are not those written in the test (seed1_default, seed7_default, seed424242_tiny_cold). On claude/cloud-z-next5 (the trunk's planner) the suite is green on this box, so it is this branch's plan that moved. If the water was meant to move it, the digests want blessing: the new ones stand below.
- `test_region_pages`: only the shipped field cache, which waits for the lead's one bake (the same row is red on next6).

## Red
- `test_region_plan` rc 1, 81 s, 0 SCRIPT ERROR, peak 2097 MB, 2 beside at start
    - [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected bca86000741a51e63ddc77abaff807273193395af7be5263760d4632efc3560a got 1eb57da9b5d2d46186015cf38a4c2218afb2eca8483aa2753774a5cff78f03fa
    - [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 62c6e637c508618671066dbb002f7e7833dce5b6ed6cc91506b6c05ca51864e1 got 6a5cef017675c8cf500cd15adbbf6ac3c3d589840705feb3999e0cec3bc9029e
    - [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected be1ebb4ba91915eaeed8752243e9dd4b3d67c274b6b66e994e87a80d1f456945 got 47b54f582733f5a6236711e77df16bd1f75f2013903f00f60ab6fa509e99707d
- `test_region_pages` rc 1, 392 s, 0 SCRIPT ERROR, peak 3452 MB, 1 beside at start
    - FAIL Belorgard's shipped field cache is the one named with the region on and off (true), and its cells equal the field built fresh (30121b6d81451869; shipped -; read this run: on false, off false, user:voxel_field_81b268aaae2051acd60cf524.bin and user:voxel_field_81b268aaae2051acd60cf524.bin)
    - REGION PAGES: 1 FAILED

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_hamlets_whole | 3ff09c795 | pass | 91 | 2.1 | 0 |
| test_settlement_planner | 3ff09c795 | pass | 187 | 2.2 | 0 |
| test_region_far | 3ff09c795 | pass | 328 | 4.6 | 0 |
