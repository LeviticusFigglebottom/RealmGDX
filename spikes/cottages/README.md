# spikes/cottages — M3 Cottage Grammar Spike

Self-contained Godot 4.8 project for the M3 house grammar (`CottageGrammar`), automated verification gates (`tools/gates.gd`), and 24-cottage exterior & interior contact sheets (`tools/render_sheets.gd`).

## Provenance

Copied from `game/world` and `game/tools` at HEAD `a3468d8` and kept strictly inside `spikes/cottages/`:
- `bin/realm_voxel.windows.template_debug.x86_64.dll` + `realm_voxel.gdextension`
- `world/plans/building_plan.gd`, `world/cottage_builder.gd`, `world/cottage_interior.gd`, `world/bedroom_kit.gd`, `world/dungeon_kit.gd`, `world/interior_host.gd`, `world/kit_host.gd`, `world/masonry.gd`, `world/voxel_palette.gd`
- `tools/walk_rule.gd`

## Grammar & Tools

- `grammar/plan_rng.gd` (`PlanRng`): counter-based SplitMix64 named-stream RNG (`SIM_CONTRACT §4.4`).
- `grammar/cottage_grammar.gd` (`CottageGrammar`): `plan_for(b, ctx) -> BuildingPlan`, `build(plan, world, origin, opts := {}) -> Dictionary`, `prefab()`, and `stamp()`.
- `grammar/cottage_condition.gd` (`CottageCondition`): post-build condition/ageing pass (`new`, `rebuilt`, `worn` + `abandoned`, `burned`, `ruined` with fire-scarring) and 6-connected floating-voxel pruning.
- `grammar/showcase_24.gd` (`CottageShowcase`): canonical 24-cottage corpus covering all 6 dwelling types + 4 aliases, all **11 cultures** (including conquest layering), **18 biomes**, rect/L/T footprints + expansions, 1/1.5/2 storeys, wealth 0–3, all 6 eras, all 5 conditions + abandoned, and all 4 cardinal facings.
- `tools/gates.gd`: 8 automated verification gates + **16 negative controls** + 1,221-plan culture×biome sweep + 12 unseen stress cases (writes `results/gates.json`).
- `tools/render_sheets.gd`: windowed Forward+ renderer producing `results/contact_sheet_exterior.png` (rotated world builds) and `results/contact_sheet_interior.png`.

## Commands

Run from PowerShell (from repo root):

```powershell
# One-time fresh checkout prerequisite (registers realm_voxel GDExtension)
& 'C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --headless --import --path spikes/cottages

# Automated verification gates + 16 negative controls (headless, exit code 0 = all pass)
& 'C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --headless --fixed-fps 60 --path spikes/cottages --script res://tools/gates.gd

# Windowed 24-cottage exterior & interior contact sheets
& 'C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' `
  --path spikes/cottages --fixed-fps 30 --script res://tools/render_sheets.gd
```

Full interface contract, exact gate table, negative controls, and visual audit: [`docs/COTTAGE_GRAMMAR.md`](../../docs/COTTAGE_GRAMMAR.md).
