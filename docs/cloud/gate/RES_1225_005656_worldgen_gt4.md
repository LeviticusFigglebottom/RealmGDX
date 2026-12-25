# Result 1225_005656_worldgen_gt4 (final)
- branch: claude/prod-worldgen-shapes; run on 3363d36f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 10 pass, 2 not green; SCRIPT ERROR 0

**GT4 has twelve of the thirteen now: also test_town_duties, test_town_kinds1, test_town_kinds2, test_town_model, test_region_sites. test_every_script_loads is free.**

**test_settlement_placement: 2 faults, both in seed 1, hamlet_1 as a fenfolk city:** `net_poles` at (-95.9, -713.4) and `drying_rack` at (-88.8, -718.8) stand loose, 41 and 50 m from the house they belong to (settlement_hamlet_1_b132). Every other town, city and village is without a fault; the suite was green on 3144d7e6. By the place (a strand set of a fenfolk city, whose wall also meets water twice) the house was moved or its strand laid elsewhere; not traced.

**test_region_plan, 73 of 76: only the three pinned digests RGN-D3,** and with the very values an earlier run of the shapes gave (seed1 66a42f5a, seed7 4f49933d, seed424242 615be87f): the join with the country has moved nothing in them. They are the villages founded where their shape comes from (aa280402); bless them if that is meant.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_settlement_looks | - | PASS | 88 | 2.8 | 0 | - | 3363d36f |
| test_settlement_planner | - | PASS | 202 | 2.8 | 0 | - | 3363d36f |
| test_settlement_placement | - | RED (exit 1) | 166 | 2.8 | 0 | - | 3363d36f |
| test_dress_countries | - | PASS | 142 | 2.8 | 0 | - | 3363d36f |
| test_settlement_tiers | - | PASS | 327 | 2.9 | 0 | - | 3363d36f |
| test_region_plan | - | RED (exit 1) | 82 | 2.8 | 0 | - | 3363d36f |
| test_town_duties | - | PASS | 116 | 2.8 | 0 | - | 3363d36f |
| test_town_kinds1 | - | PASS | 42 | 2.5 | 0 | - | 3363d36f |
| test_gate_roads_clear | - | PASS | 244 | 2.9 | 0 | - | 3363d36f |
| test_town_kinds2 | - | PASS | 36 | 2.5 | 0 | - | 3363d36f |
| test_town_model | - | PASS | 36 | 2.5 | 0 | - | 3363d36f |
| test_region_sites | - | PASS | 198 | 3.6 | 0 | - | 3363d36f |

test_settlement_placement, the failing lines:
```
FAIL nothing loose, nothing askew: 2 faults { "prop": 2 }
SUMMARY 1 FAILED
```

test_region_plan, the failing lines:
```
  [FAIL] [RGN-D3] golden digest seed1_default (Linux-measured) -- expected bca86000741a51e63ddc77abaff807273193395af7be5263760d4632efc3560a got 66a42f5a3d784958a8129852921d44969d17f7887c51dceadc2841a6ab875180
  [FAIL] [RGN-D3] golden digest seed7_default (Linux-measured) -- expected 62c6e637c508618671066dbb002f7e7833dce5b6ed6cc91506b6c05ca51864e1 got 4f49933dac92e3d6596e10547e5aa28730b06ad14cf5256a146c0acbeb899d77
  [FAIL] [RGN-D3] golden digest seed424242_tiny_cold (Linux-measured) -- expected be1ebb4ba91915eaeed8752243e9dd4b3d67c274b6b66e994e87a80d1f456945 got 615be87f692770efef2e464c119947fbd7b8c91664dab0baa827902f20dcd3b4
```
