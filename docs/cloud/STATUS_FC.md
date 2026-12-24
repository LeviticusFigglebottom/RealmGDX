# STATUS FC: the far city

| | |
|---|---|
| Branch | `claude/cloud-fc-plan` (base `claude/pc-country-ground` da4f449c8) |
| Now | (a) the plan holds a real town and a real city, reached by road: **runs**. Design: `docs/cloud/fc/DESIGN.md` |
| Green | `test_wide_country` (new): 7 worlds of 3 presets at 1c7810846's parent dc207e564, with its 3 planted faults; `test_region_plan` 76 of 76 there, goldens unmoved |
| Not run | everything else; both suites again on the merged tree |
| Open | second way, plan on disk, (b) to (f) |

**WORLDGEN:** DESIGN.md section 6 has the four rules to judge.
**PERF:** DESIGN.md section 2: far ground by distance; which distances?
**INTERFACE:** the map must hold 8 km, not 6.4 (widest plan so far 7.6 km).

## Log
- 2026-12-24 19:37 UTC: started. Base `claude/prod-worldgen-country` 0ba9f26c3.
- 2026-12-24 20:08 UTC: toolchain built (about 14 minutes, no trouble); (a) runs; design pushed; on the lead's newest tree.
